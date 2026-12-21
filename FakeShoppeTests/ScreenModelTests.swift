//
//  ScreenModelTests.swift
//  FakeShoppeTests
//

import Foundation
import Testing
@testable import FakeShoppe

/// The per-screen models, run against the in-memory services.
@MainActor
@Suite("Screen models", .serialized)
struct ScreenModelTests {
    private let auth = InMemoryAuthService()
    private let profiles = InMemoryProfileService()
    private let directory = URL.temporaryDirectory.appending(path: "ScreenModelTests-\(UUID().uuidString)")
    private let strong = "Str0ng!pass"

    private func makeStores() async -> (session: SessionStore, profile: ProfileStore, flows: AuthCoordinator) {
        auth.onUserSaved = { [profiles] user in profiles.mirror(user) }
        let session = SessionStore(service: auth)
        let profile = ProfileStore(service: profiles, avatars: InMemoryAvatarService(), directory: directory, legacyDefaults: nil)
        await session.startup?.value
        return (session, profile, AuthCoordinator(session: session, profiles: profile))
    }

    // MARK: Sign in

    @Test("An empty password fails without calling the service")
    func signInEmptyPassword() async {
        let (session, _, flows) = await makeStores()
        let model = SignInModel()
        #expect(await model.signIn(email: "ada@example.com", using: flows) == nil)
        #expect(model.state.errorMessage == "Password can't be empty.")
        #expect(session.currentUser == nil)
    }

    @Test("Signing in returns whether it's the user's first time")
    func signInFirstTime() async {
        auth.addAccount(email: "ada@example.com", password: strong)
        let (_, _, flows) = await makeStores()
        let model = SignInModel()
        model.password = strong
        #expect(await model.signIn(email: "ada@example.com", using: flows) == .signedIn(firstTime: true))
    }

    @Test("An unconfirmed account gets a new code and goes to Verify Email")
    func signInUnconfirmed() async {
        auth.addAccount(email: "ada@example.com", password: strong, confirmed: false)
        let (_, profile, flows) = await makeStores()
        profile.profile = Profile(id: "", name: "", email: "ada@example.com", avatarPath: nil, firstTime: true, verified: false)
        let model = SignInModel()
        model.password = strong
        #expect(await model.signIn(email: "ada@example.com", using: flows) == .mustConfirmEmail)
        #expect(auth.confirmationsResent == ["ada@example.com"])
    }

    @Test("If resending the code fails, signing in fails")
    func signInUnconfirmedResendFails() async {
        auth.addAccount(email: "ada@example.com", password: strong, confirmed: false)
        auth.nextError = URLError(.notConnectedToInternet)
        let (_, _, flows) = await makeStores()
        let model = SignInModel()
        model.password = strong
        #expect(await model.signIn(email: "ada@example.com", using: flows) == nil)
        #expect(model.state.errorMessage != nil)
    }

    @Test("Wrong password fails, and typing clears the error")
    func signInWrongPassword() async {
        auth.addAccount(email: "ada@example.com", password: strong)
        let (_, _, flows) = await makeStores()
        let model = SignInModel()
        model.password = "nope"
        #expect(await model.signIn(email: "ada@example.com", using: flows) == nil)
        #expect(model.state.errorMessage == AuthFailure.wrongCredentials.localizedDescription)
        model.password = "nope2"
        #expect(model.state == .idle)
    }

    // MARK: Create account

    @Test("The form is checked name, then email, then password")
    func createAccountValidationOrder() async {
        let (_, _, flows) = await makeStores()
        let model = CreateAccountViewModel()
        #expect(await model.submit(using: flows) == nil)
        #expect(model.fieldToFix == .name)
        model.name = "Ada"
        model.email = "not-an-email"
        #expect(await model.submit(using: flows) == nil)
        #expect(model.fieldToFix == .email)
        #expect(model.state.errorMessage == Validation.invalidEmailMessage)
        model.email = "ada@example.com"
        model.password = "weak"
        #expect(await model.submit(using: flows) == nil)
        #expect(model.fieldToFix == .password)
        #expect(auth.accounts.isEmpty)
    }

    @Test("An email that has an account fails and points at the email field")
    func createAccountEmailInUse() async {
        auth.addAccount(email: "ada@example.com", password: strong)
        let (_, _, flows) = await makeStores()
        let model = CreateAccountViewModel()
        model.name = "Ada"; model.email = "ada@example.com"; model.password = strong
        #expect(await model.submit(using: flows) == nil)
        #expect(model.fieldToFix == .email)
        #expect(model.state.errorMessage == AuthFailure.emailInUse.localizedDescription)
    }

    @Test("A new account goes to Verify Email, or straight in when confirmation is off", arguments: [true, false])
    func createAccountOutcome(requiresConfirmation: Bool) async {
        auth.requiresEmailConfirmation = requiresConfirmation
        let (_, _, flows) = await makeStores()
        let model = CreateAccountViewModel()
        model.name = "Ada"; model.email = "ada@example.com"; model.password = strong
        let outcome = await model.submit(using: flows)
        #expect(outcome == (requiresConfirmation ? .mustConfirmEmail : .signedIn))
    }

    // MARK: Verify email

    @Test("The code keeps digits only, up to six")
    func codeIsFiltered() {
        let model = VerifyEmailModel()
        model.code = "12a3 4567"
        #expect(model.code == "123456")
        #expect(model.canSubmit)
    }

    @Test("A wrong code fails; a new code clears it")
    func verifyWrongCodeThenResend() async throws {
        let (_, profile, flows) = await makeStores()
        try await flows.signUp(email: "new@example.com", password: strong, name: "New")
        let model = VerifyEmailModel()
        model.code = "000000"
        #expect(await model.confirm(using: flows) == nil)
        #expect(model.confirmation.errorMessage == AuthFailure.invalidCode.localizedDescription)

        #expect(await model.resendCode(using: flows))
        #expect(model.code.isEmpty)
        #expect(model.confirmation == .idle)
        #expect(auth.confirmationsResent == [profile.profile.email])
    }

    @Test("The right code confirms a first-time user")
    func verifyRightCode() async throws {
        let (_, _, flows) = await makeStores()
        try await flows.signUp(email: "new@example.com", password: strong, name: "New")
        let model = VerifyEmailModel()
        model.code = auth.confirmationCode
        #expect(await model.confirm(using: flows) == true)
    }

    @Test("A failed resend keeps the typed code")
    func resendFails() async {
        auth.nextError = URLError(.timedOut)
        let (_, _, flows) = await makeStores()
        let model = VerifyEmailModel()
        model.code = "12"
        #expect(await model.resendCode(using: flows) == false)
        #expect(model.code == "12")
        #expect(model.resend.errorMessage != nil)
    }

    // MARK: Forgot and reset password

    @Test("Sending the reset email succeeds, then can fail on a retry")
    func forgotPassword() async {
        let (session, _, _) = await makeStores()
        let model = ForgotPasswordModel()
        #expect(await model.sendReset(to: "ada@example.com", using: session))
        auth.nextError = URLError(.notConnectedToInternet)
        #expect(await model.sendReset(to: "ada@example.com", using: session) == false)
        #expect(auth.passwordResetsSent == ["ada@example.com"])
        #expect(model.state.errorMessage != nil)
    }

    @Test("Mismatched passwords fail without calling the service")
    func resetMismatch() async {
        auth.addAccount(email: "ada@example.com", password: strong)
        auth.sessionUser = auth.accounts["ada@example.com"]?.user
        let (session, _, flows) = await makeStores()
        let model = ResetPasswordModel()
        model.newPassword = "N3w!password"
        model.repeatPassword = "N3w!passw0rd"
        #expect(await model.save(session: session, auth: flows) == false)
        #expect(model.state.errorMessage == "Passwords do not match")
        #expect(auth.accounts["ada@example.com"]?.password == strong)
        #expect(session.currentUser != nil)
    }

    @Test("Saving a new password signs out")
    func resetSaves() async {
        auth.addAccount(email: "ada@example.com", password: strong)
        auth.sessionUser = auth.accounts["ada@example.com"]?.user
        let (session, _, flows) = await makeStores()
        let model = ResetPasswordModel()
        model.newPassword = "N3w!password"
        model.repeatPassword = "N3w!password"
        #expect(await model.save(session: session, auth: flows))
        #expect(auth.accounts["ada@example.com"]?.password == "N3w!password")
        #expect(session.authState == .unauthenticated)
    }

    @Test("Cancelling a reset signs out")
    func resetCancel() async {
        auth.sessionUser = AuthUser(id: "u", email: "ada@example.com", isEmailConfirmed: true, name: "Ada")
        let (session, _, flows) = await makeStores()
        await ResetPasswordModel().cancel(using: flows)
        #expect(session.authState == .unauthenticated)
    }

    // MARK: Settings and Welcome

    @Test("A failed delete keeps the account and shows the fixed message")
    func deleteFails() async {
        auth.nextError = URLError(.notConnectedToInternet)
        let (_, _, flows) = await makeStores()
        let shop = ShopStore(directory: directory, legacyDefaults: nil)
        shop.toggleWishlist("item4")
        let model = SettingsModel()
        #expect(await model.deleteAccount(auth: flows, shop: shop) == false)
        #expect(auth.isAccountDeleted == false)
        #expect(shop.wishlist == ["item4"])
        #expect(model.state.errorMessage == "Something went wrong. Check your connection and try again.")
        model.dismissError()
        #expect(model.state.errorMessage == nil)
    }

    @Test("Deleting the account clears the bag and wishlist")
    func deleteSucceeds() async {
        let (_, _, flows) = await makeStores()
        let shop = ShopStore(directory: directory, legacyDefaults: nil)
        shop.toggleWishlist("item4")
        #expect(await SettingsModel().deleteAccount(auth: flows, shop: shop))
        #expect(auth.isAccountDeleted)
        #expect(shop.wishlist.isEmpty)
    }

    @Test("Finishing Welcome marks the profile as no longer first-time")
    func welcomeFinish() async throws {
        let user = AuthUser(id: "user-1", email: "ada@example.com", isEmailConfirmed: true, name: "Ada")
        auth.sessionUser = user
        let (_, profile, _) = await makeStores()
        try await profile.load(for: user)
        let model = WelcomeModel()
        #expect(await model.finish(using: profile))
        #expect(profile.profile.firstTime == false)

        profiles.nextError = URLError(.timedOut)
        #expect(await model.finish(using: profile) == false)
        #expect(model.state.errorMessage == "There was a problem, try again.")
    }

    // MARK: Email links

    @Test("A recovery link flags Reset Password")
    func recoveryLink() async throws {
        auth.linkUser = AuthUser(id: "u", email: "ada@example.com", isEmailConfirmed: true, name: "Ada")
        let (session, _, flows) = await makeStores()
        let url = try #require(URL(string: "fakeshoppe://recovery"))
        #expect(await flows.openEmailLink(.passwordRecovery, url: url) == .passwordRecovery)
        #expect(session.pendingPasswordRecovery)
    }

    @Test("A confirmation link confirms; an invalid link fails")
    func confirmationLink() async throws {
        let url = try #require(URL(string: "fakeshoppe://signup"))
        let (_, _, flows) = await makeStores()
        #expect(await flows.openEmailLink(.signupConfirmation, url: url) == .linkFailed(.signupConfirmation))

        auth.linkUser = AuthUser(id: "u", email: "ada@example.com", isEmailConfirmed: true, name: "Ada")
        #expect(await flows.openEmailLink(.signupConfirmation, url: url)
                == .emailConfirmed(firstTime: true, profileSaved: true))
        #expect(profiles.rows["u"]?.verified == true)
    }
}
