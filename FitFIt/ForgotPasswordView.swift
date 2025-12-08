//
//  ForgotPasswordView.swift
//  FitFIt
//
//  Created by Abdallah Kamash on 4/12/2025.
//


import SwiftUI

enum RecoveryMethod {
    case sms
    case email
}

struct ForgotPasswordView: View {
    @State private var selectedMethod: RecoveryMethod = .email
    @State var currentPage: Int? = 0
    @EnvironmentObject var router: Router
    @EnvironmentObject var authManager: AuthManager
    
    @State private var newPassword = ""
    @State private var newPasswordRepeat = ""
    @State private var errorText = ""
    @State private var passwordError = ""
    @State private var digits: [String] = ["", "", "", "", "", ""]
    @State private var isLoading = false
    
    @State private var canResend: Bool = false
    @State private var remainingSeconds: Int = 120
    
    private func startResendTimer() {
        canResend = false
        remainingSeconds = 120

        Task {
            while remainingSeconds > 0 {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                await MainActor.run {
                    remainingSeconds -= 1
                }
            }
            await MainActor.run {
                canResend = true
            }
        }
    }
    
    let buttonText:[String] = ["Next", "Send Again"]
    let tabText:[String] = ["How would you like to \nrestore your password?", "We sent you a recovery link\nto your email:"]
    
    var body: some View {
        GeometryReader { gm in
            ZStack(alignment: .top) {
                Color.clear.overlay(alignment: .top) {
                    Image("island-1").renderingMode(.template)
                        .resizable()
                        .frame(width: 400, height: 124*4)
                        .foregroundStyle(Color.blueIce)
                        .rotationEffect(.degrees(currentPage == 0 ? 45 : 0))
                        .offset(x: currentPage != 1 ? -300 : 100, y: currentPage != 1 ? -120 : -220)
                    
                    Image("island-1").renderingMode(.template)
                        .resizable()
                        .frame(width: 300, height: 124*4)
                        .foregroundStyle(Color.bluePure)
                        .rotationEffect(.degrees(currentPage == 0 ? -45 : 0))
                        .offset(x: currentPage != 1 ? -120 : -220, y: currentPage != 1 ? -300 : 100,)
                }.ignoresSafeArea()
                VStack {
                    Spacer()
                    Group {
                        if let img = base64StringToImage(authManager.currentProfile.image) {
                            Image(uiImage: img).resizable()
                                .foregroundStyle(Color.bluePure)
                                .frame(width: 105, height: 105).clipShape(Circle())
                            
                        } else {
                            Circle()
                                .foregroundStyle(.thinMaterial)
                                .frame(width: 105, height: 105).overlay{
                                    Image(systemName: "camera.fill").resizable()
                                        .foregroundStyle(Color.bluePure)
                                        .frame(width: 34*1.2, height: 28*1.2)
                                }
                        }
                    }
                    
                    Text( "Password Recovery")
                        .font(.raleway(21).weight(.bold))
                        .padding(.top, 10)
                    
                    Text(tabText[currentPage!])
                        .font(.nunitoSans(19).weight(.light))
                        .multilineTextAlignment(.center)
                        .padding(.vertical, 20)
                    ScrollView(.horizontal) {
                        HStack(spacing: 0) {
                            VStack(alignment: .center) {
                                VStack(spacing: 12) {
                                    RadioCapsule(
                                        text: "SMS",
                                        isSelected: selectedMethod == .sms,
                                        onTap: { selectedMethod = .sms }
                                    ).disabled(true)
                                    
                                    RadioCapsule(
                                        text: "Email",
                                        isSelected: selectedMethod == .email,
                                        onTap: { selectedMethod = .email }
                                    )
                                }
                            }
                            .frame(width: gm.size.width)
                            .id(0)
                            
                            VStack(spacing: 12) {
                                
                                Text(selectedMethod == .sms ? "+21891*****63" : authManager.currentProfile.email).font(.nunitoSans(16).bold())
                            }
                            .frame(width: gm.size.width)
                            .id(1)
                            
                        }.scrollTargetLayout()
                            .frame(height: 150)
                    }.scrollIndicators(.never)
                        .scrollTargetBehavior(.paging)
                        .scrollDisabled(true)
                        .scrollPosition(id: $currentPage, anchor: .center)
                    VStack(spacing: 16) {
                        if currentPage == 1 {
                            if canResend {
                                LongButton(text: "Send Again") {
                                    Task {
                                        do {
                                            isLoading = true
                                            try await authManager.sendPasswordRecoveryEmail(email: authManager.currentProfile.email)
                                            isLoading = false
                                            startResendTimer()
                                        } catch {
                                            isLoading = false
                                        }
                                    }
                                }
                            } else {
                                ProgressView("Resend available in \(remainingSeconds)s")
                                    .progressViewStyle(CircularProgressViewStyle())
                            }
                        } else {
                            LongButton(text: "Next") {
                                Task {
                                    do {
                                        isLoading = true
                                        try await authManager.sendPasswordRecoveryEmail(email: authManager.currentProfile.email)
                                        await MainActor.run {
                                            withAnimation(.snappy) {
                                                currentPage = 1
                                            }
                                            isLoading = false
                                            startResendTimer()
                                        }
                                    } catch {
                                        await MainActor.run {
                                            errorText = error.localizedDescription
                                            isLoading = false
                                        }
                                    }
                                }
                            }
                        }

                        LongButton(text: currentPage == 0 ? "Cancel" : "Go to mainpage", fill: false) {
                            router.pop()
                        }
                    }
                    .padding(.horizontal)
                }
                if isLoading {
                    ProgressInWorkView(val: isLoading)
                }
            }
        }.navigationBarBackButtonHidden()
            .onAppear {
                canResend = false
            }
    }
}
