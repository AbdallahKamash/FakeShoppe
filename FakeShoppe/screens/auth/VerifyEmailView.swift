//
//  VerifyEmailView.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 8/12/2025.
//

import SwiftUI

struct VerifyEmailView: View {
    @EnvironmentObject var router: Router
    @EnvironmentObject var authManager: AuthManager
    
    @State private var isLoading: Bool = false
    @State private var canResend: Bool = false
    @State private var remainingSeconds: Int = 120
    /// When "Send Again" becomes available. A deadline (rather than a counter)
    /// keeps the countdown right after backgrounding or leaving the screen.
    @State private var resendDeadline: Date?
    @State private var code = ""
    @State private var codeError = ""
    @FocusState private var codeFocused: Bool

    /// Supabase's default code length. If you change "Email OTP Length" in Supabase, change this too.
    static let codeLength = 6

    private var canSubmitCode: Bool { code.count == Self.codeLength && !isLoading }

    private func submitCode() {
        guard canSubmitCode else { return }
        codeFocused = false
        codeError = ""
        isLoading = true
        Task {
            defer { isLoading = false }
            do {
                try await authManager.confirmEmail(code: code)
                ToastManager.shared.showToast(message: "Email confirmed", type: .success)
                router.replaceWith(authManager.currentProfile.firstTime ? .welcome : .homepage)
            } catch {
                codeError = AuthFailure(error).localizedDescription
                ToastManager.shared.showToast(message: codeError, type: .error)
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
            TextField("", text: $code, prompt: Text(String(repeating: "–", count: Self.codeLength)))
                .font(.raleway(28).weight(.bold).monospacedDigit())
                .kerning(8)
                .multilineTextAlignment(.center)
                .keyboardType(.numberPad)
                // Lets iOS offer the code from Mail above the keyboard.
                .textContentType(.oneTimeCode)
                .focused($codeFocused)
                .frame(minHeight: 60)
                .background(RoundedRectangle(Radius.xl).fill(Color.surfaceSunken))
                .accessibilityLabel("Confirmation code")
                .onChange(of: code) { _, newValue in
                    let digits = String(newValue.filter(\.isNumber).prefix(Self.codeLength))
                    if digits != newValue { code = digits }
                    codeError = ""
                    // A full code (typed or filled in by iOS) is sent straight away.
                    if digits.count == Self.codeLength { submitCode() }
                }
            if !codeError.isEmpty {
                Text(codeError)
                    .font(.nunitoSans(13))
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
                BackgroundIslands(count: 3)
                VStack {
                    Spacer()
                    Group {
                        if let img = authManager.profileImage {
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
                        .font(.raleway(21).weight(.bold))
                        .padding(.top, 10)
                    
                    Text("Enter the code we sent to")
                        .font(.nunitoSans(19).weight(.light))
                        .multilineTextAlignment(.center)
                        .padding(.vertical, 20)
                    
                    
                    
                    Text(authManager.currentProfile.email).font(.nunitoSans(16).bold())

                    codeField
                        .padding(.horizontal)
                        .padding(.top, 20)

                    Text("Or tap the button in the email on this phone.")
                        .font(.nunitoSans(14).weight(.light))
                        .foregroundStyle(Color.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.vertical, 12)
                    
                    
                    VStack(spacing: 16) {
                        Button("Verify") {
                            submitCode()
                        }
                        .buttonStyle(.primary)
                        .disabled(!canSubmitCode)

                        if canResend {
                            Button("Send Again") {
                                Task {
                                    do {
                                        isLoading = true
                                        try await authManager.sendEmailVerification()
                                        isLoading = false
                                        code = ""
                                        codeError = ""
                                        ToastManager.shared.showToast(message: "New code sent. Use the latest email.", type: .info)
                                        startResendTimer()
                                    } catch {
                                        isLoading = false
                                        ToastManager.shared.showToast(message: AuthFailure(error).localizedDescription, type: .error)
                                    }
                                }
                            }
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
                if isLoading {
                    ProgressInWorkView(val: isLoading)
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
