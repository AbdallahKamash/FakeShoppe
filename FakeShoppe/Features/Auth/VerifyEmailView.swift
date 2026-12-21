//
//  VerifyEmailView.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 8/12/2025.
//

import SwiftUI

struct VerifyEmailView: View {
    @Environment(\.toast) private var toast
    @Environment(Router.self) var router
    @Environment(ProfileStore.self) private var profileStore
    @Environment(AuthCoordinator.self) private var auth
    
    @State private var model = VerifyEmailModel()
    @State private var canResend: Bool = false
    @State private var remainingSeconds: Int = 120
    /// When "Send Again" becomes available. A deadline (rather than a counter)
    /// keeps the countdown right after backgrounding or leaving the screen.
    @State private var resendDeadline: Date?
    @FocusState private var codeFocused: Bool

    private func submitCode() {
        guard model.canSubmit else { return }
        codeFocused = false
        Task {
            if let firstTime = await model.confirm(using: auth) {
                toast("Email confirmed", type: .success)
                router.replaceWith(firstTime ? .welcome : .homepage)
            } else {
                toast.failure(model.confirmation)
            }
        }
    }

    private func resendCode() {
        Task {
            if await model.resendCode(using: auth) {
                toast("New code sent. Use the latest email.", type: .info)
                startResendTimer()
            } else {
                toast.failure(model.resend)
            }
        }
    }
    
    private func startResendTimer() {
        canResend = false
        remainingSeconds = 120
        resendDeadline = .now.addingTimeInterval(120)
    }
    
    private var codeField: some View {
        VStack(spacing: 6) {
            TextField("", text: $model.code, prompt: Text(String(repeating: "–", count: VerifyEmailModel.codeLength)))
                .font(.hero.monospacedDigit())
                .kerning(8)
                .multilineTextAlignment(.center)
                .keyboardType(.numberPad)
                // Lets iOS offer the code from Mail above the keyboard.
                .textContentType(.oneTimeCode)
                .focused($codeFocused)
                .frame(minHeight: 60)
                .background(RoundedRectangle(Radius.xl).fill(Color.surfaceSunken))
                .accessibilityLabel("Confirmation code")
                .onChange(of: model.code) { _, code in
                    // A full code (typed or filled in by iOS) is sent straight away.
                    if code.count == VerifyEmailModel.codeLength { submitCode() }
                }
            if let codeError = model.confirmation.errorMessage {
                Text(codeError)
                    .font(.footnote)
                    .foregroundStyle(Color.danger)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    /// Ticks the countdown. Run from `.task(id: resendDeadline)`, so starting a new
    /// countdown cancels the old loop, and leaving the screen cancels it too.
    private func runResendCountdown() async {
        guard let deadline = resendDeadline else { return }
        while !Task.isCancelled {
            let remaining = Int(deadline.timeIntervalSinceNow.rounded(.up))
            if remaining <= 0 {
                remainingSeconds = 0
                canResend = true
                return
            }
            remainingSeconds = remaining
            try? await Task.sleep(for: .seconds(1))
        }
    }
    
    var body: some View {
        Group {
            ZStack(alignment: .top) {
                Color.ground.ignoresSafeArea()
                VStack {
                    Spacer()
                    Group {
                        if let img = profileStore.image {
                            Image(uiImage: img).resizable().scaledToFill()
                                .foregroundStyle(Color.brand)
                                .frame(width: 105, height: 105).clipShape(Circle())
                            
                        } else {
                            Circle()
                                .foregroundStyle(.thinMaterial)
                                .frame(width: 105, height: 105).overlay{
                                    Image(systemName: "camera.fill").font(.system(size: 30))                                        .foregroundStyle(Color.primary)
                                }
                        }
                    }
                    
                    Text( "Verify Email")
                        .font(.section)
                        .padding(.top, 10)
                    
                    Text("Enter the code we sent to")
                        .font(.body)
                        .multilineTextAlignment(.center)
                        .padding(.vertical, 20)
                    
                    
                    
                    Text(profileStore.profile.email).font(.callout.weight(.semibold))

                    codeField
                        .padding(.horizontal)
                        .padding(.top, 20)

                    Text("Or tap the button in the email on this phone.")
                        .font(.footnote)
                        .foregroundStyle(Color.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.vertical, 12)
                    
                    
                    VStack(spacing: 16) {
                        Button("Verify") {
                            submitCode()
                        }
                        .buttonStyle(.primary)
                        .disabled(!model.canSubmit)

                        if canResend {
                            Button("Send Again", action: resendCode)
                            .buttonStyle(.primary)
                        } else {
                            ProgressView("Resend available in \(remainingSeconds)s")
                                .progressViewStyle(CircularProgressViewStyle())
                        }
                        
                        Button("Back to start") {
                            router.replaceWith(.start)
                        }
                        .buttonStyle(.tertiary)
                    }
                    .padding(.horizontal)
                }
                if model.isWorking {
                    ProgressInWorkView(val: true)
                }
            }
        }
        .onAppear {
            if resendDeadline == nil {
                startResendTimer()
            }
        }
        .task(id: resendDeadline) {
            await runResendCountdown()
        }
    }
}

#Preview {
    VerifyEmailView().previewEnvironment()
}
