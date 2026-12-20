//
//  RoundedTextField.swift
//  FakeShoppe
//
//  Created by Abdallah Kamash on 3/12/2025.
//

import SwiftUI

enum TextFieldType {
    case normal
    case email
    case password
    case phone
}

struct RoundedTextField<Field: Hashable>: View {
    @EnvironmentObject var router: Router
    @State private var isSecure: Bool = true
    @Binding var fieldText: String
    
    var hintText: String = ""
    var type: TextFieldType = .normal
    /// Checks a `.password` field against the strength rule while typing.
    /// Turn this off where the user types an existing password (sign-in),
    /// so passwords created under an older rule are not blocked.
    var validatesStrength: Bool = true
    /// Overrides the AutoFill content type derived from `type` (e.g. `.name`).
    var contentType: UITextContentType? = nil
    
    @Binding var errorText: String
    
    /// The screen's focus state and this field's value in it. Focus is applied to the
    /// inner TextField/SecureField, so moving focus from the screen reaches the field.
    var focusedField: FocusState<Field?>.Binding
    var field: Field
    
    private var isPasswordValid: Bool {
        let password = fieldText
        if password.isEmpty { return true }
        let hasMinLength = password.count >= 8
        let hasSpecial = password.range(of: "[^A-Za-z0-9]", options: .regularExpression) != nil
        let hasNumber = password.range(of: "[0-9]", options: .regularExpression) != nil
        let hasLetter = password.range(of: "[A-Za-z]", options: .regularExpression) != nil
        let hasUpper = password.range(of: "[A-Z]", options: .regularExpression) != nil
        return hasMinLength && hasSpecial && hasNumber && hasLetter && hasUpper
    }
    
    private var isEmailValid: Bool {
        let email = fieldText
        if email.isEmpty { return true }
        let emailRegex = "^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$"
        return NSPredicate(format: "SELF MATCHES %@", emailRegex).evaluate(with: email)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                if type == .phone {
                    HStack(spacing: 4) {
                        CountryFlag(code: "ly")
                        Image(systemName: "chevron.down").resizable().frame(width: 12, height: 7).padding(.leading, 3)
                        RoundedRectangle(cornerRadius: 2).frame(width: 1, height: 24).padding(.leading, 6)
                    }
                }
                
                ZStack {
                    if type == .password && isSecure {
                        SecureField(hintText, text: $fieldText).focused(focusedField, equals: field)
                            .keyboardType(keyboardType)
                            .textContentType(resolvedContentType)
                    } else {
                        TextField(hintText, text: $fieldText).focused(focusedField, equals: field)
                            .keyboardType(keyboardType)
                            .textContentType(resolvedContentType)
                    }
                }
                .font(.poppinsMedium(14))
                .autocapitalization(.none)
                .disableAutocorrection(true)
                .padding(.leading, 5)
                .onChange(of: fieldText) { _, _ in
                    if type == .password && validatesStrength {
                        withAnimation(.snappy) {
                            errorText = isPasswordValid ? "" : "Password must be 8+ characters, include upper/lowercase letters, a number, and a special character."
                        }
                    } else if type == .email {
                        withAnimation(.snappy) {
                            errorText = isEmailValid ? "" : "Please enter a valid email address."
                        }
                    }
                }
                
                if type == .password {
                    Button(action: {
                        isSecure.toggle()
                    }) {
                        Image(systemName: isSecure ? "eye.slash" : "eye")
                            .foregroundColor(Color.primary)
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel(isSecure ? "Show password" : "Hide password")
                    .padding(.trailing, -4)
                }
            }
        }
        .onAppear {
            if router.lastScreenPopped {
                if focusedField.wrappedValue == field {
                    focusedField.wrappedValue = nil
                }
                router.lastScreenPopped = false
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal)
        // minHeight (not a fixed height) lets the field grow with larger text sizes.
        .frame(minHeight: 51)
        .background(
            RoundedRectangle(cornerRadius: 50)
                .fill(Color.invertedPrimary).strokeBorder(Color.neutralSubtle, lineWidth: 2)
        )
    }

    /// Lets AutoFill and the Passwords app recognise the field. Email fields are
    /// `.username` because they are the account's login; a strength-checked
    /// password is a new password, so iOS can suggest a strong one.
    private var resolvedContentType: UITextContentType? {
        if let contentType { return contentType }
        switch type {
        case .email: return .username
        case .password: return validatesStrength ? .newPassword : .password
        case .phone: return .telephoneNumber
        case .normal: return nil
        }
    }

    private var keyboardType: UIKeyboardType {
        switch type {
        case .email: return .emailAddress
        case .phone: return .phonePad
        default: return .default
        }
    }
}

struct RoundedTextFieldView_Previews: PreviewProvider {
    static var previews: some View {
        VStack(spacing: 20) {
           
        }
        .padding()
    }
}
