# FakeShoppe design system

**World:** "Carrier bag" (see `docs/redesign/direction.md`). The shop's bag is its identity. Cobalt is the brand band and the only action tint, and the Bag fills as you shop. Everything else is native iOS.

**Code:** all tokens live in `FakeShoppe/DesignSystem/Theme/`. Views never use raw hex, literal radii, magic font sizes or ad-hoc springs.

> This file was written from the chosen direction (step 2.1). It is refreshed from the built components at the Phase 2 gate (step 2.16).

## Colour

Every colour is a named colour set in `Assets.xcassets/Colors/`, with Any, Dark, and Increase Contrast appearances. Swift exposes them as `Color.brand` and so on (`DesignSystem/Theme/Color+Tokens.swift`).

**Contrast:** every text/background pair below meets 4.5:1, in all four appearances. `FakeShoppeTests/ColorTokenTests.swift` checks this on every test run.

| Token | Light | Dark | Increase Contrast (light / dark) | Use |
|---|---|---|---|---|
| `brand` | `#1D3BFF` | `#8FA0FF` | `#0A24D6` / `#B3BFFF` | The single interactive tint: buttons, links, selected states, active tab, your Bag, order progress. 6.7:1 on white; 8.1:1 on the dark ground. |
| `brandBand` | `#1D3BFF` | `#1A30CC` | `#0A24D6` / `#1426A8` | The brand band behind the Shop title, the flash sale, the Account header and the order confirmation. **The only non-interactive use of cobalt.** |
| `brandSoft` | `#E6EAFF` | `#1B2266` | `#D6DCFF` / `#222B80` | Tinted fills behind selected chips and info toasts (never behind text that needs `brand` contrast) |
| `onBrand` | `#FFFFFF` | `#FFFFFF` | same | Text and icons on `brandBand` and on filled primary buttons in light mode (6.7:1, dark 9.0:1) |
| `onBrandSecondary` | `#D2D9FF` | `#D2D9FF` | `#FFFFFF` | Secondary text on the band (≥ 4.6:1) |
| `onBrandTint` | `#FFFFFF` | `#0B0B0D` | same | Label on a filled `brand` button (in dark mode the button is light cobalt, so its label is ink, 8.1:1) |
| `sticker` | `#FFD84D` | `#FFD84D` | `#FFCE1F` | Seals, labels and coupons (`Ticket`): "New in", sale percentage, order sticker, shop announcements. Always with `ink` text (13.7:1). |
| `ink` | `#111111` | `#111111` | `#000000` | Text on `sticker` |
| `ground` | `#F4F4F2` | `#0B0B0D` | `#FFFFFF` / `#000000` | Screen background |
| `surface` | `#FFFFFF` | `#1C1C1F` | same | Cards, rows, sheets |
| `surfaceSunken` | `#EBEBE8` | `#141416` | `#E0E0DC` / `#0F0F11` | Image wells, input fills, skeletons |
| `textPrimary` | `#111111` | `#F2F2F4` | `#000000` / `#FFFFFF` | Primary text (17.2:1 / 17.6:1) |
| `textSecondary` | `#5C5C63` | `#A3A3AD` | `#3D3D42` / `#C7C7CF` | Meta text and captions (6.0:1 on ground / 6.8:1 on dark surface) |
| `fieldOutline` | `#858581` | `#72727A` | `#5F5F5C` / `#9C9CA4` | The outline of anything typed or picked in a form, at least 3:1 |
| `hairline` | `#E2E2DE` | `#2C2C30` | `#9A9A96` / `#5A5A60` | Hairlines (decorative, so no text contrast required) |
| `success` | `#1B7F3A` | `#4CD27A` | `#146B30` / `#6FE095` | Delivered, in stock, verified (5.1:1 / 8.8:1) |
| `warning` | `#9A5200` | `#FFB547` | `#7F4400` / `#FFC86E` | Low stock, price changed (5.9:1 / 9.7:1) |
| `danger` | `#C4261B` | `#FF6B5E` | `#A51E15` / `#FF8A80` | Errors, destructive actions (5.8:1 / 6.1:1) |

**Rules**
- **Colour strategy: Committed.** Cobalt carries the top band of every main screen (roughly 30–40% of the first view). Below the band, the screen is neutral, and cobalt appears only where something is yours or can be tapped.
- **Sale is not a colour.** A sale shows the sale price in `textPrimary` semibold, the original struck through in `textSecondary`, and a yellow `sticker` with the percent off. Red stays for errors.
- **State never relies on colour alone.** Every state also has an icon or a word ("Sold out", "Price changed").

## Typography

Details are in `docs/redesign/typography.md`. Swift: `DesignSystem/Theme/Typography.swift` (`Font.screenTitle`, `.hero`, `.section`, `.sticker`, plus the system text styles).

| Token | Face | Weight | Default size | Scales with |
|---|---|---|---|---|
| `display` | Bricolage Grotesque | 800, −1 tracking | 44 | `.largeTitle` |
| `screenTitle` | Bricolage Grotesque | 800 | 34 | `.largeTitle` |
| `hero` | Bricolage Grotesque | 800 | 28 | `.title` |
| `section` | Bricolage Grotesque | 700 | 22 | `.title2` |
| `sticker` | Bricolage Grotesque | 800, uppercase, +4% tracking | 11 | `.caption2` |
| `headline`, `body`, `subheadline`, `footnote`, `caption` | SF Pro | system | system | themselves |
| `price` | SF Pro | regular (sale: semibold), `monospacedDigit()` | 15 | `.subheadline` |

## Spacing

The spacing scale uses a 4 pt base (`DesignSystem/Theme/Metrics.swift`, `Spacing`):

| Token | pt | Typical use |
|---|---|---|
| `xxs` | 2 | icon to label inside a sticker |
| `xs` | 4 | price to meta line |
| `sm` | 8 | inside a card, between stacked lines |
| `md` | 12 | between cards in a rail |
| `lg` | 16 | screen margins, card padding |
| `xl` | 24 | between sections (above a section header) |
| `xxl` | 32 | top of band to hero; empty-state padding |

**Layout rules**
- Leave more space above a section header (`xl`) than below it (`sm`).
- Screen margins are 16 pt (`lg`), and 20 pt on Pro Max-class widths through `ViewThatFits`/size classes, never hard-coded per device.

## Radius

Every corner uses `RoundedRectangle(cornerRadius:style: .continuous)`.

| Token | pt | Use |
|---|---|---|
| `sm` | 8 | stickers, small badges |
| `md` | 12 | inputs, image wells inside rows |
| `lg` | 16 | product cards |
| `xl` | 22 | hero cards, sheets content blocks |
| `band` | 30 | the bottom corners of the brand band |
| `pill` | capsule | buttons, chips |

## Elevation

- The UI is flat by default. Cards separate from the ground by colour (`surface` on `ground`), not by shadow.
- **One shadow token, `floating`** (`.floatingShadow()` in `DesignSystem/Theme/Elevation.swift`): y 8, blur 24, black at 12% (dark: 40%). Used only for things that float above content: the toast, and a dragged item.
- The tab bar and sheets use the system's Liquid Glass and materials. There is no hand-made glass.

## Motion

Defined in `DesignSystem/Theme/Motion.swift`:

| Token | Spring | Use |
|---|---|---|
| `quick` | `.snappy(duration: 0.2)` | Press feedback, toggles, the heart |
| `standard` | `.smooth(duration: 0.35)` | Content changes, sheet content swaps |
| `emphasized` | `.bouncy(duration: 0.5, extraBounce: 0.1)` | **The signature moment only:** the Bag filling, the order sticker sealing |

**Reduce Motion:** `withMotion(_:)` swaps every token for a 0.2 s opacity crossfade. Fills and stickers then appear without scale or bounce.

- No drifting background shapes. Nothing waits to appear on scroll: content is always there.
- **Depth follows the finger** (all off with Reduce Motion): hero photos slide slower than their card, cards settle back slightly at a rail's edge, a pulled-down product photo stretches, and pressed cards give a little (`.buttonStyle(.card)`).
- One authored moment per flow.

## Iconography

- **SF Symbols only.** Sizes come from the font (`.imageScale`), never `.resizable().frame`.
- **Weights:** tab bar uses the system default; toolbars `.medium`; inline symbols match their text weight.
- **Bag fill level:** the Bag tab's icon is drawn by `BagIcon`, because `bag.fill` has no variable value. It shows 0, 1–2, 3–5 and 6+ items in steps. VoiceOver reads the count, not the fill.
- **App icon:** the same bag on cobalt with a yellow price tag, layered in `AppIcon.icon` with light, dark and tinted versions.

## Components

Each component lives in `FakeShoppe/DesignSystem/` and appears in the gallery: launch a Debug build with `-DebugScreen gallery`. The gallery's toolbar switches appearance and text size (up to AX5).

| Component | File | States | Notes |
|---|---|---|---|
| Buttons: `.primary`, `.secondary`, `.tertiary`, `.destructive` | `Buttons/AppButtonStyle.swift` | normal, pressed, disabled, loading (`.isLoading(_:)`) | Full-width pills, 52 pt tall (tertiary 44 pt). Loading keeps the width, overlays a `ProgressView` and blocks taps. Disabled uses neutral colours, never reduced opacity. |
| `FormField` | `Fields/FormField.swift` | empty, focused, filled, error; secure toggle; counter | Kinds `.text`, `.name`, `.email`, `.password(validatesStrength:)`. Visible label above, helper or error below; the error is announced to VoiceOver. |
| `RemoteImage`, `ProductImage` | `Media/` | loading, loaded, failed (category symbol) | Loads through `ImagePipeline` (memory and disk cache, shared in-flight downloads). Decorative, so hidden from VoiceOver. |
| `ProductCard` | `Cards/ProductCard.swift` | regular, sale, wishlisted | `.rail(width:)` or `.grid`. Photo 4:5, name (two lines reserved so grid rows align), `PriceView`. The heart is a separate button with a 44 pt target. Sold out arrives with stock in Phase 4. |
| `ProductRow` | `Cards/ProductCard.swift` | regular, sale | List rows in Search, Wishlist and Bag. Stacks vertically at accessibility sizes. |
| `CategoryTile` | `Cards/CategoryTile.swift` | | One square cover photo, name, item count. |
| `PromoCard` | `Cards/PromoCard.swift` | | The hero inside the cobalt band: photo with a scrim, `Sticker`, `Font.hero` headline in `onBrand`, and its own white pill button (ink text). |
| `OrderCard` | `Cards/OrderCard.swift` | active, delivered | Takes plain values until the order model lands in Phase 4. Active status uses `brand`, delivered uses `success`. |
| `PriceView` | `Commerce/PriceView.swift` | regular, sale | US dollars in the shopper's locale. A sale is the sale price in semibold, the original struck through and a `−N%` sticker; it wraps onto a second line rather than truncating. VoiceOver reads "$X, was $Y, N% off". |
| `Sticker` | `Commerce/Sticker.swift` | | `ink` on `sticker`, `Font.sticker`, uppercase, `Radius.sm`. |
| Toast | `Feedback/Toast.swift` | info, success, error; optional action | Shown with `@Environment(\.toast)`. One at a time, the rest queued and exact repeats dropped. Every toast is announced; it stays longer with an action and longer still under VoiceOver. Swipe up or the "Dismiss" action closes it. |
| `LoadingStateView`, `EmptyStateView`, `ErrorStateView` | `States/StateViews.swift` | | Skeletons in rail, grid or list shape that hold still under Reduce Motion; empty wraps `ContentUnavailableView`; error has Try Again with a loading state. |

## Imagery

- **Photos:** licensed stock, credited in About (`docs/redesign/imagery.md`). Neutral backgrounds that sit on `surfaceSunken`.
- **No decorative illustration, gradients or background textures.** The band colour and the photos carry the brand.
