# Phase 2 gate: design system

Branch `redesign/phase-02-design-system`, 2026-12-21. Every step was committed and pushed on its own.

| Step | Commit | Result |
|---|---|---|
| Brief | `4b00cc6` | Direction contract stored as the impeccable surface brief |
| 2.1 DESIGN.md | `a6fc93a` | Colour, type, spacing, radius, elevation, motion, icons, components, imagery |
| 2.2 Colour | `1c8cbf1` | 17 asset colour sets × light, dark and both Increase Contrast variants; `Colors.swift` gone |
| 2.3 Type | `b81f029` | Bricolage Grotesque (OFL) for display, SF Pro for UI; Raleway, Nunito Sans and Poppins removed |
| 2.4 Metrics | `7115862` | `Spacing`, `Radius`; no literal corner radii outside `Theme/` |
| 2.5 Motion | `5214248` | `Motion.quick/standard/emphasized`, crossfade under Reduce Motion |
| 2.6 Symbols | `e45b83a` | Symbols sized by font, not frames |
| 2.7 Buttons | `6057a9a` | `AppButtonStyle` (four kinds, loading state); `LongButton` gone |
| 2.8 Fields | `1758bbf` | `FormField` with visible labels and announced errors |
| 2.9 Images | `aab891a` | `ImagePipeline` actor (memory and disk cache, de-duplicated loads) and `RemoteImage` |
| 2.10 Cards | `60cd233` | `ProductCard` (rail and grid), `CategoryTile`, `PromoCard`, `OrderCard` |
| 2.11 Price | `6a84d8c` | `PriceView` and `Sticker`; **finding F fixed**: the flash-sale price is now charged |
| 2.12 Toasts | `cc973e4` | Queue, actions, VoiceOver announcements, `@Environment(\.toast)` |
| 2.13 States | `d6ee4e4` | Loading skeleton, empty, error with retry |
| 2.14 Islands | `998c31f` | `BackgroundIslands` retired |
| 2.15 Gallery | `a43df0e` | `-DebugScreen gallery`, appearance and text-size switches |
| 2.16 Gate | this commit and `39af6c3` | See below |

## Checks

- **Tests:** full suite on iPhone 17e (iOS 27.2): 56 passed, 0 failed, UI tests included. New suites: `ColorTokenTests` (13 text pairs ≥ 4.5:1 in all four appearances), `ImagePipelineTests`, `PricingTests`, `ToastManagerTests`.
- **Contrast:** enforced by `ColorTokenTests`. Sticker text uses `ink` in every appearance, so it stays dark on yellow in dark mode.
- **Touch targets:** buttons 52 pt (tertiary 44 pt), wishlist heart 44 pt, toast action 44 pt, search clear 44 pt.
- **Gallery:** checked by eye in light and dark at the default text size. It found two bugs, both fixed in `a43df0e`: sale prices truncated in narrow cards, and the rail skeleton widened its parent.
- **Code review (swiftui-pro):** no `foregroundColor`, `cornerRadius`, `NavigationView` or `AnyView` left. Fixed: the wishlist heart's VoiceOver label now names the product; an unused environment read and wrapper view removed; one shadow token instead of three ad-hoc shadows.

## Left for later phases

- Tap-to-dismiss-keyboard gestures on Login, Password and Reset Password → `scrollDismissesKeyboard` when Phase 3 rebuilds auth.
- `Router` and `AuthManager` are still `ObservableObject` → Phase 3 and Phase 5.
- The Shop banner is dark grey (old colour mapping) → step 7.3 replaces it.
- `ProductCard` sold-out state needs stock data → Phase 4.
- The toast covers the toolbar while showing; acceptable, revisit with the tab bar in Phase 5.
- Not checked by eye: accessibility text sizes (AX1–AX5) in the gallery. The layouts have accessibility-size branches, but nobody has looked at them at AX5 yet.
