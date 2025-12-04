import SwiftUI

struct PasswordField: View {
    var isPin = false
    var obscured = false
    var isSecured: Bool = false
    var numbersOnly: Bool = false
    var rightAction: () -> Void = {}
    var wrongAction: () -> Void = {}
    
    // Configuration
    let length: Int
    
    @State private var digits: [String]
    @FocusState private var focusedIndex: Int?
    @State private var isInvalid = false
    
    init(isPin: Bool = false, obscured: Bool = true, length: Int, isSecured: Bool = false, numbersOnly: Bool = false, rightAction: @escaping () -> Void = {}, wrongAction: @escaping () -> Void = {}) {
        self.isPin = isPin
        self.obscured = obscured
        self.length = length
        self.isSecured = isSecured
        self.numbersOnly = numbersOnly
        self.rightAction = rightAction
        self.wrongAction = wrongAction
        self._digits = State(initialValue: Array(repeating: "", count: length))
    }
    
    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<length, id: \.self) { i in
                ZStack {
                    BackspaceTextField(
                        text: $digits[i],
                        isSecure: isPin ? obscured : false,
                        keyboardType: numbersOnly ? .numberPad : .asciiCapable,
                        textColor: isPin ? .label : .clear
                    ) {
                        // This closure handles "Delete on EMPTY field"
                        if digits[i].isEmpty && i > 0 {
                            focusedIndex = i - 1
                        }
                    }
                    .textContentType(isSecured ? .password : nil)
                    .focused($focusedIndex, equals: i)
                    .onChange(of: digits[i]) { oldValue, newValue in
                        handleInput(at: i, old: oldValue, new: newValue)
                    }
                    .modifier(
                        FieldStyleModifier(
                            isPin: isPin,
                            isFilled: !digits[i].isEmpty,
                            isInvalid: isInvalid
                        )
                    )
                }
                .onTapGesture {
                    if focusedIndex == nil {
                        focusedIndex = digits.firstIndex(where: { $0.isEmpty }) ?? 0
                    } else {
                        focusedIndex = i
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 20)
        .onAppear {
            focusedIndex = 0
        }
    }
    
    private func resetFields() {
        digits = Array(repeating: "", count: length)
        focusedIndex = isPin ? 0 : -1
    }
    
    
    
    private func handleInput(at index: Int, old: String, new: String) {
        let filtered = numbersOnly ? new.filter { $0.isNumber } : new
        
        if filtered.isEmpty && old.isEmpty {
            // Already empty, handled by BackspaceTextField closure
            digits[index] = ""
        } else if filtered.count > 1 {
            // Paste or Fast Typing
            digits[index] = String(filtered.prefix(1))
            if index < length - 1 {
                focusedIndex = index + 1
            } else {
                focusedIndex = nil
                print("Final: \(digits.joined())")
            }
        } else if filtered.count == 1 {
            // Valid Entry
            digits[index] = filtered
            if index < length - 1 {
                focusedIndex = index + 1
            } else {
                if digits.joined() == "12345" {
                    print("Final: \(digits.joined())")
                    focusedIndex = nil
                    rightAction()
                } else {
                    isInvalid = true
                    
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        isInvalid = false
                        resetFields()
                    }
                    
                }
            }
        } else if filtered.isEmpty && old.count == 1 {
            digits[index] = ""
            if !isPin {
                if index > 0 {
                    focusedIndex = index - 1
                }
            }
        } else {
            digits[index] = ""
        }
    }
}

// MARK: - Visual Modifiers
struct FieldStyleModifier: ViewModifier {
    let isPin: Bool
    let isFilled: Bool
    let isInvalid: Bool
    
    func body(content: Content) -> some View {
        if isPin {
            // Original Square Look
            content
                .font(.custom("Raleway", size: 24).bold())
                .frame(width: 49, height: 52)
                .background(isInvalid ? .red : Color.grayLight6)
                .clipShape(RoundedRectangle(cornerRadius: 11))
                .multilineTextAlignment(.center)
                .animation(.bouncy, value: isInvalid)
        } else {
            // Circle Password Look
            ZStack {
                content // The hidden text field logic sits here
                
                // The Visual Overlay
                Circle()
                    .fill(isInvalid ? .red : isFilled ? Color.bluePure : Color.grayLight6)
                    .frame(width: 20, height: 20).animation(.bouncy, value: isFilled).animation(.none, value: isInvalid)
            }
            .frame(width: 30, height: 40) // Touch target size
        }
    }
}

// MARK: - UIKit Wrapper
private struct BackspaceTextField: UIViewRepresentable {
    @Binding var text: String
    var isSecure: Bool
    var keyboardType: UIKeyboardType
    var textColor: UIColor
    var onBackspaceWhenEmpty: () -> Void
    
    func makeUIView(context: Context) -> UITextField {
        let tf = BackspaceAwareTextField()
        tf.delegate = context.coordinator
        tf.keyboardType = keyboardType
        tf.textContentType = .oneTimeCode
        tf.textAlignment = .center
        tf.isSecureTextEntry = isSecure
        tf.textColor = textColor
        tf.tintColor = textColor == .clear ? .clear : .systemBlue // Hide cursor if text is hidden
        
        if let descriptor = UIFontDescriptor.preferredFontDescriptor(withTextStyle: .body).withDesign(.default)?.withSymbolicTraits(.traitBold) {
            tf.font = UIFont(descriptor: descriptor, size: 24)
        } else {
            tf.font = UIFont.systemFont(ofSize: 24, weight: .bold)
        }
        
        tf.addTarget(context.coordinator, action: #selector(Coordinator.textDidChange(_:)), for: .editingChanged)
        return tf
    }
    
    func updateUIView(_ uiView: UITextField, context: Context) {
        if uiView.text != text { uiView.text = text }
        if uiView.isSecureTextEntry != isSecure { uiView.isSecureTextEntry = isSecure }
    }
    
    func makeCoordinator() -> Coordinator { Coordinator(text: $text, onBackspaceWhenEmpty: onBackspaceWhenEmpty) }
    
    final class Coordinator: NSObject, UITextFieldDelegate {
        @Binding var text: String
        let onBackspaceWhenEmpty: () -> Void
        
        init(text: Binding<String>, onBackspaceWhenEmpty: @escaping () -> Void) {
            self._text = text
            self.onBackspaceWhenEmpty = onBackspaceWhenEmpty
        }
        
        @objc func textDidChange(_ sender: UITextField) { self.text = sender.text ?? "" }
    }
    
    final class BackspaceAwareTextField: UITextField {
        override func deleteBackward() {
            if (text ?? "").isEmpty { (delegate as? Coordinator)?.onBackspaceWhenEmpty() }
            super.deleteBackward()
        }
        // Fix for cursor jumping or selection issues in some contexts
        override func closestPosition(to point: CGPoint) -> UITextPosition? {
            let beginning = self.beginningOfDocument
            let end = self.position(from: beginning, offset: self.text?.count ?? 0)
            return end
        }
    }
}

// MARK: - Previews
#Preview("Pin Mode") {
    PasswordField(isPin: true, length: 4)
}

#Preview("Password Mode") {
    PasswordField(isPin: false, length: 6)
}
