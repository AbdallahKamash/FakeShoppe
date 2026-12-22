//
//  FormField.swift
//  FakeShoppe
//

import SwiftUI

/// A labelled text field (see DESIGN.md → Components).
///
/// The label sits above the field, so it stays visible while typing. Helper
/// text or an inline error sits below it.
///
/// Email and new-password fields check themselves when the user leaves them (not on
/// every keystroke) and write the message into `error`; once shown, an error clears
/// as soon as the input is fixed. A new-password field shows the rules as a live
/// checklist instead of a sentence. Any other error the screen writes into `error`
/// (a server error, say) shows under the field too.
struct FormField<Field: Hashable>: View {
    enum Kind: Equatable {
        case text
        case name
        case email
        /// `validatesStrength` checks a new password against the strength rule.
        /// Turn it off where the user types an existing password (sign-in).
        case password(validatesStrength: Bool)
    }

    let label: String
    @Binding var text: String
    var kind: Kind = .text
    var prompt: String? = nil
    var helper: String? = nil
    /// Shows a "12/50" counter and stops input at the limit.
    var characterLimit: Int? = nil
    /// Overrides the AutoFill content type derived from `kind`.
    var contentType: UITextContentType? = nil
    /// Overrides the keyboard derived from `kind`.
    var keyboard: UIKeyboardType? = nil
    @Binding var error: String
    /// The screen's focus state and this field's value in it.
    var focus: FocusState<Field?>.Binding
    var field: Field

    @Environment(\.layoutDirection) private var layoutDirection
    @State private var isTogglingVisibility = false
    @State private var isSecure = true
    /// Set once the user has left the field, so errors don't appear mid-typing.
    @State private var wasLeft = false

    private var isFocused: Bool { focus.wrappedValue == field }

    private var showsError: Bool { !error.isEmpty }

    private var isNewPassword: Bool { kind == .password(validatesStrength: true) }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(label)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Color.textPrimary)
                .accessibilityHidden(true)

            inputRow

            footer
        }
        .animation(Motion.quick, value: showsError)
        // Lets the sign-in screens keep this field above the keyboard.
        .background {
            if isFocused { Color.clear.id(AuthFocusedField.id).preference(key: AuthFocusedField.Key.self, value: true) }
        }
        .onChange(of: text) { _, newValue in
            if let characterLimit, newValue.count > characterLimit {
                text = String(newValue.prefix(characterLimit))
            }
            // Typing never adds an error, but fixing the input clears one at once.
            // An empty field is the screen clearing it, such as after a wrong password.
            if showsError, !newValue.isEmpty, isValid(newValue) { error = "" }
        }
        .onChange(of: isFocused) { _, focused in
            if focused {
                isTogglingVisibility = false
            } else if !isTogglingVisibility, !text.isEmpty {
                wasLeft = true
                validate()
            }
        }
        .onChange(of: showsError) { _, isShowing in
            if isShowing {
                AccessibilityNotification.Announcement(error).post()
            }
        }
        // Give up focus when the screen goes away, so going back doesn't reopen the keyboard.
        .onDisappear {
            if isFocused { focus.wrappedValue = nil }
        }
    }

    private var inputRow: some View {
        HStack(spacing: Spacing.sm) {
            Group {
                if case .password = kind, isSecure {
                    SecureField(label, text: $text, prompt: Text(resolvedPrompt).foregroundStyle(Color.textSecondary))
                } else {
                    TextField(label, text: $text, prompt: Text(resolvedPrompt).foregroundStyle(Color.textSecondary))
                }
            }
            .focused(focus, equals: field)
            // An address or a number is written left to right in every language.
            .environment(\.layoutDirection, isLeftToRight ? .leftToRight : layoutDirection)
            .font(.body)
            .foregroundStyle(Color.textPrimary)
            .keyboardType(keyboard ?? (kind == .email ? .emailAddress : .default))
            .textContentType(resolvedContentType)
            .textInputAutocapitalization(kind == .name ? .words : .never)
            .autocorrectionDisabled(kind != .text)
            .accessibilityLabel(label)
            .accessibilityHint(showsError ? error : (helper ?? ""))

            if case .password = kind {
                Button(isSecure ? "Show password" : "Hide password", systemImage: isSecure ? "eye.slash" : "eye") {
                    // Swapping the secure field for a plain one drops focus. Take it back,
                    // and don't treat that blink as the user leaving the field.
                    let wasFocused = isFocused
                    isTogglingVisibility = wasFocused
                    isSecure.toggle()
                    if wasFocused {
                        Task {
                            try? await Task.sleep(for: .milliseconds(50))
                            focus.wrappedValue = field
                        }
                    }
                }
                .labelStyle(.iconOnly)
                .buttonStyle(.link(.textSecondary))
            }
        }
        .padding(.leading, Spacing.md)
        .padding(.trailing, kind.isPassword ? Spacing.xs : Spacing.md)
        .frame(minHeight: 50)
        .background(Color.surface, in: RoundedRectangle(Radius.md))
        .overlay {
            RoundedRectangle(Radius.md)
                .strokeBorder(borderColor, lineWidth: isFocused || showsError ? 2 : 1)
        }
        .animation(Motion.quick, value: isFocused)
    }

    @ViewBuilder
    private var footer: some View {
        if isNewPassword, !text.isEmpty || isFocused {
            PasswordRulesList(password: text, showsUnmetAsErrors: wasLeft && showsError)
        } else {
            messageFooter
        }
    }

    @ViewBuilder
    private var messageFooter: some View {
        let message = showsError ? error : helper
        if message != nil || characterLimit != nil {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.xs) {
                if let message {
                    if showsError {
                        Image(systemName: "exclamationmark.circle.fill")
                            .accessibilityHidden(true)
                    }
                    Text(message)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                if let characterLimit {
                    Text("\(text.count)/\(characterLimit)")
                        .monospacedDigit()
                        .fixedSize()
                        .accessibilityLabel("\(text.count) of \(characterLimit) characters")
                }
            }
            .font(.footnote)
            .foregroundStyle(showsError ? Color.danger : Color.textSecondary)
            .transition(.opacity)
        }
    }

    /// The label is always visible, so the placeholder only shows a format hint.
    private var resolvedPrompt: String {
        prompt ?? (kind == .email ? "name@example.com" : "")
    }

    private var isLeftToRight: Bool { kind == .email || keyboard == .numberPad }

    private var borderColor: Color {
        if showsError { return .danger }
        return isFocused ? .brand : .fieldOutline
    }

    private func validate() {
        guard !isValid(text) else { return }
        switch kind {
        case .email: error = Validation.invalidEmailMessage
        case .password(validatesStrength: true): error = Validation.weakPasswordMessage
        default: break
        }
    }

    /// Whether `value` passes this field's own check (fields without one always pass).
    private func isValid(_ value: String) -> Bool {
        switch kind {
        case .email: value.isEmpty || Validation.isValidEmail(value)
        case .password(validatesStrength: true): value.isEmpty || Validation.isStrongPassword(value)
        default: true
        }
    }

    /// Lets AutoFill and the Passwords app recognise the field. Email fields are
    /// `.username` because they are the account's login; a strength-checked
    /// password is a new password, so iOS can suggest a strong one.
    private var resolvedContentType: UITextContentType? {
        if let contentType { return contentType }
        switch kind {
        case .text: return nil
        case .name: return .name
        case .email: return .username
        case .password(let validatesStrength): return validatesStrength ? .newPassword : .password
        }
    }
}

private extension FormField.Kind {
    var isPassword: Bool {
        if case .password = self { true } else { false }
    }
}

#Preview("Form fields") {
    @Previewable @State var name = "Ada"
    @Previewable @State var email = "ada@"
    @Previewable @State var emailError = "Enter a valid email address."
    @Previewable @State var password = ""
    @Previewable @FocusState var focus: Int?

    VStack(spacing: Spacing.lg) {
        FormField(label: "Name", text: $name, kind: .name, characterLimit: 40, error: .constant(""), focus: $focus, field: 0)
        FormField(label: "Email", text: $email, kind: .email, error: $emailError, focus: $focus, field: 1)
        FormField(label: "Password", text: $password, kind: .password(validatesStrength: true), helper: "At least 8 characters, with a number.", error: .constant(""), focus: $focus, field: 2)
    }
    .padding()
    .background(Color.ground)
}
