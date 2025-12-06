//
//  PasswordRecoveryFlowView.swift
//  FitFIt
//
//  Created by Abdallah Kamash on 4/12/2025.
//


import SwiftUI

enum RecoveryStep: Int {
    case methodSelection = 0
    case codeEntry = 1
    case newPassword = 2
}

enum RecoveryMethod {
    case sms
    case email
}

struct PasswordRecoveryFlowView: View {
    @State private var selectedMethod: RecoveryMethod = .sms
    @State private var currentPage: Int? = 0
    @EnvironmentObject var router: Router
    
    @State private var newPassword = ""
    @State private var newPasswordRepeat = ""
    @State private var errorText = ""
    
    let buttonText:[String] = ["Next", "Send Again", "Save"]
    
    var body: some View {
        let tabText = ["How would you like to \nrestore your password?", "Enter 5-digits code we sent \nyou on your \(selectedMethod == .sms ? "phone number" : "Email address")", "Please, setup a new password\nfor your account"]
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
                    
                    Text(
                        currentPage == 2 ? "Setup new Password" : "Password Recovery"
                    )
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
                                    )
                                    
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
                                
                                Text(selectedMethod == .sms ? "+21891*****63" : "abd**********h@******k.com").font(.nunitoSans(16).bold())
                                
                                PasswordField(isPin: true, length: 5, numbersOnly: true, rightAction: {
                                    withAnimation(.bouncy) {
                                        currentPage = 2
                                    }
                                })
                            }
                            .frame(width: gm.size.width)
                            .id(1)

                            VStack(spacing: 20) {
                                RoundedTextField(fieldText: $newPassword, hintText: "New Password", type: .password, errorText: $errorText)
                                RoundedTextField(fieldText: $newPasswordRepeat, hintText: "Repeat Password", type: .password, errorText: $errorText)
                            }.padding(.horizontal)
                                .frame(width: gm.size.width)
                                .id(2)
                        }.scrollTargetLayout()
                        .frame(height: 150)
                    }.scrollIndicators(.never)
                        .scrollTargetBehavior(.paging)
                        .scrollDisabled(true)
                        .scrollPosition(id: $currentPage, anchor: .center)
                    Group {
                        LongButton(text: buttonText[currentPage!]) {
                            withAnimation(.snappy) {
                                if currentPage == 0 {
                                    currentPage = 1
                                } else if currentPage == 1 {
                                    currentPage = 2
                                }
                            }
                        }.padding(.horizontal, currentPage == 1 ? 50 : 50)
                        LongButton(text: "Cancel", fill: false) {
                            router.pop()
                        }
                    }.padding(.horizontal)
                }
            }
        }.navigationBarBackButtonHidden()
    }
}

#Preview {
    PasswordRecoveryFlowView()
}
