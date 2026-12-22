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

    private func signInModel(email: String = "ada@example.com", password: String) -> SignInModel {
        let model = SignInModel()
        model.email = email
        model.password = password
        return model
    }

    @Test("A bad email or an empty password fails under its field without calling the service")
    func signInFieldChecks() async {
        let (session, _, flows) = await makeStores()
        let badEmail = signInModel(email: "ada@example", password: strong)
        #expect(await badEmail.signIn(using: flows) == nil)
        #expect(badEmail.emailError == Validation.invalidEmailMessage)
        #expect(badEmail.fieldToFix == .email)

        let noPassword = signInModel(password: "")
        #expect(await noPassword.signIn(using: flows) == nil)
        #expect(noPassword.passwordError == "Enter your password.")
        #expect(noPassword.fieldToFix == .password)
        #expect(session.currentUser == nil)
    }

    @Test("Signing in returns whether it's the user's first time")
    func signInFirstTime() async {
        auth.addAccount(email: "ada@example.com", password: strong)
        let (_, _, flows) = await makeStores()
        #expect(await signInModel(email: " ada@example.com ", password: strong).signIn(using: flows) == .signedIn(firstTime: true))
    }

    @Test("An unconfirmed account gets a new code and Verify Email knows the address")
    func signInUnconfirmed() async {
        auth.addAccount(email: "ada@example.com", password: strong, confirmed: false)
        let (_, profile, flows) = await makeStores()
        #expect(await signInModel(password: strong).signIn(using: flows) == .mustConfirmEmail)
        #expect(auth.confirmationsResent == ["ada@example.com"])
        #expect(profile.profile.email == "ada@example.com")
    }

    @Test("If resending the code fails, the form shows why")
    func signInUnconfirmedResendFails() async {
        auth.addAccount(email: "ada@example.com", password: strong, confirmed: false)
        auth.nextError = URLError(.notConnectedToInternet)
        let (_, _, flows) = await makeStores()
        let model = signInModel(password: strong)
        #expect(await model.signIn(using: flows) == nil)
        #expect(model.formError != nil)
    }

    @Test("A wrong password keeps the email, clears the password and says so under it")
    func signInWrongPassword() async {
        auth.addAccount(email: "ada@example.com", password: strong)
        let (_, _, flows) = await makeStores()
        let model = signInModel(password: "nope")
        #expect(await model.signIn(using: flows) == nil)
        #expect(model.email == "ada@example.com")
        #expect(model.password.isEmpty)
        #expect(model.passwordError == AuthFailure.wrongCredentials.localizedDescription)
        #expect(model.fieldToFix == .password)
    }

    @Test("A rate limit or a lost connection shows its own message and keeps what was typed", arguments: [
        (AuthFailure.tooManyRequests as Error, AuthFailure.tooManyRequests.localizedDescription),
        (URLError(.notConnectedToInternet) as Error, AppError.offline.message),
    ])
    func signInBlocked(error: Error, message: String) async {
        auth.addAccount(email: "ada@example.com", password: strong)
        let (session, _, flows) = await makeStores()
        auth.nextError = error
        let model = signInModel(password: strong)
        #expect(await model.signIn(using: flows) == nil)
        #expect(model.formError == message)
        #expect(model.email == "ada@example.com" && model.password == strong)
        #expect(session.currentUser == nil)
    }

    // MARK: Returning account

    @Test("The last account is remembered after signing out, and forgotten by Not you?")
    func lastAccountSurvivesSignOut() async {
        auth.addAccount(email: "ada@example.com", password: strong)
        let (_, profile, flows) = await makeStores()
        _ = await signInModel(password: strong).signIn(using: flows)
        await flows.signOut()
        #expect(profile.profile.id.isEmpty)
        #expect(profile.lastAccount?.email == "ada@example.com")

        let reopened = ProfileStore(service: profiles, avatars: InMemoryAvatarService(), directory: directory, legacyDefaults: nil)
        #expect(reopened.lastAccount?.email == "ada@example.com")

        reopened.forgetLastAccount()
        #expect(reopened.lastAccount == nil)
        let again = ProfileStore(service: profiles, avatars: InMemoryAvatarService(), directory: directory, legacyDefaults: nil)
        #expect(again.lastAccount == nil)
    }

    @Test("Deleting the account forgets it on the device")
    func deleteForgetsLastAccount() async throws {
        auth.addAccount(email: "ada@example.com", password: strong)
        let (_, profile, flows) = await makeStores()
        _ = await signInModel(password: strong).signIn(using: flows)
        try await flows.deleteAccount()
        #expect(profile.lastAccount == nil)
    }

    @Test("An email that has an account fails and points at the email field")
    func createAccountEmailInUse() async {
        auth.addAccount(email: "ada@example.com", password: strong)
        let (_, _, flows) = await makeStores()
        let model = CreateAccountViewModel()
        model.name = "Ada"; model.email = "ada@example.com"; model.password = strong
        #expect(await model.submit(using: flows) == nil)
        #expect(model.fieldToFix == .email)
        #expect(model.emailError == AuthFailure.emailInUse.localizedDescription)
        // Nothing typed is lost.
        #expect(model.name == "Ada" && model.password == strong)
    }

    @Test("Each empty or bad field gets its own error, and the first one is focused")
    func createAccountFieldErrors() async {
        let (session, _, flows) = await makeStores()
        let model = CreateAccountViewModel()
        model.email = "ada@"; model.password = "short"
        #expect(await model.submit(using: flows) == nil)
        #expect(model.fieldToFix == .name)
        #expect(model.nameError == "Enter your name.")
        #expect(model.emailError == Validation.invalidEmailMessage)
        #expect(model.passwordError == Validation.weakPasswordMessage)
        #expect(session.currentUser == nil)
        model.name = "Ada"
        #expect(model.nameError.isEmpty)
    }

    @Test("A network failure is shown for the whole form and keeps the input")
    func createAccountOffline() async {
        let (_, _, flows) = await makeStores()
        auth.nextError = URLError(.notConnectedToInternet)
        let model = CreateAccountViewModel()
        model.name = "Ada"; model.email = "ada@example.com"; model.password = strong
        #expect(await model.submit(using: flows) == nil)
        #expect(model.formError != nil)
        #expect(model.email == "ada@example.com")
    }

    @Test("A rate limit on sign-up says to wait and keeps the input")
    func createAccountRateLimited() async {
        let (session, _, flows) = await makeStores()
        auth.nextError = AuthFailure.tooManyRequests
        let model = CreateAccountViewModel()
        model.name = "Ada"; model.email = "ada@example.com"; model.password = strong
        #expect(await model.submit(using: flows) == nil)
        #expect(model.formError == AuthFailure.tooManyRequests.localizedDescription)
        #expect(model.name == "Ada" && model.email == "ada@example.com" && model.password == strong)
        #expect(session.currentUser == nil)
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

    @Test("A wrong code empties the boxes; its message stays until the next digit")
    func typingAfterAWrongCode() async throws {
        let (_, _, flows) = await makeStores()
        try await flows.signUp(email: "new@example.com", password: strong, name: "New")
        let model = VerifyEmailModel()
        model.code = "000000"
        #expect(await model.confirm(using: flows) == nil)
        #expect(model.code.isEmpty)
        model.code = ""
        #expect(model.confirmation.errorMessage != nil, "Tapping the field hid the error")
        model.code = "1"
        #expect(model.confirmation == .idle)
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

    @Test("Sending the reset email succeeds, then a failure shows plain words")
    func forgotPassword() async {
        let (session, _, _) = await makeStores()
        let model = ForgotPasswordModel()
        model.email = " ada@example.com "
        #expect(await model.send(using: session))
        #expect(model.sentTo == "ada@example.com")
        auth.nextError = AuthFailure.other("User not found: ada@example.com")
        #expect(await model.send(using: session) == false)
        #expect(auth.passwordResetsSent == ["ada@example.com"])
        // The server's text (which could reveal whether the account exists) is never shown.
        #expect(model.formError == "We couldn't send the email just now. Try again in a moment.")
    }

    @Test("A bad email is caught under the field; editing the email resets the sent card")
    func forgotPasswordEmailCheck() async {
        let (session, _, _) = await makeStores()
        let model = ForgotPasswordModel()
        model.email = "ada@"
        #expect(await model.send(using: session) == false)
        #expect(model.emailError == Validation.invalidEmailMessage)
        #expect(auth.passwordResetsSent.isEmpty)
        model.email = "ada@example.com"
        #expect(await model.send(using: session))
        model.email = "ada@example.org"
        #expect(model.sentTo == nil)
    }

    @Test("Rate limits and lost connections keep their own message")
    func forgotPasswordKnownErrors() {
        #expect(ForgotPasswordModel.message(for: .auth(.tooManyRequests)) == AuthFailure.tooManyRequests.localizedDescription)
        #expect(ForgotPasswordModel.message(for: .offline) == AppError.offline.message)
    }

    @Test("Mismatched passwords fail under the second field without calling the service")
    func resetMismatch() async {
        auth.addAccount(email: "ada@example.com", password: strong)
        auth.sessionUser = auth.accounts["ada@example.com"]?.user
        let (session, _, flows) = await makeStores()
        let model = ResetPasswordModel()
        model.newPassword = "N3w!password"
        model.repeatPassword = "N3w!passw0rd"
        #expect(model.passwordsMatch == false)
        #expect(await model.save(using: flows) == nil)
        #expect(model.repeatError == "These passwords don't match.")
        #expect(model.fieldToFix == .repeatPassword)
        #expect(auth.accounts["ada@example.com"]?.password == strong)
        #expect(session.currentUser != nil)
        model.repeatPassword = "N3w!password"
        #expect(model.repeatError.isEmpty)
    }

    @Test("Saving a new password keeps the user signed in with their profile")
    func resetSaves() async {
        auth.addAccount(email: "ada@example.com", password: strong)
        auth.sessionUser = auth.accounts["ada@example.com"]?.user
        let (session, profile, flows) = await makeStores()
        let model = ResetPasswordModel()
        model.newPassword = "N3w!password"
        model.repeatPassword = "N3w!password"
        #expect(await model.save(using: flows) == true)
        #expect(auth.accounts["ada@example.com"]?.password == "N3w!password")
        #expect(session.currentUser != nil)
        #expect(profile.profile.email == "ada@example.com")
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
        model.toggle("Shoes"); model.toggle("Bags"); model.toggle("Shoes"); model.toggle("Hats")
        #expect(model.favorites == ["Bags", "Hats"])
        #expect(await model.finish(notificationsOptIn: true, using: profile))
        #expect(profile.profile.firstTime == false)
        #expect(profile.profile.favoriteCategories == ["Bags", "Hats"])
        #expect(profile.profile.notificationsOptIn)
        let sent = try #require(profiles.sentUpdates.last)
        let json = try #require(try JSONSerialization.jsonObject(with: sent) as? [String: Any])
        #expect(json["favorite_categories"] as? [String] == ["Bags", "Hats"])
        #expect(json["notifications_opt_in"] as? Bool == true)

        profiles.nextError = URLError(.timedOut)
        #expect(await model.finish(using: profile) == false)
        #expect(model.state.errorMessage == AppError.timedOut.message)
    }

    @Test("Skipping onboarding finishes it without touching the preferences")
    func welcomeSkip() async throws {
        let user = AuthUser(id: "user-1", email: "ada@example.com", isEmailConfirmed: true, name: "Ada")
        auth.sessionUser = user
        let (_, profile, _) = await makeStores()
        try await profile.load(for: user)
        #expect(await WelcomeModel().finish(notificationsOptIn: nil, using: profile))
        let body = try #require(profiles.sentUpdates.last)
        #expect(String(data: body, encoding: .utf8) == #"{"firstTime":false}"#)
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
