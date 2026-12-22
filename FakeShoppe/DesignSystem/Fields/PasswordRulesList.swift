//
//  PasswordRulesList.swift
//  FakeShoppe
//

import SwiftUI

/// The password rules as a checklist that ticks off while the user types, shown
/// under new-password fields instead of one long error sentence.
struct PasswordRulesList: View {
    let password: String
    /// After the user leaves the field, unmet rules turn red.
    var showsUnmetAsErrors = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let columns = dynamicTypeSize.isAccessibilitySize
            ? [GridItem(.flexible(), alignment: .leading)]
            : [GridItem(.flexible(), alignment: .leading), GridItem(.flexible(), alignment: .leading)]
        LazyVGrid(columns: columns, alignment: .leading, spacing: Spacing.xs) {
            ForEach(Validation.PasswordRule.allCases, id: \.self) { rule in
                let met = rule.isMet(by: password)
                Label {
                    Text(rule.label)
                } icon: {
                    Image(systemName: met ? "checkmark.circle.fill" : "circle")
                }
                .font(.footnote)
                .foregroundStyle(met ? Color.success : (showsUnmetAsErrors ? Color.danger : Color.textSecondary))
            }
        }
        .animation(Motion.quick, value: Validation.unmetRules(password))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        let unmet = Validation.unmetRules(password)
        if unmet.isEmpty { return String(localized: "Password meets every rule") }
        return String(localized: "Password still needs: \(unmet.map(\.label).formatted(.list(type: .and, width: .narrow)))")
    }
}

#Preview {
    VStack(alignment: .leading, spacing: Spacing.lg) {
        PasswordRulesList(password: "")
        PasswordRulesList(password: "abcdEFG1")
        PasswordRulesList(password: "abcd", showsUnmetAsErrors: true)
        PasswordRulesList(password: "abcdEFG1!")
    }
    .padding()
}
