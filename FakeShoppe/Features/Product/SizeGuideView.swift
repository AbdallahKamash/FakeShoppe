//
//  SizeGuideView.swift
//  FakeShoppe
//

import SwiftUI

/// The sizes a product comes in, measured on the body, with the chosen one marked.
struct SizeGuideView: View {
    let guide: SizeGuide
    var chosen: String?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @AppStorage("sizeGuideInInches") private var inInches = Locale.current.measurementSystem == .us

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.xl) {
                    Picker("Unit", selection: $inInches) {
                        Text("Centimetres").tag(false)
                        Text("Inches").tag(true)
                    }
                    .pickerStyle(.segmented)
                    table
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        Text("How to measure").font(.headline).accessibilityAddTraits(.isHeader)
                        Text(guide.advice).foregroundStyle(Color.textSecondary)
                    }
                    .font(.callout)
                }
                .padding(Spacing.lg)
            }
            .background(Color.ground)
            .navigationTitle("Size Guide")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private var table: some View {
        VStack(spacing: 0) {
            if !dynamicTypeSize.isAccessibilitySize {
                line(String(localized: "Size"), guide.measurements)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.textSecondary)
                    .padding(.vertical, Spacing.md)
                    .accessibilityHidden(true)
            }
            ForEach(guide.rows) { row in
                let isChosen = row.size == chosen
                Divider()
                Group {
                    if dynamicTypeSize.isAccessibilitySize {
                        // No room for columns: each size becomes a small list.
                        VStack(alignment: .leading, spacing: Spacing.xs) {
                            Text(row.size).font(.headline)
                            ForEach(Array(zip(guide.measurements, row.ranges)), id: \.0) { name, range in
                                Text("\(name): \(SizeGuide.text(range, inInches: inInches))")
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        line(row.size, row.ranges.map { SizeGuide.text($0, inInches: inInches) })
                    }
                }
                .font(.callout.weight(isChosen ? .semibold : .regular).monospacedDigit())
                .foregroundStyle(isChosen ? Color.brand : Color.textPrimary)
                .padding(.vertical, Spacing.md)
                .background(isChosen ? Color.brandSoft : .clear)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Size \(row.size)")
                .accessibilityValue(zip(guide.measurements, row.ranges)
                    .map { "\($0): \(SizeGuide.text($1, inInches: inInches))" }.formatted(.list(type: .and)))
                .accessibilityAddTraits(isChosen ? .isSelected : [])
            }
        }
        .padding(.horizontal, dynamicTypeSize.isAccessibilitySize ? Spacing.lg : 0)
        .background(Color.surface)
        .clipShape(RoundedRectangle(Radius.lg))
    }

    private func line(_ first: String, _ rest: [String]) -> some View {
        HStack(spacing: 0) {
            Text(first).frame(maxWidth: .infinity)
            ForEach(Array(rest.enumerated()), id: \.offset) { Text($0.element).frame(maxWidth: .infinity) }
        }
    }
}

#Preview {
    if let guide = SizeGuide(category: "Shirts", sizes: ["XS", "S", "M", "L", "XL"]) {
        SizeGuideView(guide: guide, chosen: "M")
    }
}
