//
//  RoundedTextField.swift
//  FitFIt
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

struct RoundedTextField: View {
    @State private var text: String = ""
    @State private var isSecure: Bool = true
    
    var hintText: String = ""
    var type: TextFieldType = .normal
    
    // Example country code and flag
    var countryFlag: String = "🇺🇸"
    var countryCode: String = "+1"

    var body: some View {
        HStack {
            // Country flag + code for phone
            if type == .phone {
                HStack(spacing: 4) {
                    CountryFlag(code: "ly")
                    Image(systemName: "chevron.down").resizable().frame(width: 12, height: 7).padding(.leading, 3)
                    RoundedRectangle(cornerRadius: 2).frame(width: 1, height: 24).padding(.leading, 6)
                }
            }
            
            // TextField / SecureField
            ZStack {
                if type == .password && isSecure {
                    SecureField(hintText, text: $text)
                        .keyboardType(keyboardType)
                } else {
                    TextField(hintText, text: $text)
                        .keyboardType(keyboardType)
                }
            }
            .font(.poppinsMedium(14))
            .autocapitalization(.none)
            .disableAutocorrection(true)
            .padding(.leading, 5)
            
            // Show/Hide button only for password
            if type == .password {
                Button(action: {
                    isSecure.toggle()
                }) {
                    Image(systemName: isSecure ? "eye.slash" : "eye")
                        .foregroundColor(.gray)
                }
                .padding(.trailing, 8)
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal)
        .background(
            RoundedRectangle(cornerRadius: 50)
                .fill(Color.grayLight6).strokeBorder(Color.grayLight1, lineWidth: 2).frame(height: 51)
        )
    }

    // Keyboard type based on field type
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
            RoundedTextField(hintText: "Normal text", type: .normal)
            RoundedTextField(hintText: "Email", type: .email)
            RoundedTextField(hintText: "Password", type: .password)
            RoundedTextField(hintText: "Phone number", type: .phone)
        }
        .padding()
    }
}
