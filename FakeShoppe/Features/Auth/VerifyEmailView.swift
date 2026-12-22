//
//  VerifyEmailView.swift
//  FakeShoppe
//

import SwiftUI

/// Confirm the email with the 6-digit code (step 5.7). A full code is sent straight
/// away, whether typed or filled in from Mail.
struct VerifyEmailView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.toast) private var toast
    @Environment(\.openURL) private var openURL
    @Environment(Router.self) private var router
    @Environment(ProfileStore.self) private var profiles
    @Environment(AuthCoordinator.self) private var auth

    @State private var model = VerifyEmailModel()
    /// When "Send a new code" becomes available. A deadline (rather than a counter)
    /// keeps the countdown right after backgrounding or leaving the screen.
    @State private var resendDeadline: Date?
    @State private var secondsLeft = 0
    @FocusState private var codeFocused: Bool

    private static let resendWait: TimeInterval = 60

    var body: some View {
        AuthScaffold(title: String(localized: "Check your email"), subtitle: subtitle) {
            VStack(spacing: Spacing.lg) {
                OneTimeCodeField(code: $model.code, length: VerifyEmailModel.codeLength,
                                 hasError: model.confirmation.errorMessage != nil, focus: $codeFocused)
                    .disabled(model.isWorking)
                    .overlay { if model.confirmation.isLoading { ProgressView() } }

                Group {
                    if let codeError = model.confirmation.errorMessage {
                        FormErrorText(message: codeError)
                    } else {
                        Text("Tap the code when it shows above the keyboard. Nothing after a minute? Check spam.")
                            .foregroundStyle(Color.textSecondary)
                            .frame(maxWidth: .infinity)
                    }
                }
                .font(.subheadline)
                .multilineTextAlignment(.center)

                Button("Open Mail", systemImage: "envelope", action: openMail)
                    .buttonStyle(.secondary)
                    .padding(.top, Spacing.sm)

                AdaptiveRow(spacing: Spacing.md) {
                    resendControl
                    Button("Wrong email?") {
                        Task {
                            await auth.signOut()
                            router.replaceWith(.start)
                            router.push(.createAccount)
                        }
                    }
                    .fontWeight(.semibold)
                    .buttonStyle(.link)
                }
                .font(.subheadline)
            }
        }
        .onAppear {
            if resendDeadline == nil { resendDeadline = .now + Self.resendWait }
            codeFocused = true
        }
        .task(id: resendDeadline) { await runCountdown() }
        .onChange(of: model.code) { _, code in
            if code.count == VerifyEmailModel.codeLength { submitCode() }
        }
    }

    private var subtitle: String {
        let email = profiles.profile.email
        return email.isEmpty ? String(localized: "We sent you a 6-digit code.") : String(localized: "We sent a 6-digit code to \(email).")
    }

    @ViewBuilder
    private var resendControl: some View {
        if secondsLeft > 0 {
            Text("Resend in \(Duration.seconds(secondsLeft).formatted(.time(pattern: .minuteSecond)))")
                .monospacedDigit()
                .foregroundStyle(Color.textSecondary)
                .contentTransition(reduceMotion ? .identity : .numericText(countsDown: true))
        } else {
            Button("Send a new code", action: resendCode)
                .fontWeight(.semibold)
                .buttonStyle(.link)
                .disabled(model.isWorking)
        }
    }

    private func submitCode() {
        guard model.canSubmit else { return }
        Task {
            if let firstTime = await model.confirm(using: auth) {
                codeFocused = false
                router.replaceWith(firstTime ? .welcome : .homepage)
            } else {
                // The field was disabled while checking, which drops focus.
                codeFocused = true
            }
        }
    }

    private func resendCode() {
        Task {
            if await model.resendCode(using: auth) {
                toast(String(localized: "New code sent. Use the latest email."), type: .info)
                resendDeadline = .now + Self.resendWait
                codeFocused = true
            } else {
                toast.failure(model.resend)
            }
        }
    }

    private func openMail() {
        guard let url = URL(string: "message://") else { return }
        openURL(url) { opened in
            if !opened { toast(String(localized: "Couldn't open Mail on this device."), type: .info) }
        }
    }

    /// Ticks the countdown. Run from `.task(id: resendDeadline)`, so a new deadline
    /// cancels the old loop, and leaving the screen cancels it too.
    private func runCountdown() async {
        guard let deadline = resendDeadline else { return }
        while !Task.isCancelled {
            let remaining = max(0, Int(deadline.timeIntervalSinceNow.rounded(.up)))
            withMotion(.quick) { secondsLeft = remaining }
            if remaining == 0 { return }
            try? await Task.sleep(for: .seconds(1))
        }
    }
}

#Preview {
    NavigationStack { VerifyEmailView() }.previewEnvironment()
}
