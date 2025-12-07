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
    
    let buttonText:[String] = ["Next", "Send Again"]
    
    var body: some View {
        let tabText = ["How would you like to \nrestore your password?", "We sent you a recovery link\nto your email:"]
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
                    Circle()
                        .frame(width: 105, height: 105)
                        .foregroundStyle(.white)
                        .shadow(radius: 2)
                        .overlay {
                            Image("artist21")
                                .resizable()
                                .frame(width: 91, height: 91)
                                .clipShape(Circle())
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
                    Group {
                        LongButton(text: buttonText[currentPage!]) {
                            Task {
                                do {
                                    isLoading = true
                                    try await authManager.sendPasswordRecoveryEmail(email: authManager.currentProfile.email)
                                    await MainActor.run {
                                        withAnimation(.snappy) {
                                            currentPage = 1
                                        }
                                        isLoading = false
                                    }
                                } catch {
                                    await MainActor.run {
                                        errorText = error.localizedDescription
                                        isLoading = false
                                    }
                                }
                            }
                        }.padding(.horizontal, currentPage == 1 ? 50 : 50)
                        LongButton(text: "Cancel", fill: false) {
                            router.pop()
                        }
                    }.padding(.horizontal)
                }
                if isLoading {
                    ProgressInWorkView(val: isLoading)
                }
            }
        }.navigationBarBackButtonHidden()
            .onAppear() {
                withAnimation(.snappy) {
                    currentPage = currentPage
                }
            }
    }
}
