//
//  OneTimeCodeField.swift
//  FakeShoppe
//

import SwiftUI

/// A code typed into six boxes. One hidden text field takes the input, so iOS can
/// still fill the code in from Mail and paste works; the boxes only draw it.
struct OneTimeCodeField: View {
    @Binding var code: String
    let length: Int
    var hasError = false
    var focus: FocusState<Bool>.Binding

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            TextField("", text: $code)
                .keyboardType(.numberPad)
                .textContentType(.oneTimeCode)
                .focused(focus)
                // Invisible but still on screen, so it keeps focus and AutoFill. It covers
                // the boxes, so VoiceOver finds it by touch and draws its cursor around them.
                .foregroundStyle(.clear)
                .tint(.clear)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .opacity(0.02)
                .accessibilityLabel("Confirmation code, \(length) digits")
                .accessibilityValue(code.isEmpty ? String(localized: "Empty") : code.map(String.init).joined(separator: " "))

            HStack(spacing: Spacing.sm) {
                ForEach(0..<length, id: \.self) { index in
                    box(at: index)
                }
            }
            // Codes read left to right in every language.
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityHidden(true)
        }
        .contentShape(Rectangle())
        .onTapGesture { focus.wrappedValue = true }
        .phaseAnimator([0, -8, 8, 0], trigger: hasError) { content, offset in
            content.offset(x: reduceMotion || !hasError ? 0 : offset)
        } animation: { _ in .snappy(duration: 0.08) }
    }

    private func box(at index: Int) -> some View {
        let digits = Array(code)
        let isCurrent = focus.wrappedValue && index == min(digits.count, length - 1)
            && digits.count < length
        return ZStack {
            if index < digits.count {
                Text(String(digits[index]))
                    .font(.title.weight(.semibold).monospacedDigit())
                    .minimumScaleFactor(0.5)
                    .foregroundStyle(Color.textPrimary)
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.6).combined(with: .opacity))
            } else if isCurrent {
                Capsule()
                    .fill(Color.brand)
                    .frame(width: 2, height: 26)
                    .phaseAnimator([1.0, 0.2]) { caret, opacity in caret.opacity(opacity) }
                        animation: { _ in .easeInOut(duration: 0.5) }
            }
        }
        .frame(maxWidth: 52)
        .frame(height: 60)
        .frame(maxWidth: .infinity)
        .background(Color.surface, in: RoundedRectangle(Radius.md))
        .overlay {
            RoundedRectangle(Radius.md)
                .strokeBorder(hasError ? Color.danger : (isCurrent ? Color.brand : Color.fieldOutline),
                              lineWidth: hasError || isCurrent ? 2 : 1)
        }
        .animation(Motion.quick, value: code)
    }
}

#Preview {
    @Previewable @State var code = "48"
    @Previewable @FocusState var focused: Bool
    VStack(spacing: Spacing.xl) {
        OneTimeCodeField(code: $code, length: 6, focus: $focused)
        OneTimeCodeField(code: .constant("123456"), length: 6, hasError: true, focus: $focused)
    }
    .padding()
    .background(Color.ground)
}
