//
//  AuthScaffold.swift
//  FakeShoppe
//

import SwiftUI

/// The layout of every sign-in screen (docs/redesign/auth-flow.html): the cobalt
/// band with the title and a short line under it, then the form on the ground.
/// The system back button sits on the band.
struct AuthScaffold<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    @ViewBuilder var content: Content
    private let keyboard = KeyboardWatch.shared
    /// On an iPad the form keeps a readable width, in the middle.
    private static var columnWidth: CGFloat { 480 }
    @State private var hasFocusedField = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// What is left between the bar and the keyboard.
    @State private var height: CGFloat = 0
    @Environment(\.self) private var environment

    var body: some View {
        ScrollViewReader { scroller in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    band
                    content
                        .frame(maxWidth: Self.columnWidth)
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, Spacing.lg)
                        .padding(.top, Spacing.lg)
                        .padding(.bottom, Spacing.xxl)
                }
            }
            // Make room for the keyboard ourselves: on a screen you come back to, SwiftUI
            // leaves the keyboard's safe area off, so the form couldn't scroll at all.
            .ignoresSafeArea(.keyboard)
            .contentMargins(.bottom, keyboard.margin + (keyboard.margin > 0 ? Spacing.md : 0), for: .scrollContent)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
            .onPreferenceChange(AuthFocusedField.Key.self) { [$hasFocusedField] in $hasFocusedField.wrappedValue = $0 }
            // Let the new margin lay out first, or there is nothing to scroll past yet.
            .onChange(of: keyboard.height > 0) { _, shown in
                if shown { reveal(scroller, after: .milliseconds(100)) }
            }
            // Going back to a screen whose keyboard never went down: nothing changes, so
            // check each time it appears, once the pop has settled.
            .onAppear { reveal(scroller, after: .milliseconds(400)) }
        }
        .scrollDismissesKeyboard(.interactively)
        .scrollBounceBehavior(.basedOnSize)
        .scrollEdgeEffectHidden(true, for: .top)
        .background(Color.ground)
        // The bar is the band's colour, so the title scrolls under solid cobalt
        // instead of colliding with the back button.
        // Resolved here, because the bar's dark scheme would pick the darker cobalt.
        .toolbarBackground(Color(Color.brandBand.resolve(in: environment)), for: .navigationBar)
        .toolbarBackgroundVisibility(.visible, for: .navigationBar)
        .toolbarColorScheme(.dark, for: .navigationBar)
    }

    /// Brings the main button above the keyboard; the title scrolls under the cobalt bar, and
    /// a form that already fits doesn't move. Where there isn't room for the form and its
    /// button (large text, a small phone), the field being typed in matters more.
    private func reveal(_ scroller: ScrollViewProxy, after delay: Duration) {
        Task {
            try? await Task.sleep(for: delay)
            guard keyboard.height > 0 else { return }
            let isTight = dynamicTypeSize.isAccessibilitySize || height < 320
            withMotion(.standard) {
                if isTight && hasFocusedField {
                    scroller.scrollTo(AuthFocusedField.id, anchor: .top)
                } else {
                    scroller.scrollTo(AuthPrimaryAction.id, anchor: .bottom)
                }
            }
        }
    }

    private var band: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text(title)
                .font(.screenTitle)
                .foregroundStyle(Color.onBrand)
                .accessibilityAddTraits(.isHeader)
                .fixedSize(horizontal: false, vertical: true)
            if let subtitle {
                Text(subtitle)
                    .font(.body)
                    .foregroundStyle(Color.onBrandSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: Self.columnWidth, alignment: .leading)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, Spacing.lg)
        .padding(.top, Spacing.sm)
        .padding(.bottom, Spacing.xl)
        .background {
            // Runs up under the navigation bar and the status bar, and stays filled
            // when the page is pulled down.
            UnevenRoundedRectangle(bottomLeadingRadius: Radius.band, bottomTrailingRadius: Radius.band, style: .continuous)
                .fill(Color.brandBand)
                .padding(.top, -1000)
        }
    }
}

/// How much of the screen the keyboard covers, for screens that make room for it themselves.
@MainActor
@Observable
final class KeyboardWatch {
    static let shared = KeyboardWatch()
    /// The keyboard's height over the screen; zero when it is down.
    private(set) var height: CGFloat = 0
    /// The same without the home indicator's strip, which a scroll view already leaves free.
    private(set) var margin: CGFloat = 0
    @ObservationIgnored private var observer: NSObjectProtocol?

    private init() {
        observer = NotificationCenter.default.addObserver(
            forName: UIResponder.keyboardWillChangeFrameNotification, object: nil, queue: .main
        ) { note in
            guard let end = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
            let screen = note.object as? UIScreen
            MainActor.assumeIsolated {
                let screenHeight = screen?.bounds.height ?? end.maxY
                let height = max(0, screenHeight - end.minY)
                let window = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first
                KeyboardWatch.shared.height = height
                KeyboardWatch.shared.margin = max(0, height - (window?.safeAreaInsets.bottom ?? 0))
            }
        }
    }

    /// Starts watching. Called at launch, so the first keyboard is seen.
    static func start() { _ = shared }
}

/// Marks the field being typed in, for `AuthScaffold`.
enum AuthFocusedField {
    static let id = "auth-focused-field"

    nonisolated struct Key: PreferenceKey {
        static let defaultValue = false
        static func reduce(value: inout Bool, nextValue: () -> Bool) { value = value || nextValue() }
    }
}

/// Marks a screen's main button, so `AuthScaffold` can keep it above the keyboard.
enum AuthPrimaryAction {
    static let id = "auth-primary-action"
}

extension View {
    /// The auth screen's main button. The scaffold scrolls it into view, with a
    /// little room under it, when the keyboard opens.
    func authPrimaryAction() -> some View {
        padding(.bottom, Spacing.md)
            .id(AuthPrimaryAction.id)
            .padding(.bottom, -Spacing.md)
    }
}

#Preview {
    NavigationStack {
        AuthScaffold(title: "Create your account", subtitle: "Takes a minute. Your bag follows you to any device.") {
            Button("Create account") {}.buttonStyle(.primary)
        }
    }
}
