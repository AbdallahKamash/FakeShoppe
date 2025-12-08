//
//  PasswordView.swift
//  FitFIt
//
//  Created by Abdallah Kamash on 3/12/2025.
//
import SwiftUI
import Combine

struct PasswordView: View {
    enum Field {
        case password
    }
    
    @FocusState private var focusedField: Field?
    
    @EnvironmentObject var router: Router
    @EnvironmentObject var authManager: AuthManager
    
    @State private var errorText = ""
    @State private var passwordError = ""
    @State private var password = ""
    @State private var isLoading = false
    
    func attemptSignIn() {
        errorText = ""
        UIApplication.shared.closeKeyboard()
        errorText = errorText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !password.isEmpty else {
            errorText = "Password can't be empty."
            ToastManager.shared.showToast(message: errorText, type: .error)
            return
        }
        isLoading = true
        
        Task {
            do {
                errorText = passwordError
                if !errorText.isEmpty {
                    await MainActor.run {
                        self.isLoading = false
                    }
                    ToastManager.shared.showToast(message: errorText, type: .error)
                    return
                }
                let isVerified = await authManager.isEmailVerified(authManager.currentProfile.email)
                
                if isVerified {
                    try await authManager.signIn(email: authManager.currentProfile.email, password: password)
                    ToastManager.shared.showToast(message: "Signed in successfully", type: .success)
                    if authManager.currentProfile.firstTime {
                        router.replaceWith(.welcome)
                    } else {
                        router.replaceWith(.homepage)
                    }
                } else {
                    try await authManager.sendEmailVerification()
                    ToastManager.shared.showToast(message: "Verification email sent. Please verify to continue.", type: .info)
                    router.backHomeThen(.verifyEmail)
                }
                
            } catch {
                await MainActor.run {
                    isLoading = false
                    errorText = (error as NSError).localizedDescription
                    ToastManager.shared.showToast(message: errorText, type: .error)
                }
            }
            self.isLoading = false
        }
    }
    
    var body: some View {
        ZStack(alignment: .top) {
            Color.clear.overlay(alignment: .top) {
                Image("island-1").renderingMode(.template).resizable().frame(
                    width: 400, height: 124 * 4
                ).foregroundStyle(Color.blueIce).offset(x: -100, y: -120)
                Image("island-1").renderingMode(.template).resizable().frame(
                    width: 300, height: 124 * 4
                ).foregroundStyle(Color.bluePure).rotationEffect(.degrees(30)).offset(
                    x: -100, y: -190)
            }.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .center) {
                    if let i = base64StringToImage(authManager.currentProfile.image) {
                        Image(uiImage: i).resizable().frame(width: 91, height: 91).clipShape(
                            Circle())
                    } else {
                        Circle().frame(width: 105, height: 105).foregroundStyle(.white).shadow(radius: 2)
                            .overlay {
                                Image("artist21").resizable().frame(width: 91, height: 91).clipShape(
                                    Circle())
                            }
                    }
                    Text("Hello, \(firstName(authManager.currentProfile.name))!!").font(.raleway(25).weight(.bold)).padding(.top, 10)
                    Text("Type your password").font(.nunitoSans(19).weight(.light)).padding(.top, 10)
                    
                    RoundedTextField(
                        fieldText: $password,
                        hintText: "Password",
                        type: .password,
                        errorText: $passwordError
                    )
                    .onChange(of: password) { _, _ in
                        errorText = ""
                    }
                    .submitLabel(.done)
                    .onSubmit {
                        focusedField = nil
                        attemptSignIn()
                    }
                    .padding(.bottom, 6)
                    .focused($focusedField, equals: .password)
                    
                    if !errorText.isEmpty {
                        Text(errorText)
                            .font(.nunitoSans(13))
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.bottom, 8)
                    }
                    
                    Button {
                        Task {
                            isLoading = true
                            
                            let isVerified = await authManager.isEmailVerified(authManager.currentProfile.email)
                            
                                if isVerified {
                                    router.push(.forgotPassword)
                                } else {
                                    errorText = "Email is not verified. We’ve sent you a verification email."
                                    try? await authManager.sendEmailVerification()
                                    ToastManager.shared.showToast(message: "Verification email sent. Please verify your email.", type: .info)
                                }
                            
                            isLoading = false
                        }
                    } label: {
                        Text("Forgot your password?")
                            .font(.nunitoSans(15).weight(.light))
                    }
                    
                    LongButton(text: "Sign in") {
                        attemptSignIn()
                    }
                    
                    HStack(alignment: .center) {
                        Image(systemName: "arrow.backward.circle.fill").resizable().frame(width: 30, height: 30).foregroundStyle(Color.bluePure)
                        Text("  Not you?")
                            .font(Font.nunitoSans(15).weight(.light))
                    }.padding(.bottom, 20).onTapGesture {
                        UIApplication.shared.closeKeyboard()
                        router.pop()
                    }
                }.padding(.horizontal)
            }.defaultScrollAnchor(.bottom).scrollIndicators(.hidden)
            if isLoading {
                ProgressInWorkView(val: isLoading)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            focusedField = nil
            UIApplication.shared.closeKeyboard()
        }
        .frame(maxWidth: .infinity).onAppear {
            focusedField = .password
        }
    }
}

