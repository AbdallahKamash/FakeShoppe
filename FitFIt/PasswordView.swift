//
//  PasswordView.swift
//  FitFIt
//
//  Created by Abdallah Kamash on 3/12/2025.
//
import SwiftUI
import Combine

@MainActor
final class PasswordViewModel: ObservableObject {
    @Published var errorText = ""
    @Published var passwordError = ""
    @Published var password = ""
    @Published var name = ""
    @Published var email = ""
    @Published var userID = ""
    @Published var isLoading = false
    @Published var img: UIImage?

    let pf: Profile
    private var router: Router!
    private var authManager: AuthManager!

    init(pf: Profile) {
        self.pf = pf
    }

    func configure(router: Router, authManager: AuthManager) -> PasswordViewModel {
        self.router = router
        self.authManager = authManager
        return self
    }
    
    func setup() {
        img = base64StringToImage(pf.image)
        name = pf.name
        email = pf.email
        userID = pf.id
    }
    
    func attemptSignIn() {
        UIApplication.shared.closeKeyboard()
        errorText = errorText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !errorText.isEmpty {
            return
        }
        guard !password.isEmpty else {
            errorText = "Password can't be empty."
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
                    return
                }
                let email = pf.email
                try await authManager.signIn(email: email, password: password)
                await MainActor.run {
                    isLoading = false
                    router.replaceWith(.welcome)
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    errorText = (error as NSError).localizedDescription
                }
            }
        }
    }
}

struct PasswordView: View {
    @EnvironmentObject var router: Router
    @EnvironmentObject var authManager: AuthManager
    let pf: Profile
    
    @StateObject private var vm: PasswordViewModel

    init(pf: Profile) {
        self.pf = pf
        _vm = StateObject(wrappedValue: PasswordViewModel(pf: pf))
    }

    var body: some View {
        let _ = vm.configure(router: router, authManager: authManager)
        return ZStack(alignment: .top) {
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
                    if let i = vm.img {
                        Image(uiImage: i).resizable().frame(width: 91, height: 91).clipShape(
                            Circle())
                    } else {
                        Circle().frame(width: 105, height: 105).foregroundStyle(.white).shadow(radius: 2)
                            .overlay {
                                Image("artist21").resizable().frame(width: 91, height: 91).clipShape(
                                    Circle())
                            }
                    }
                    Text("Hello, \(firstName(pf.name))!!").font(.raleway(25).weight(.bold)).padding(.top, 10)
                    Text("Type your password").font(.nunitoSans(19).weight(.light)).padding(.top, 10)
                    
                    RoundedTextField(
                        fieldText: $vm.password,
                        hintText: "Password",
                        type: .password,
                        errorText: $vm.passwordError
                    )
                    .submitLabel(.done)
                    .onSubmit {
                        vm.attemptSignIn()
                    }
                    .padding(.bottom, 6)
                    
                    if !vm.errorText.isEmpty {
                        Text(vm.errorText)
                            .font(.nunitoSans(13))
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.bottom, 8)
                    }
                    
                    Button {
                        router.push(.passwordRecoveryFlow)
                    } label: {
                        Text("Forgot your password?").font(.nunitoSans(15).weight(.light))
                    }
                    
                    LongButton(text: "Sign in") {
                        vm.attemptSignIn()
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
            if vm.isLoading {
                ProgressInWorkView(val: $vm.isLoading)
            }
        }.frame(maxWidth: .infinity).onAppear {
            vm.setup()
        }
    }
}

