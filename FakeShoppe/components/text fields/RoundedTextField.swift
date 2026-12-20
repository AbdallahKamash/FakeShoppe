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
    
    // Empty fields aren't flagged while typing; the screens report empty fields on submit.
    private var isPasswordValid: Bool {
        fieldText.isEmpty || Validation.isStrongPassword(fieldText)
    }
    
    private var isEmailValid: Bool {
        fieldText.isEmpty || Validation.isValidEmail(fieldText)
    }

    /// Fields that validate themselves (email, strength-checked password) show their
    /// message under the field, so it stays visible while the user fixes it.
    private var showsInlineError: Bool {
        (type == .email || (type == .password && validatesStrength)) && !errorText.isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            fieldRow
            if showsInlineError {
                Text(errorText)
                    .font(.nunitoSans(13))
                    .foregroundStyle(Color.statusError)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal)
                    .transition(.opacity)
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
    }

    private var fieldRow: some View {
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
                        errorText = isPasswordValid ? "" : Validation.weakPasswordMessage
                    }
                } else if type == .email {
                    withAnimation(.snappy) {
                        errorText = isEmailValid ? "" : Validation.invalidEmailMessage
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
        .padding(.vertical, 8)
        .padding(.horizontal)
        // minHeight (not a fixed height) lets the field grow with larger text sizes.
        .frame(minHeight: 51)
        .background(
            RoundedRectangle(cornerRadius: 50)
                .fill(Color.invertedPrimary)
                .strokeBorder(showsInlineError ? Color.statusError : Color.neutralSubtle, lineWidth: 2)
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
