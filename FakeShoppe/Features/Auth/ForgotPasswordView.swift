//
//  ForgotPasswordView.swift
//  FakeShoppe
//

import SwiftUI

/// Ask for a reset link (step 5.9). The button turns into a "Check your inbox"
/// card on the same screen.
struct ForgotPasswordView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.toast) private var toast
    @Environment(\.openURL) private var openURL
    @Environment(SessionStore.self) private var session

    @State private var model = ForgotPasswordModel()
    @State private var resendDeadline: Date?
    @State private var secondsLeft = 0
    @FocusState private var emailFocus: Bool?

    /// Prefilled from Sign in.
    let email: String
    private static let resendWait: TimeInterval = 60

    var body: some View {
        AuthScaffold(title: String(localized: "Reset your password"), subtitle: String(localized: "We'll email you a link to choose a new one.")) {
            VStack(alignment: .leading, spacing: Spacing.lg) {
                FormField(label: String(localized: "Email"), text: $model.email, kind: .email,
                          error: $model.emailError, focus: $emailFocus, field: true)
                    .submitLabel(.send)
                    .onSubmit(send)

                if let formError = model.formError {
                    FormErrorText(message: formError)
                }

                if model.sentTo != nil {
                    sentCard
                        .transition(.opacity.combined(with: .scale(scale: 0.97, anchor: .top)))
                } else {
                    Button("Send reset link", action: send)
                        .buttonStyle(.primary)
                        .authPrimaryAction()
                        .isLoading(model.isLoading)
                }
            }
            .animation(Motion.standard, value: model.sentTo)
        }
        .onAppear {
            if model.email.isEmpty { model.email = email }
            emailFocus = model.email.isEmpty ? true : nil
        }
        .task(id: resendDeadline) { await runCountdown() }
    }

    private var sentCard: some View {
        VStack(spacing: Spacing.md) {
            Image(systemName: "envelope.badge")
                .font(.largeTitle)
                .foregroundStyle(Color.brand)
                .accessibilityHidden(true)
            Text("Check your inbox")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            Text(ForgotPasswordModel.sentMessage)
                .font(.subheadline)
                .foregroundStyle(Color.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Button("Open Mail", systemImage: "envelope", action: openMail)
                .buttonStyle(.secondary)
                .padding(.top, Spacing.xs)
            if secondsLeft > 0 {
                Text("Send again in \(Duration.seconds(secondsLeft).formatted(.time(pattern: .minuteSecond)))")
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(Color.textSecondary)
                    .contentTransition(reduceMotion ? .identity : .numericText(countsDown: true))
                    .frame(minHeight: 44)
            } else {
                Button("Send again", action: send)
                    .font(.subheadline.weight(.semibold))
                    .buttonStyle(.link)
                    .disabled(model.isLoading)
            }
        }
        .padding(Spacing.xl)
        .frame(maxWidth: .infinity)
        .background(Color.surface, in: RoundedRectangle(Radius.xl))
        .accessibilityElement(children: .contain)
    }

    private func send() {
        emailFocus = nil
        Task {
            let resending = model.sentTo != nil
            if await model.send(using: session) {
                resendDeadline = .now + Self.resendWait
                if resending { toast(String(localized: "Sent again. Use the newest email."), type: .info) }
                AccessibilityNotification.Announcement(ForgotPasswordModel.sentMessage).post()
            } else if !model.emailError.isEmpty {
                emailFocus = true
            }
        }
    }

    private func openMail() {
        guard let url = URL(string: "message://") else { return }
        openURL(url) { opened in
            if !opened { toast(String(localized: "Couldn't open Mail on this device."), type: .info) }
        }
    }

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
    NavigationStack { ForgotPasswordView(email: "ada@example.com") }.previewEnvironment()
}
