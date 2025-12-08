//
//  VerifyEmailView.swift
//  FitFIt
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
    
    private func startEmailConfirmationListener() {
        Task {
            while true {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if await authManager.isEmailVerified(authManager.currentProfile.email) {
                    //router.pop()
                }
            }
        }
    }
    
    var body: some View {
        GeometryReader { gm in
            ZStack(alignment: .top) {
                Color.clear.overlay(alignment: .top) {
                    Image("island-1").renderingMode(.template)
                        .resizable()
                        .frame(width: 400, height: 124*4)
                        .foregroundStyle(Color.blueIce)
                        .rotationEffect(.degrees(0))
                        .offset(x: 100, y: -220)
                    
                    Image("island-1").renderingMode(.template)
                        .resizable()
                        .frame(width: 300, height: 124*4)
                        .foregroundStyle(Color.bluePure)
                        .rotationEffect(.degrees(0))
                        .offset(x: -220, y: 100,)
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
                    
                    Text( "Verify Email")
                        .font(.raleway(21).weight(.bold))
                        .padding(.top, 10)
                    
                    Text("Please verify your email\nvia link sent to:")
                        .font(.nunitoSans(19).weight(.light))
                        .multilineTextAlignment(.center)
                        .padding(.vertical, 20)
                    
                    
                    
                    VStack(spacing: 12) {
                        
                        Text(authManager.currentProfile.email).font(.nunitoSans(16).bold())
                    }
                    
                    
                    VStack(spacing: 16) {
                        if canResend {
                            LongButton(text: "Send Again") {
                                Task {
                                    do {
                                        isLoading = true
                                        try await authManager.sendEmailVerification()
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
                        
                        LongButton(text: "Go to Mainpage", fill: false) {
                            router.pop()
                        }
                    }
                    .padding(.horizontal)
                }
                if isLoading {
                    ProgressInWorkView(val: isLoading)
                }
            }
        }
        .onAppear {
            startResendTimer()
            startEmailConfirmationListener()
        }
        .navigationBarBackButtonHidden()
    }
}

#Preview {
    VerifyEmailView()
}
