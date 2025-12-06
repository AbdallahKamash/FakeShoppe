//
//  CreateAccountView.swift
//  FitFIt
//
//  Created by Abdallah Kamash on 3/12/2025.
//
import SwiftUI
internal import Auth

extension UIApplication {
    func closeKeyboard() {
        sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

struct CreateAccountView: View {
    @Environment(\.dismiss) var dismiss
    @State private var keyboardOpen: Bool = false
    @State private var isSigningUp = false
    
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var phoneNumber = ""
    @State private var error = ""
    @State private var passwordError = ""
    @State private var emailError = ""
    
    @State private var pfpImage: UIImage?
    @State private var pfpImageGet: UIImage?
    
    public func imageToBase64String(_ image: UIImage?) -> String? {
        if image == nil { return nil }
        guard let imageData = image!.jpegData(compressionQuality: 0.8) else { return nil }
        return imageData.base64EncodedString()
    }

    public func base64StringToImage(_ base64String: String) -> UIImage? {
        if base64String == "" { return nil }
        guard let imageData = Data(base64Encoded: base64String) else { return nil }
        return UIImage(data: imageData)
    }
    
    func loadProfileImage(userId: String) async -> UIImage? {
        guard let profile = await fetchProfile(userId: userId),
              let imageString = profile.image else { return nil }
        print(imageString)
        return base64StringToImage(imageString)
    }
    
    var body: some View {
        
        ZStack {
            ZStack(alignment: .top) {
                Image("island-1").renderingMode(.template).resizable().frame(width: 300, height: 124*3).foregroundStyle(Color.blueIce).offset(x: -100, y: -100)
                Image("island-1").renderingMode(.template).resizable().frame(width: 300, height: 124*3).foregroundStyle(Color.bluePure).rotationEffect(Angle(degrees: 90)).offset(x: 200, y: 20)
                
                ScrollView {
                    VStack(alignment: .leading) {
                        Spacer()
                        HStack {
                            Text("Create \nAccount").font(.raleway(50).bold())
                            Spacer()
                            ImagePickerWithCrop(finalImage: $pfpImage)
                            
                        }.padding(.bottom, 20)
                        Spacer()
                        VStack(spacing: 15) {
                            RoundedTextField(fieldText: $name, hintText: "Name", type: .normal, errorText: $error)
                                .onChange(of: name) { _, _ in error = "" }
                            RoundedTextField(fieldText: $email, hintText: "Email", type: .email, errorText: $emailError)
                                .onChange(of: email) { _, _ in error = "" }
                            RoundedTextField(fieldText: $password, hintText: "Password", type: .password, errorText: $passwordError)
                            //RoundedTextField(fieldText: $phoneNumber, hintText: "Phone Number", type: .phone, errorText: .constant("")).disabled(true)
                            if !error.isEmpty {
                                    Text(error)
                                        .foregroundColor(.red)
                                        .font(.caption)
                            }
                        }
                        LongButton(text: "Done", fill: true) {
                            Task {
                                isSigningUp = true
                                error = ""
                                
                                // Validate fields first
                                if name.isEmpty || email.isEmpty || password.isEmpty {
                                    error = "Please fill in all fields."
                                    isSigningUp = false
                                    return
                                } else if !emailError.isEmpty {
                                    error = emailError
                                    isSigningUp = false
                                    return
                                } else if !passwordError.isEmpty {
                                    error = passwordError
                                    isSigningUp = false
                                    return
                                }

                                if await checkIfEmailExists(email: email) {
                                    error = "Email already in use. Try logging in instead."
                                    isSigningUp = false
                                    return
                                }
                                
                                // 1️⃣ Convert selected image to Base64
                                let imageString = imageToBase64String(pfpImage)
                                
                                // 2️⃣ Sign up the user
                                await signUpUser(
                                    email: email,
                                    password: password,
                                    name: name,
                                    image: imageString
                                )
                                
                                // 3️⃣ Fetch user profile and get stored image if exists
                                if let currentUser = getCurrentUser() {
                                    print("Signed up user ID:", currentUser.id)
                                    pfpImageGet = await loadProfileImage(userId: currentUser.id.uuidString)
                                } else {
                                    print("Sign up failed or user not signed in")
                                }
                                
                                isSigningUp = false
                            }
                        }
                        .disabled(isSigningUp)
                        if let img = pfpImageGet {
                            Image(uiImage: img)
                        }
                        LongButton(text: "Cancel", fill: false) {
                            if keyboardOpen {
                                UIApplication.shared.closeKeyboard()
                            } else {
                                dismiss()
                            }
                        }
                        .disabled(isSigningUp)
                    }
                }
                .scrollIndicators(.hidden)
                .defaultScrollAnchor(.bottom)
                .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
                    withAnimation(.snappy) {
                        keyboardOpen = true
                    }
                }.onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidHideNotification)) { _ in
                    withAnimation(.snappy) {
                        keyboardOpen = false
                    }                }
                
            }.padding(.horizontal)
            
            if isSigningUp {
                Color.black.opacity(0.4).ignoresSafeArea()
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    .scaleEffect(2)
            }
        }
        
        
    }
}

#Preview {
    CreateAccountView()
}
