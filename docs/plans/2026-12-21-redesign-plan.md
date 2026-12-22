# FakeShoppe — Redesign & Rebuild Plan (12 phases)

**Date:** 2026-12-21
**Scope:** All of the app as it is today:
- 50 Swift files (~5,300 lines), 41 unit tests and 3 UI tests
- the Xcode project
- the live Supabase project `bpsowhqurvvshfifqmat`, with one table, `public.profiles`, and the `delete_user()` RPC
- `docs/`
- the root `index.html`

**Goal:** A redesigned, modern, native-feeling shopping app with:
- a clear flow from first launch to order
- a real design system
- Swift 6 architecture
- real backend integrations (catalog, cart, orders, avatars, email)
- system integrations (widgets, Live Activities, App Intents, Spotlight)
- a test and release pipeline that makes it a strong portfolio piece

**Status:** Plan only. No code, schema or dashboard changes have been made.

**Skills this plan uses:**

| Skill | Used for |
|---|---|
| `brainstorming` | Direction decisions, Phase 1 |
| `impeccable` | `init` / `document` / `critique` / `audit` / `polish` / `harden` / `onboard` / `animate` / `delight` / `typeset` / `layout` / `colorize` / `clarify` / `adapt` / `optimize` |
| `ui-ux-pro-max` | `--domain ux`, `--stack swiftui` and the pre-delivery checklist |
| `swiftui-pro` | Every SwiftUI change, and a review pass at the end of each phase |
| `swift-concurrency` | Swift 6 migration |
| `swift-testing-pro` | Tests |
| `swiftui-app-design:flow` / `:screen` / `:review` | Flows and screens |
| `swiftui-expert-skill` | Adaptivity, Liquid Glass, iPhone Duo |
| `systematic-debugging` | Bugs |
| `verification-before-completion` | Before any "done" |
| `ios-app-review-prep` | Release |

---

## Ground rules (apply to every phase)

1. **Deployment target stays at iOS 26.0.** Newer APIs go behind `#available`. The target is never bumped silently.
2. **No new third-party packages without your OK.** Native frameworks come first: PhotosUI, PassKit, AuthenticationServices, WidgetKit, ActivityKit, AppIntents and CoreSpotlight. The existing packages stay: supabase-swift ≥ 2.5.1 and TOCropViewController ≥ 3.1.1.
3. **It's a portfolio demo.** Checkout is mocked and takes no real payments. Apple Pay runs in a demo or sandbox configuration only. Test accounts only.
4. **Steps marked 🔑 need you.** These are the Apple Developer portal, the Supabase dashboard, Resend domain DNS, App Store Connect, or a decision only you can make. Everything else can be done from the repo.
5. **Schema changes are SQL migration files in the repo** (`supabase/migrations/`). They are applied deliberately, never ad hoc from the dashboard.
6. **Every phase ends the same way:**
   - a clean build with no warnings
   - the unit and UI tests passing
   - a `swiftui-pro` review of the files touched
   - an `impeccable critique` (or native `audit`) of the screens touched
   - a walkthrough on a small iPhone (SE / 16e) and a large one (Pro Max), in light and dark, at the default text size and at AX5
7. **Commits:**
   - one logical change per commit
   - never a `Co-Authored-By` line or a "Generated with" line (your global rule)
   - straight to `main`, pushed after each step (phase branches were dropped on 2026-12-21)

**Step format:** `N.M` **What to do.** Details. — *Files* · *Skill* · *Done when*.

---

## Where the app stands today

The 2026-12-20 audit (`docs/plans/2026-12-20-codebase-audit-plan.md`) is now **mostly out of date**, so this plan does not redo it.

| Audit item | State now |
|---|---|
| 1.1 Deep-link casing | **Done**: `DeepLink.swift` lowercases scheme and host |
| 1.2 Auth listener dropped | **Done**: stored `authChangesTask` over `authStateChanges` (`AuthManager.swift:63-80`) |
| 1.3 Strength rule on sign-in | **Done**: `validatesStrength: false` (`PasswordView.swift:79`) |
| 1.4 Force-unwrap crashes | **Done**: `Router.pop` guard, `currentPage ?? 0`, `NamePriceHScroller` removed |
| 1.6 Welcome spinner / dots | **Done** (the dots are still custom and not accessible; see 5.13) |
| 1.8 / 1.9 Offline logout, blank launch | **Done**: `SessionCheck.unreachable` and `LaunchView` |
| 2.3 Verify before auth | **Done**: sign in first, then catch `.emailNotConfirmed` |
| 2.4 Orphaned users | **Mostly done**: the profile is upserted at first session. Still client-side (see 4.4) |
| 2.5 Swallowed errors | **Mostly done**. ForgotPassword still shows raw `error.localizedDescription` (see 5.10) |
| 2.6 Wrong email on Forgot | **Done**: `Route.forgotPassword(email:)` |
| 2.9 `@AppStorage` in the object | **Done**: one Codable `storedProfile` |
| 2.11 Error-string matching | **Done**: `AuthFailure` maps `AuthError.errorCode` |
| 3.1–3.3, 3.7 Timers and toasts | **Done**: `.task`-based islands, banner, countdowns and toast |
| 4.1, 4.3–4.5, 4.7, 4.8, 4.11 | **Done**: back buttons, labels, Dynamic Type fonts, 44 pt targets, Reduce Motion, keyboard scroll, content types |
| 4.9 Dead controls | **Partly done**: they now toast "coming soon". This plan replaces them with real features |
| 5.3 / 5.9 Item IDs, previews | **Done** |

### Still open, and found during this read-through

**Data**
- **A.** `updateProfile` → `fetchProfileByID` rebuilds `currentProfile` with `image: nil` (`AuthManager.swift:363-371, 431`). Every update therefore drops the photo, and `PFP.onAppear` refetches it every time (`ProfileView.swift:138-146`). There are four overlapping profile fetches.
- **B.** The upsert and update send the **strings** `"true"`/`"false"` into **boolean** columns (`AuthManager.swift:159-165, 417-418`). The live schema is `bool`, so this works only because PostgREST coerces the strings.
- **C.** `verified` is a client-written column. Supabase's `emailConfirmedAt` should be the source of truth.
- **D.** The avatar is a full-size base64 JPEG in a `text` column (`ImageCoding.swift`, `profiles.image`).
- **E.** The catalog is hard-coded (`FakeData.swift`, 60-odd items) with `example.com` image URLs. The pictures are SF Symbols. The shop sections are fixed slices (`Catalog.swift:31-35`).
- **F.** The flash-sale grid shows "-20%" (`FlashSaleGrid.swift:29`), but the product page and cart charge full price (`ProductDetailView.swift:43`, `ShopStore.swift:47-51`).
- **G.** The cart, wishlist and history are on the device only (`ShopStore` → UserDefaults). They don't follow the account. Sign out wipes them.

**Placeholders and unfinished UI**
- **H.** Placeholders still on screen:
  - `BannerSlide` shows grey blocks labelled "0"–"4" (`ShopView.swift:150-156`)
  - the announcement is lorem ipsum (`ProfileView.swift:167`)
  - Welcome copy is four plain sentences on cards
- **I.** "Coming soon" features: Checkout, My Orders (To Pay / To Receive / To Review), My Activity, See All ×3, photo search, Scan barcode and Menu.

**Code**
- **J.** Architecture:
  - `SWIFT_VERSION = 5.0`
  - `ObservableObject` and `@Observable` are mixed
  - the `supabase` client is a global
  - views call `ToastManager.shared` directly
  - `RoundedTextField` reads `@EnvironmentObject Router` only for the `lastScreenPopped` hack (`RoundedTextField.swift:18, 65-72`; `Router.swift:43`)
  - `backHomeThen` sleeps for 200 ms (`Router.swift:53-59`)
  - `LoginView` signs out as a side effect of tapping Next (`LoginView.swift:116`)
- **K.** Deprecated API: `foregroundColor` (`WelcomeView`, `Toast`, `RoundedTextField`), `autocapitalization` / `disableAutocorrection` (`RoundedTextField.swift:97-98`), `CircularProgressViewStyle()`, and `PreviewProvider` (`RoundedTextField.swift:158`).

**Navigation**
- **L.** One `NavigationStack` wraps the whole `TabView` (`NavigationRootView.swift:56-65`):
  - a product pushed from any tab covers the tab bar
  - switching tabs resets the path (`Router.showTab`)
  - tabs have no independent history

**Supabase advisors**
- **M.** `delete_user()` is a `SECURITY DEFINER` function that signed-in users can call (it's intended, but it has to be documented and hardened). Leaked-password protection is **off**.

**Repo**
- **N.** Likely-unused assets: about 250 flag SVGs (only the unused `.phone` field type uses them), `gear-1`, `menu-1` and `scanner-1`. Three font families: Raleway, Nunito Sans and Poppins. There is no `PRODUCT.md` or `DESIGN.md`. The root `index.html` and `docs/email-templates/` aren't connected to anything.

---

## Phase 1 — Baseline, product brief & design direction

*Why first:* every later screen decision depends on who the app is for and what world it lives in. `impeccable context` reported **no PRODUCT.md**, so this is a redesign without a brief.

1.1 **Record a clean baseline build.**
- Build for the iOS 26 simulator and log every warning (count and file).
- Run `xcodebuild test` and record the pass/fail counts.
- *Files:* `docs/plans/baseline-2026-12.md` · *Skill:* `verification-before-completion` · *Done when:* a table of warnings and test results is committed.

1.2 **Capture "before" screenshots of every screen.**
- Screens: Start, Login, Password, Create Account, Verify, Forgot, Reset, Welcome, Shop, Search, Wishlist, Cart, Profile, Settings, Product.
- Take each in light and dark, at the default text size and at AX5, on an iPhone SE and a Pro Max.
- *Files:* `docs/redesign/before/` · *Skill:* iOS Simulator `control` · *Done when:* 15 screens × 4 variants are saved and named consistently.

1.3 **Mark the old audit as superseded.**
- Add a header to `2026-12-20-codebase-audit-plan.md` that links here and lists the items that are now done (the table above).
- *Done when:* nobody can follow the stale plan by mistake.

1.4 **Write the product brief (`impeccable init`).** 🔑
- Who the app is for: a hiring manager or a design reviewer exploring a believable fashion store, plus the "shopper" persona the store pretends to serve.
- What success looks like: an end-to-end flow from browse to order in under 60 s, and no dead controls.
- Anti-goals: a template look, fake-looking UI, "coming soon" toasts.
- *Files:* `PRODUCT.md` · *Skill:* `impeccable init`, `brainstorming` · *Done when:* you approve PRODUCT.md.

1.5 **Decide the visual direction.** 🔑
- My recommendation: **keep the blue identity** (`#0052FF`), refined into a calm, editorial, image-led store: generous whitespace, product photography as the hero, and Liquid Glass reserved for chrome.
- I'm **not** adopting the generic green/orange/Rubik palette that `ui-ux-pro-max --design-system` suggested for "ecommerce fashion". It came from a generic query and would throw away the existing brand.
- Present two or three directions as side-by-side mockups:
  - (a) refined blue editorial
  - (b) bolder block-based blue
  - (c) monochrome luxury with a blue accent
- *Skill:* `impeccable` new-work world, `brainstorming` visual companion · *Done when:* one direction is picked and written into PRODUCT.md.

1.6 **Pick the typography.**
- Go from three families to two. Keep **Nunito Sans** for body and UI. For display, keep Raleway or swap to a sharper display face, decided in 1.5. Drop **Poppins** (it's only used inside text fields).
- *Files:* `FontsExtensions.swift`, `Info.plist` UIAppFonts, `fonts/` · *Skill:* `impeccable typeset`, `ui-ux-pro-max --domain typography` · *Done when:* the choice is recorded with a type scale (see 2.3).

1.7 **Map the target information architecture.**
- Tabs: **Shop · Search · Wishlist · Bag · Account**, five in total.
- The Search tab keeps `role: .search`.
- "Cart" is renamed "Bag" to suit a fashion store. 🔑 Confirm the naming.
- *Files:* `docs/redesign/ia.md` · *Skill:* `ui-ux-pro-max --domain ux` ("bottom nav limit"), `navigation-design` · *Done when:* a sitemap shows every screen and how you reach it.

1.8 **Map the end-to-end journeys.** Three of them:
- **First launch:** Start → Sign up → Verify → Onboarding → Shop.
- **Returning user:** Launch → Shop (session restored).
- **Purchase:** Shop → Product → Add → Bag → Checkout → Confirmation → Orders → Live Activity.

Record each step's state, its failure states and its exits.
- *Files:* `docs/redesign/journeys.md` · *Skill:* `swiftui-app-design:flow`, `user-journey-map` · *Done when:* every arrow has a defined error path.

1.9 **Inventory every interactive control and its fate.**
- List each control that's live, "coming soon" or decorative, and assign it to a phase in this plan or delete it.
- Examples: Scan barcode → barcode search (8.12). Menu → removed. My Activity → Orders (10.3).
- *Done when:* no control is left without a destination.

1.10 **Decide the backend scope.** 🔑
- Move the catalog, bag, wishlist, orders and avatars to Supabase (Phase 4).
- **Alternatives considered:**
  - (a) keep everything local and fake (rejected: it doesn't show backend skill)
  - (b) full Supabase (recommended)
  - (c) a third-party commerce API such as Shopify Storefront (rejected: a new dependency, and it hides your own backend work)
- *Done when:* the decision is recorded in PRODUCT.md.

1.11 **Decide the sign-in methods.** 🔑
- My recommendation:
  - email + password on **one screen**, instead of today's two-step email → password
  - email OTP, kept
  - **Sign in with Apple**, which needs a developer account and Supabase Apple provider setup
  - passkeys only as a stretch goal
- *Done when:* recorded, with the 🔑 setup steps listed in Phase 5.

1.12 **Decide what checkout depth means.** 🔑
- Address → delivery option → payment (Apple Pay demo sheet or a "demo card") → review → place order.
- No real charges. The order row is written to Supabase.
- *Done when:* recorded.

1.13 **Source the product imagery.** 🔑
- Real product photos are the single biggest visual upgrade. Options:
  - (a) licensed stock with a commercial-use license (for example Unsplash), stored in Supabase Storage
  - (b) generated flat-lay renders made with `impeccable-asset-producer` from an approved comp
  - (c) keep the SF Symbols as a fallback only
- *Done when:* the source and license are recorded, plus a list of about 60 images with their target sizes (1:1 at 1200 px, and 4:5 at 1080×1350).

1.14 **Define the success metrics.**
- Cold launch to interactive under 1 s on a warm cache.
- Zero "coming soon" toasts.
- The impeccable audit score goes from 8/20 to at least 17/20.
- VoiceOver can complete a purchase.
- Zero compiler warnings.
- At least 70% unit coverage on stores and services.
- *Done when:* the metrics are in PRODUCT.md.

1.15 **Prune dead assets.**
- Delete `flags/` (~250 SVGs), `gear-1`, `menu-1`, `scanner-1`, `CountryFlag.swift` and the `.phone` field type, after a grep shows they're unused.
- Decide what to do with the root `index.html` (move it to `web/` or delete it). 🔑
- *Done when:* the build passes and the asset catalog has only assets that are used.

1.16 **Phase gate.**
- PRODUCT.md is approved, the direction is chosen and the IA is signed off.
- Branch `redesign/phase-01-direction` is merged.

---

## Phase 2 — Design system & component library

> **Phase 1 outcomes override this plan** (decided 2026-12-21). Where a later step says otherwise, these win:
> - **Direction:** "Carrier bag", not "refined blue editorial". Cobalt `#1D3BFF` is the brand band and the one action tint, sticker yellow `#FFD84D` is for seals only, and the grounds are off-white `#F4F4F2`. The old `#0052FF`, Raleway and Nunito Sans are not commitments. See `docs/redesign/direction.md`.
> - **Type:** SF Pro for all UI, Bricolage Grotesque for display only. All three current fonts go. See `docs/redesign/typography.md` (this replaces 1.6's "keep Nunito Sans").
> - **IA:** Shop · Search · Wishlist · Bag · Account, one stack per tab, checkout as a sheet, and the Shop search field removed. See `docs/redesign/ia.md`.
> - **Controls:** every dead control's destination is in `docs/redesign/inventory.md`.
> - **Catalog:** 95 products (not about 60). Imagery is in `docs/redesign/imagery.md`.
> - **First step of Phase 2, before any UI code:** record the direction contract as the impeccable surface brief (`impeccable surface-brief write`), with the FORM line naming its list position and `seed:7cf772678de238e3`.

*Why:* today's tokens are good bones (`Colors.swift`), but sizes, radii and spacing are ad hoc in every view. For example, corner radii of 6, 7, 8, 9, 10, 16, 20, 30 and 50 are all in use.

2.1 **Write DESIGN.md from the chosen direction.**
- Cover color roles, the type scale, spacing, radii, elevation, motion, iconography and imagery rules.
- *Files:* `DESIGN.md` · *Skill:* `impeccable document` (after build), `impeccable` new-work · *Done when:* each token has a name, a value and a usage rule.

2.2 **Move the colors into the asset catalog as named color sets** (Any / Dark / High Contrast).
- Replace `UIColor { traitCollection in … }` closures and `Color(hex:)` with them.
- Roles:
  - `brand`, `brandSoft`
  - `surface`, `surfaceRaised`, `surfaceSunken`
  - `textPrimary`, `textSecondary`
  - `separator`
  - `success`, `warning`, `danger`
  - `sale`
- *Files:* `Assets.xcassets/Colors/`, `Theme/Color+Tokens.swift` · *Skill:* `color-system-designer-ux`, `dark-mode-implementation` · *Done when:* no `Color(hex:)` remains in views, and every pair passes 4.5:1 (checked with the contrast script).

2.3 **Build a semantic type scale.**
- Styles: `.display`, `.title1`–`.title3`, `.headline`, `.body`, `.callout`, `.footnote`, `.caption`, `.price`.
- Each maps to a custom font with `relativeTo:` a system text style, replacing `.raleway(21)` and friends with magic numbers.
- *Files:* `Theme/Typography.swift`, all views · *Skill:* `typography-system`, `impeccable typeset` · *Done when:* a grep for `\.raleway\(|\.nunitoSans\(` in `Features/` returns nothing.

2.4 **Define spacing and radius tokens.**
- Spacing: `Spacing.xxs…xxl` on a 4-pt base.
- Radii: `Radius.sm 8 / md 12 / lg 20 / pill`. Use `RoundedRectangle(cornerRadius:style: .continuous)` everywhere.
- *Files:* `Theme/Metrics.swift` · *Skill:* `spacing-system`, `impeccable layout` · *Done when:* no literal radius outside `Theme/`.

2.5 **Set motion tokens.**
- `Motion.quick` (snappy, 0.2 s), `Motion.standard` (smooth, 0.35 s) and `Motion.emphasized` (bouncy).
- Add a single `withMotion(_:reduceMotion:)` helper that crossfades when Reduce Motion is on.
- *Files:* `Theme/Motion.swift` · *Skill:* `animation-system`, `motion-design-guide` · *Done when:* views stop picking `.spring()` / `.bouncy` / `.snappy` ad hoc.

2.6 **Use SF Symbols consistently.**
- One weight and scale per context (tab, toolbar, inline).
- Replace raw image glyphs such as `arrow.forward.circle.fill` resized to 30×30 with `Label` and symbol fonts.
- *Skill:* `icon-system-guide` · *Done when:* no `.resizable().frame(width: 30…)` on a symbol.

2.7 **Replace `LongButton` with a `ButtonStyle` family.**
- Styles: `.primary`, `.secondary`, `.tertiary` and `.destructive`, with pressed, disabled and loading states (an inline `ProgressView` and `.disabled`).
- Use the system `.glassProminent` / `.glass` where the direction calls for it (iOS 26).
- *Files:* `DesignSystem/Buttons/` · *Skill:* `swiftui-pro` (views), `component-library` · *Done when:* the opacity-0.5 disabled hacks (`ProductDetailView.swift:69`, `VerifyEmailView.swift:149`) are gone.

2.8 **Rebuild `RoundedTextField` as `FormField`.**
- A visible label (not placeholder-only), helper text, an inline error and the error border.
- Use the modern modifiers: `.textInputAutocapitalization(.never)` and `.autocorrectionDisabled()`.
- Remove the `Router` dependency and the `lastScreenPopped` hack.
- Variants: secure toggle and character counter.
- *Files:* `DesignSystem/Fields/FormField.swift`; delete `RoundedTextField.swift` · *Skill:* `form-design-guide`, `ui-ux-pro-max --domain ux` ("form labels", "preserve input") · *Done when:* all auth forms use it and VoiceOver reads label, value and error.

2.9 **Make a `ProductImage` v2 that loads real images.**
- Load the remote image with a cached loader: `URLCache` sized at 100 MB, or a small `ImagePipeline` actor.
- Show a blur-hash or brand-tint placeholder, and fall back to an SF Symbol on failure.
- Keep a fixed aspect ratio so the layout doesn't shift.
- *Files:* `DesignSystem/Media/RemoteImage.swift` · *Skill:* `swiftui-pro` (performance), `loading-state-designer` · *Done when:* scrolling the shop re-downloads nothing.

2.10 **Build a card family.**
- `ProductCard` (grid and rail variants), `CategoryTile`, `PromoCard` and `OrderCard`, all on the same tokens, with wishlist heart and sale badge slots.
- *Skill:* `swiftui-app-design:screen` · *Done when:* the shop, search, wishlist and orders screens use one card vocabulary.

2.11 **Price component.**
- `PriceView(price:salePrice:)` shows the struck-through original, the sale price and the percent off.
- Format with `.currency(code:)` and the user's locale.
- *Done when:* finding F is impossible to repeat, because one component renders every price.

2.12 **Feedback components.**
- Keep `ToastManager`, but put it behind an environment value. Views call `@Environment(\.toast)` instead of `.shared`.
- Add a toast queue, so a burst of toasts doesn't overwrite one another, and a VoiceOver announcement (`AccessibilityNotification.Announcement`).
- *Files:* `DesignSystem/Feedback/` · *Done when:* screen readers hear every toast.

2.13 **State views.**
- `LoadingStateView` (skeleton shimmer, static when Reduce Motion is on), `EmptyStateView` (wraps `ContentUnavailableView` with brand art) and `ErrorStateView` (with a retry action).
- *Skill:* `empty-state-designer`, `error-state-designer`, `loading-state-designer` · *Done when:* every async screen in Phases 7–10 can use them.

2.14 **Retire or rework `BackgroundIslands`.**
- It currently runs on seven screens. Decide per the 1.5 direction: keep it as a subtle, static brand texture on auth screens only, or drop it.
- *Skill:* `impeccable quieter` · *Done when:* no drifting animation runs behind form fields.

2.15 **Build a component gallery.**
- A debug-only `DesignSystemGalleryView` with `#Preview` per component, every state, light and dark, and AX sizes.
- *Files:* `DesignSystem/Gallery/` · *Done when:* reviewers can open one screen to see the whole kit.

2.16 **Phase gate.**
- DESIGN.md is committed and the gallery builds.
- `impeccable audit` on the gallery shows no contrast or target failures.
- `swiftui-pro` review is clean.

---

## Phase 3 — Architecture & Swift 6 modernization

*Why:* this has to come before the screen work, so the new screens are built on the right foundations rather than refactored twice.

3.1 **Reorganise folders by feature.**
- `App/`, `Core/` (Networking, Persistence, Logging), `DesignSystem/`, and `Features/{Auth, Onboarding, Shop, Search, Product, Wishlist, Bag, Checkout, Orders, Account}` plus `Integrations/`.
- One type per file.
- *Skill:* `swiftui-pro` core instruction, `mobile-app-architecture` · *Done when:* no file holds more than one top-level type (for example `ProfileView.swift` today has nine).

3.2 **Turn on Swift 6 language mode.**
- `SWIFT_VERSION = 6.0`, `SWIFT_STRICT_CONCURRENCY = complete`, and keep `SWIFT_APPROACHABLE_CONCURRENCY = YES`.
- Consider default `MainActor` isolation for the app target.
- *Files:* `project.pbxproj` · *Skill:* `swift-concurrency` · *Done when:* it builds with zero concurrency diagnostics.

3.3 **Migrate `AuthManager`, `Router` and `ToastManager` from `ObservableObject` to `@Observable`.**
- Replace `@StateObject` / `@EnvironmentObject` with `@State` / `@Environment(Type.self)`.
- Drop the `Combine` imports.
- *Skill:* `swiftui-pro` (`data.md`) · *Done when:* no `ObservableObject` remains, and views update only for the properties they read.

3.4 **Put Supabase behind service protocols.**
- `AuthService`, `ProfileService`, `CatalogService`, `BagService`, `OrderService` and `StorageService`.
- Each gets a live implementation over `SupabaseClient` and an in-memory fake.
- The global `let supabase` becomes `SupabaseClientProvider`, injected at app start.
- *Files:* `Core/Services/` · *Done when:* no view or feature store imports `Supabase`.

3.5 **Add a dependency container.**
- An `AppEnvironment` struct (live / preview / test) passed through `.environment`.
- Previews and tests use fakes, so previews never hit the network.
- *Files:* `App/AppEnvironment.swift`, `extensions/PreviewSupport.swift` · *Done when:* every `#Preview` renders offline.

3.6 **Split `AuthManager` (490 lines).**
- `SessionStore`: auth state, listener and session check.
- `ProfileStore`: the profile, the cache and the avatar.
- `AuthFlowModel`s per screen: sign-in, sign-up, verify and recovery.
- *Skill:* `refactoring-plan`, `state-management` · *Done when:* each type is under about 200 lines and has a single job.

3.7 **Consolidate the profile fetches (fixes A).**
- One `fetchProfile(id:) async throws -> Profile` that returns a value and never assigns as a side effect.
- Callers merge explicitly.
- Delete `fetchProfileByID`, `fetchProfileImage` and `isEmailConfirmed`.
- *Files:* `AuthManager.swift:353-439` · *Done when:* updating the name no longer clears the photo (with a regression test).

3.8 **Use typed rows (fixes B).**
- `ProfileRow: Codable` with `Bool` fields and `CodingKeys`. Upserts and updates encode the struct, not `[String: String?]`.
- *Files:* `AuthManager.swift:156-166, 413-425` · *Done when:* the request JSON shows real booleans (logged in a test against the fake).

3.9 **Replace the global singletons with environment values.**
- `ToastManager.shared` becomes `@Environment(\.toast)`. `UIApplication.shared.closeKeyboard()` becomes `@FocusState`.
- *Files:* every view calling `.shared` · *Done when:* a grep for `\.shared\.` in `Features/` returns nothing.

3.10 **Fix navigation state as data.**
- Replace `NavigationPath` with typed arrays per stack (`[AuthRoute]`, `[ShopRoute]`, …), so paths are `Codable` for state restoration.
- Delete `lastScreenPopped` and `backHomeThen`'s 200 ms sleep: routes are set atomically instead.
- *Files:* `Router.swift` · *Skill:* `swiftui-pro` (`navigation.md`) · *Done when:* no `Task.sleep` is used for navigation.

3.11 **Remove side effects from views.**
- Business logic leaves `submit()` / `attemptSignIn()` / Welcome "Get Started" (`WelcomeView.swift:28-45`) and moves into models.
- Views send intents. Models expose `state: ViewState<T>` (`idle` / `loading` / `loaded` / `failed`).
- *Done when:* views contain no `do/catch`.

3.12 **Fix the deprecated API (fixes K).**
- `foregroundColor` → `foregroundStyle`.
- `autocapitalization` → `textInputAutocapitalization`.
- `disableAutocorrection` → `autocorrectionDisabled`.
- `CircularProgressViewStyle()` → `.progressViewStyle(.circular)`.
- `PreviewProvider` → `#Preview`.
- *Skill:* `swiftui-pro` (`api.md`) · *Done when:* there are zero deprecation warnings.

3.13 **Use structured logging and errors.**
- `Logger` categories per feature, plus one `AppError` enum with user-facing messages (`LocalizedError`) and a `recoverySuggestion`.
- Raw `error.localizedDescription` never reaches the UI (today `ForgotPasswordView.swift:134, 155` and `ResetPasswordView.swift:135` show it).
- *Skill:* `impeccable clarify` · *Done when:* every error message is written by a human.

3.14 **Move persistence off UserDefaults for app data.**
- Use SwiftData, or file-based Codable storage in Application Support, for the bag, wishlist, recent items and the cached profile.
- Keep UserDefaults for preferences only.
- Remove the pending-image-in-UserDefaults approach, which Phase 4 replaces with Storage.
- *Files:* `ShopStore.swift`, `AuthManager.swift:218-230` · *Skill:* `offline-first-design` · *Done when:* no multi-KB blobs sit in UserDefaults.

3.15 **Inject the catalog into the stores.**
- `ShopStore` reads `fakeItemsByID` globally in eight places. Inject a `CatalogService` / `CatalogSnapshot` instead.
- *Files:* `ShopStore.swift` · *Done when:* the store tests use their own catalog fixture.

3.16 **Put the build configuration in place.**
- Debug and Release `.xcconfig` files for `SUPABASE_URL` / `SUPABASE_PUBLISHABLE_KEY` (already read from Info.plist), plus a `Demo` configuration that uses fakes for offline demos.
- *Files:* `Config/*.xcconfig` · *Done when:* switching configurations needs no code edit.

3.17 **Phase gate.**
- It builds under Swift 6 with zero warnings.
- All 41 existing tests have been migrated and pass.
- A `swiftui-pro` full review shows no high findings.

---

## Phase 4 — Backend, data & security (Supabase)

*Why:* the catalog, bag, orders and avatars have to exist server-side before the screens that show them are redesigned.

4.1 **Bring the schema into the repo.** 🔑
- `supabase init` creates `supabase/`.
- Pull the current schema as migration `0000_baseline.sql` (profiles and `delete_user`).
- *Skill:* Supabase CLI / MCP `list_migrations` · *Done when:* a fresh local stack reproduces production.

4.2 **Fix the profile columns.**
- Make `name` and `email` `not null` (with sensible defaults).
- Add `avatar_path text`, `created_at` and `updated_at`, with an `updated_at` trigger.
- Mark `image` as deprecated, then drop it after the avatar migration (4.6).
- *Done when:* the migration is applied to a branch database and the app still decodes.

4.3 **Derive "verified" on the server (fixes C).**
- Drop the client-writable `verified`, or turn it into a view or column populated by a trigger from `auth.users.email_confirmed_at`.
- The app reads `session.user.emailConfirmedAt`.
- *Files:* `AuthManager.swift:153, 192-197`, `SettingsView.swift:51-55` · *Done when:* no client code writes `verified`.

4.4 **Create profiles on the server.**
- An `on auth.users insert` trigger creates the profile from `raw_user_meta_data.name`.
- Remove the client upsert path (`AuthManager.swift:150-168`).
- *Done when:* a sign-up via the API alone produces a profile row.

4.5 **Tighten RLS on profiles.**
- `select`, `update`, own row only (`auth.uid() = id`), with no `insert` from clients once 4.4 lands.
- *Skill:* `authorization-design`, MCP `get_advisors` · *Done when:* the advisors are clean and an anon `select` returns 0 rows.

4.6 **Move avatars to Storage (fixes D).**
- An `avatars` bucket at `avatars/{uid}/avatar.jpg`, resized to 512 px at JPEG 0.8 on the device.
- RLS: owner write, authenticated read, or public read with unguessable paths.
- Migrate any existing base64 rows with a one-off script.
- *Files:* `ImageCoding.swift` (delete), `StorageService` · *Done when:* the profile row stores only a path and the photo loads through the cached loader (2.9).

4.7 **Add catalog tables.**
- `categories(id, slug, name, sort, image_path)`.
- `products(id, slug, name, description, category_id, price_cents, currency, sale_price_cents, is_flash_sale, rating, rating_count, created_at)`.
- `product_images(product_id, path, sort, alt_text)`.
- `product_variants(id, product_id, size, color, stock)`.
- Public read RLS, no client writes.
- *Done when:* the migration and indexes are in place (`category_id`, `created_at`, a trigram index on `name` for search).

4.8 **Seed the catalog.**
- Convert `FakeData.swift`'s items into `supabase/seed.sql`, with real descriptions (`impeccable clarify`), sizes and colors, and the images from 1.13 uploaded to a `product-images` bucket.
- *Skill:* `seed-data-generator` · *Done when:* the seed loads on a fresh stack and the app's demo fixture is generated from the same JSON.

4.9 **Merchandising.**
- A `collections(id, slug, title, subtitle, hero_image_path, sort)` table and `collection_products`.
- These drive the banner carousel, "New In", "Trending" and "Picked for you" instead of slices of an array (`Catalog.swift:31-35`).
- A `promotions` table backs the flash sale, with `starts_at`/`ends_at`, so the countdown uses a real end date.
- *Done when:* the shop sections come from data.

4.10 **Bag and wishlist tables (fixes G).**
- `bag_items(user_id, variant_id, quantity, updated_at)` and `wishlist_items(user_id, product_id, created_at)`. Own-row RLS.
- *Done when:* a bag built on one simulator appears on a second after sign-in.

4.11 **Orders.**
- `orders(id, user_id, number, status enum[placed, packed, shipped, out_for_delivery, delivered, cancelled], subtotal_cents, shipping_cents, discount_cents, total_cents, address jsonb, placed_at)` and `order_items(order_id, product_id, variant_id, name_snapshot, price_cents, quantity)`.
- *Done when:* the migration and own-row RLS are in place.

4.12 **Server-side order placement.**
- A `place_order(address jsonb, promo_code text)` RPC (`SECURITY INVOKER` where possible) or an Edge Function.
- It re-prices the bag from `products` (the client never sends prices), applies the promo, writes the order and its items, and clears the bag, all in one transaction.
- *Skill:* `api-security-plan` · *Done when:* tampering with the client price has no effect (with a test).

4.13 **Mock order progression.**
- `pg_cron` or a scheduled Edge Function moves demo orders through the statuses every few minutes, so tracking and Live Activities (Phase 11) have something to show.
- *Done when:* a placed order reaches "delivered" without manual steps.

4.14 **Harden `delete_user` (fixes M).**
- Keep `SECURITY DEFINER`, but schema-qualify everything (it is already `search_path = ''`).
- Also delete Storage objects, the bag, the wishlist and anonymised orders.
- Document why the advisor warning is accepted, in the SQL file and in README.
- *Files:* `docs/delete-account.sql` → `supabase/migrations/` · *Done when:* deleting an account leaves no rows or files.

4.15 **Turn on auth hardening.** 🔑
- Enable leaked-password protection (HaveIBeenPwned).
- Confirm "Confirm email" is on, the OTP length is 6 (matches `VerifyEmailView.codeLength`), and the rate limits suit a demo.
- Check the Redirect URLs list has `fakeshoppe://signup` and `fakeshoppe://recovery`.
- *Done when:* `get_advisors` security returns only the documented `delete_user` note.

4.16 **Generate types and decoding tests.**
- Keep Swift `Codable` models in step with the schema: one model per table, decoded in tests from JSON fixtures captured from a real response.
- *Skill:* `swift-testing-pro`, `contract-testing` · *Done when:* a column rename breaks a test, not production.
- *Status:* `Order`, `OrderItem`, `ShippingAddress` and `ProductPrice` decode fixtures captured from the local stack (`FakeShoppeTests/Fixtures`). Re-capture them after a schema change.

*Phase 4 follow-ups (bag sync, for Phase 7 when the bag is rebuilt):*
- An item added while the sign-in sync is still loading is overwritten by the server's bag. Queue changes made during `connect` and replay them.
- After an offline launch the bag doesn't retry until the next sign-in. Retry when the app comes back to the foreground or the network returns.

4.17 **Phase gate.**
- All migrations are tested on the free local stack (`supabase db reset` and `scripts/test-database.sh`), then applied to production with the owner's go-ahead. 🔑 (Paid Supabase branches are out: free plans only, decided 2026-12-21.)
- Advisors are clean (security and performance).
- The app runs end to end against the branch.
- *Status (2026-12-21):* passed, except leaked-password protection (needs the paid Pro plan; accepted). All migrations applied to production after local testing; security advisor shows only the documented notes. On the iPhone 17e against the local stack: sign-in, catalog, real flash-sale countdown, bag and wishlist rows on the server all work. The run caught a bag saved by an older build being merged into a new account; fixed. Product photos (Unsplash, hotlinked) are still being collected.
- *Carried to Phase 7:* the product page still shows the placeholder description; `catalog.json` has the real one.

---

## Phase 5 — Authentication & onboarding flow redesign

*Why:* the current flow is eight screens with a two-step login, the islands background and a paging hack in Forgot Password. A modern flow is shorter, works with AutoFill and uses system patterns.

5.1 **Storyboard the new flow** before building:
- Welcome → (Continue with Apple | Sign up | Log in).
- Sign up: one screen with name, email and password.
- Verify: code entry.
- Onboarding: three short steps, each with a personalisation choice.
- Shop.
- *Skill:* `swiftui-app-design:flow`, `onboarding-ux-flow`, `brainstorming` visual companion · *Done when:* you approve the mockups.
- ✅ *Approved 2026-12-21* (`docs/redesign/auth-flow.html`). Decisions: **no Sign in with Apple** (needs the paid Apple Developer Program; free plans only, so 5.4 is dropped); after a password reset the user **stays signed in and lands in the Shop** (5.11); the **byline moves to About** (5.12).

5.2 **Merge Login + Password into one screen.**
- Email and password fields together, so the Passwords app and AutoFill offer the saved login (with `.username` and `.password` content types).
- Removes `PasswordView`, the profile pre-fill dance and the sign-out on Next (`LoginView.swift:112-124`).
- *Done when:* a saved credential signs in with two taps.
- ✅ *Done* (`d811877`).

5.3 **"Welcome back" personalisation without the two-step screen.**
- If the device has a stored profile, show the avatar and "Welcome back, Ada" above the prefilled email, with a "Not you?" link that clears it.
- *Done when:* a returning user sees their name, and a new user sees neutral copy.
- ✅ *Done* (`d811877`).

5.4 **Sign in with Apple.** 🔑 ❌ *Dropped 2026-12-21: needs the paid Apple Developer Program.*
- Native `SignInWithAppleButton`, `supabase.auth.signInWithIdToken(provider: .apple)` and the nonce flow.
- Setup: capability in the developer portal, Services ID, key, and the Supabase Apple provider.
- *Skill:* `oauth-implementation`, `authentication-system` · *Done when:* a new Apple ID creates a profile via the 4.4 trigger.

5.5 **Rebuild the sign-up screen.**
- `FormField`s with visible labels, inline validation on blur (not every keystroke), and a password-rules checklist that ticks off live instead of one long error sentence.
- `.newPassword` with `passwordRules` so iOS suggests a strong password.
- *Skill:* `form-design-guide`, `impeccable harden` · *Done when:* all errors sit next to their fields and input is kept after a server error.
- ✅ *Done* (`5f1d571`).

5.6 **Make the avatar optional and move it later.**
- Keep the photo picker on sign-up, but make it clearly optional. Upload it after verification via Storage (4.6), not as base64.
- Choosing a photo also works in Account (10.6).
- *Done when:* sign-up works without a photo and with a 12 MB HEIC.
- ✅ *Done* (`5f1d571`), with one change: the approved storyboard moved the photo picker off sign-up and into **Settings** (it uploads on change and has "Remove Photo"). Still to check at the 5.17 gate: a 12 MB HEIC against the local stack.

5.7 **Redesign Verify Email.**
- A segmented 6-box code field: one hidden `TextField` with `.oneTimeCode` and six visual boxes, which keeps the auto-submit.
- An "Open Mail" button (`mailto:` / `message://`).
- A resend countdown as text ("Resend in 1:32") instead of a spinning `ProgressView`.
- "Wrong email?" edits the address.
- *Files:* `VerifyEmailView.swift` · *Done when:* the code autofills from Mail, and VoiceOver reads "Digit 3 of 6".
- ✅ *Done* (`ee8d52d`).

5.8 **Remove the `backHomeThen` 200 ms hop** for sign-up → verify, using the typed auth stack (3.10).
- *Done when:* the transition is a single push with no flash of the Start screen.
- ✅ *Done early in 3.10* (`d056764`): `backHomeThen` is gone and both callers use `showOnTopOfRoot`. Phase 5 only needs to confirm there's no flash on the redesigned screens.

5.9 **Redesign Forgot Password.**
- One screen: email (prefilled), a "Send reset link" button, then an inline success state ("Check your inbox") with a resend countdown and Open Mail.
- Delete the horizontal-paging `ScrollView`, `RadioCapsule` and the SMS "coming soon" (`ForgotPasswordView.swift:86-121`).
- *Done when:* the screen is under 120 lines and has no `GeometryReader`.
- ✅ *Done* (`6a3ffeb`).

5.10 **Write human error copy for recovery.**
- Map rate-limit and unknown-email cases to `AuthFailure`.
- Never reveal whether an email exists: the message is always "If an account exists, we've sent a link".
- *Skill:* `impeccable clarify`, `ux-writing-guide` · *Done when:* there is no raw `error.localizedDescription` (`ForgotPasswordView.swift:134,155`).
- ✅ *Done* (`6a3ffeb`).

5.11 **Redesign Reset Password.**
- Two `FormField`s with a live match indicator and the strength checklist.
- Show the account email from the session (keeps `ResetPasswordView.swift:65`).
- After success, **stay signed in** and go to Shop, instead of signing out to Start (today's `:130-132`). 🔑 Confirm.
- *Done when:* recovery ends in the shop in one step.
- ✅ *Done* (`6a3ffeb`).

5.12 **Redesign Start.**
- A full-bleed editorial hero (product imagery from 1.13), the brand mark, and one primary "Get started" plus a secondary "I have an account" and Sign in with Apple.
- Drop the "by Abdallah Kamash" line from the hero and move it to About. 🔑 Your call.
- *Skill:* `impeccable` new-work (Persuade mode), `landing-page-optimizer` · *Done when:* the screen passes the impeccable critique for hierarchy.
- ✅ *Done* (`718b676`).

5.13 **Rebuild Welcome as real onboarding.**
- Three steps: pick the categories you like (this seeds "Picked for you"), turn on order notifications (asked here, *after* the value is explained), done.
- Use the system `TabView(.page)` index, or an accessible custom one, instead of the 20-pt circles that aren't accessible (`WelcomeView.swift:84-92`).
- Make it skippable.
- *Skill:* `impeccable onboard`, `onboarding-ux-flow`, `notification-ux-design` · *Done when:* `firstTime` flips once and the preferences are saved to the profile.
- ✅ *Done* (`cfd5cd0`). "Turn on notifications" only asks iOS for permission and saves `notifications_opt_in`; real order notifications come in Phase 11 as **local** notifications (remote push needs paid APNs).

5.14 **Save onboarding preferences.**
- `profiles.favorite_categories text[]` and `notifications_opt_in bool` (migration). They drive the 7.8 ranking.
- *Done when:* "Picked for you" changes with the choices.
- ✅ *Done* (`cfd5cd0`). The migration `20261221150000_onboarding_preferences` was applied to production on 2026-12-21 with the Supabase CLI after the owner's approval; the advisors show only the documented warnings.

5.15 **Polish the session at launch.**
- Show `LaunchView` only if the session check takes more than 300 ms. A brand mark with no spinner flash on fast paths.
- Restore the last tab.
- *Files:* `NavigationRootView.swift:66-68, 78-100` · *Done when:* a warm launch goes straight to Shop.
- ✅ *Done* (`0590d89`). Checked on the iPhone 17e: a warm launch opens the Shop, and the last tab (Wishlist) comes back after a force-quit. The tab is kept in `@AppStorage`, because iOS drops `@SceneStorage` on force-quit.

5.16 **Auth tests.**
- Unit tests for each flow model against the fake `AuthService`: success, wrong credentials, unconfirmed, rate limit, offline.
- A UI test covering Start → Sign up (fake) → Verify (fake code) → Onboarding → Shop.
- *Skill:* `swift-testing-pro`, `e2e-test-plan` · *Done when:* the tests are green in the `Demo` configuration.
- ✅ *Done* (`3afa013`, `0a7c291`). 141 unit tests pass; the UI tests `testSignUpToShop` and `testStartToSignIn` pass in both the `FakeShoppe` and `FakeShoppe Demo` schemes. They launch with `-DebugScreen start`, which uses the in-memory services. The Demo build needs no email confirmation, so the test skips Verify there.

5.17 **Phase gate.**
- `impeccable critique` on all the auth screens scores at least 4 on each heuristic.
- VoiceOver completes sign-up.
- `swiftui-pro` review is clean.
- ⏳ *Passed except VoiceOver on a real iPhone (2026-12-21).* `swiftui-pro` review: nine findings, all fixed (Start scrolls at large text, `ChipFlow` wraps a wide chip, the code field is a full-size VoiceOver target and gets focus back after a wrong code, a server fault at launch no longer signs the user out, the saved tab is reset when signed out). The show-password button used to drop focus; it now keeps it (checked on the iPhone 17e). Critique (design review only, native): the Verify hint now tells the truth about AutoFill and mentions spam; its two other findings (the Start tiles and the button under the keyboard) are fixed, see below. A 12.2 MB HEIC picked in Settings on the local stack is cropped, uploaded as a 62 KB JPEG and saved on the profile. Left for the owner: VoiceOver sign-up on a real iPhone (the simulator has none; its accessibility tree shows a header, labelled fields and buttons on every auth screen, and the UI test completes sign-up through those labels alone). Checked on the iPhone 17e against the local stack with a throwaway account (deleted afterwards): sign-up goes straight to Verify Email, the code from Mailpit submits by itself and opens onboarding; the reset link from Mailpit opens Reset Password with "For <email>", saves, and lands in the Shop still signed in; an account deleted on the server is signed out to Start on the next launch. Start now shows product photos, which closes the critique's tile finding; the last critique item, the main button sitting under the keyboard, is fixed: the form scrolls to bring it above the keyboard when it opens.

---

## Phase 6 — App shell, navigation & deep links

*Why:* fixes L. Each tab gets its own history, pushed screens keep the tab bar, and every product can be linked to.

6.1 **Give each tab its own stack.**
- `TabView` sits at the root. Each `Tab` holds its own `NavigationStack(path: $router.shopPath)` and so on.
- The auth flow is a separate root.
- *Files:* `NavigationRootView.swift`, `HomepageView.swift`, `Router.swift` · *Skill:* `swiftui-pro` (`navigation.md`) · *Done when:* opening a product from Search keeps the tab bar, and switching tabs keeps each tab's history.
- ✅ Done. Each tab has its own stack; the sign-in screens have their own. Checked on the simulator from Search and Wishlist, and by `testProductOpensInsideItsTab`.

6.2 **Make the router typed per area.**
- `AppRouter { root: AppRoot (.auth / .main), selectedTab, shopPath: [ShopRoute], searchPath, … }`, replacing the single `NavigationPath` and the `Route` enum that mixes auth and shop.
- *Done when:* the auth routes can't be pushed onto shop stacks.
- ✅ Done. `AppRoot`, `AuthRoute` and `TabRoute` replace `Route`; `push(.signIn)` only reaches the sign-in stack. A reset link opened while signed in moves to the sign-in area (checked through Mailpit).

6.3 **Tap the active tab to go home.**
- Tapping the selected tab pops to root, then scrolls to top (system behavior).
- *Done when:* it matches Photos and the App Store.
- ✅ *Done (2026-12-21).* Tapping the open tab pops to its first screen; tapping again there scrolls it to the top (`Router.scrollToTopRequests`, `scrollsToTop(on:)` on each tab's scroll view; Lists scroll to their first section, marked `ScrollTop.id`). Checked on the iPhone 17e in Shop and Search. Lists stop at their first row, so a small section header such as "15 results" stays just out of view. The large title doesn't grow back until the next pull-down.

6.4 **Restore state.**
- Persist the selected tab and the stack paths (Codable) in `@SceneStorage`.
- *Done when:* after the app is killed, it reopens on the same product.
- ✅ Done, with `@AppStorage` rather than `@SceneStorage`, so it survives a force-quit. Cleared on sign-out; products no longer in the catalog are dropped. The Search tab's query is restored too.

6.5 **Universal Links.** 🔑
- `https://<domain>/p/<slug>` opens a product, `/c/<slug>` a collection, `/orders/<id>` an order.
- Needs an `apple-app-site-association` file on a domain you control. The root `index.html` repo could host it on GitHub Pages.
- *Skill:* `swiftui-pro` · *Done when:* a Notes link opens the app on the product.

6.6 **Unify deep links.**
- Extend `DeepLink` to cover product, collection, order, bag and search?q=, plus the existing `signup` / `recovery`, for both the custom scheme and universal links.
- Route through `router.whenReady` (keep the cold-launch safety).
- *Files:* `DeepLink.swift`, `FakeShoppeApp.swift` · *Done when:* table-driven tests parse every link shape.

6.7 **`ShareLink` on products and collections**, with a rendered preview image (`Transferable`).
- *Done when:* sharing to Messages shows a rich link.

6.8 **Sheets and alerts.**
- Settings opens as a pushed screen in the Account tab, not a sheet (it's a destination, not a task).
- Use sheets only for focused tasks (variant picker, address editor, promo code), with detents.
- *Skill:* `modal-dialog-design`, `swiftui-pro` · *Done when:* each modal has one job and a clear dismiss.
- ✅ *Done (2026-12-21).* Settings is a pushed `TabRoute.settings` in the Profile tab (restored after relaunch, edge-swipe back checked on the iPhone 17e). Profile's buttons are system toolbar items; My Activity moved into the menu. Settings' confirmation dialogs sit on their own buttons; no sheets remain. Photo Credits is `TabRoute.photoCredits`, restored too.

6.9 **Tab bar polish.**
- Use the iOS 26 Liquid Glass tab bar, `tabBarMinimizeBehavior(.onScrollDown)` and a Bag badge with an accessible value ("3 items").
- Consider a `tabViewBottomAccessory` showing the active order's status.
- *Skill:* `swiftui-expert-skill` (Liquid Glass) · *Done when:* the bar minimises on scroll in the Shop tab.
- ✅ *Done (2026-12-21).* `.tabBarMinimizeBehavior(.onScrollDown)` (checked in the Shop on the iPhone 17e); the Cart tab reads "N items" to VoiceOver (not checked with VoiceOver). No `tabViewBottomAccessory`: there is no order screen yet.

6.10 **Large titles and toolbars.**
- Replace the hand-made `SideTitle` headers (`ProfileView.swift:176-187`) with `.navigationTitle` and large titles, and put toolbar items in the system placements.
- *Done when:* `SideTitle` is deleted, and titles collapse on scroll.

6.11 **Use native search.**
- `.searchable` with `searchSuggestions` and `searchScopes` (categories) in the Search tab, replacing the custom fields (`SearchView.swift:54-81`, `ShopView.swift:221-256`).
- The Shop tab's field becomes a button that jumps to Search.
- *Done when:* the system search field, the keyboard and the cancel button all behave natively.

6.12 **Handle orientation and iPad.**
- `TARGETED_DEVICE_FAMILY = 1,2` is already set. On iPad, use `NavigationSplitView` (categories | grid | product) or the tab sidebar (`.sidebarAdaptable`).
- *Skill:* `swiftui-expert-skill` (resizability), `impeccable adapt` · *Done when:* iPad split view at ⅓, ½ and full width has no clipped content.
- ⏳ *Built, iPad not checked (2026-12-21).* `.sidebarAdaptable`, `AdaptiveGrid` (columns by width, never device), product page side by side from 640 pt. iPhone now rotates to landscape; checked on the iPhone 17e product page. iPad split-view widths still need a look on an iPad simulator.
*2026-12-22:* looked at on an iPad Pro 11-inch in portrait: seven screens, nothing clipped. The bag now shows its summary beside it, sign-in keeps a readable width, cards react to the pointer. Landscape and split view still need a look.

6.13 **iPhone Duo / large displays.**
- A two-column reflow on the inner display (grid + detail) and a single column on the outer.
- *Skill:* `swiftui-expert-skill` · *Done when:* checked in all three postures on the simulator.

6.14 **Network status banner.**
- An `NWPathMonitor`-backed `ConnectivityStore` drives a non-blocking "You're offline: showing saved items" banner.
- *Skill:* `offline-first-design` · *Done when:* airplane mode shows the banner and the cached catalog.

6.15 **Navigation tests.**
- Router unit tests (push, pop to root, tab switch keeps history, deep link while not ready) and a UI test for opening a product from each tab.
- *Done when:* green.
- ✅ Done: router tests rewritten (146 unit tests green) plus `testProductOpensInsideItsTab` (Wishlist and Search).

6.16 **Phase gate.**
- `swiftui-app-design:review` on the shell shows no non-native navigation findings.
- Edge-swipe back works everywhere it should.

---

## Phase 7 — Shop (home & discovery) redesign

*Why:* fixes E, F and H on the most-seen screen. Today it is grey banner blocks, symbol "photos" and array slices.

7.1 **Mock up the new Shop home** in the chosen direction:
- a hero carousel of collections
- a category rail
- "New In"
- a flash sale with a real countdown
- "Trending"
- "Picked for you"
- recently viewed
- *Skill:* `impeccable` new-work comp, `swiftui-app-design:screen` · *Done when:* the comp is approved. 🔑
- ⏳ **Built** straight from the approved "Carrier bag" direction (`direction.md`) instead of a separate comp; the owner reviews the real screen.

7.2 **Add a `ShopHomeModel`.**
- Loads collections, categories and sections concurrently (`async let`), caches the last good response on disk, and exposes `ViewState` per section, so one failing section doesn't blank the page.
- *Skill:* `swift-concurrency` · *Done when:* it loads offline from the cache, with skeletons on first load.
- ✅ **Done.** `ShopHomeModel` loads collections and announcements side by side, each with its own state, and saves the last good answer. With no network and no file, the bundled catalog stands in.

7.3 **Rebuild the hero carousel.**
- `ScrollView(.horizontal)` with `.scrollTargetBehavior(.viewAligned)`, `containerRelativeFrame` and `.scrollPosition(id:)`, plus system-style page dots.
- Auto-advance is driven by `.task(id:)`, pauses while touched, and is off with Reduce Motion (keep that rule from today).
- Replaces the `ZStack` + `DragGesture` + manual transitions (`ShopView.swift:131-213`).
- *Done when:* it swipes with native physics and VoiceOver reads "Collection 2 of 5: Winter Layers".
- ✅ **Done.** `HeroCarousel`. Auto-advance also stops for VoiceOver.

7.4 **Category rail.**
- Circular or rounded image tiles with names, which open a **Category** screen (a grid with filters, 8.4), not a text search (`ShopView.swift:94`).
- *Done when:* tapping "Shoes" shows the shoes grid with the title "Shoes".
- ✅ **Done.** `CategoryRail` opens a grid per category.

7.5 **Product rails.**
- `ProductCard` rail variant with a real image, name, `PriceView`, a wishlist heart overlay and a quick "+" add (one tap when a product has one variant, the variant sheet otherwise).
- *Done when:* rails use `LazyHStack` with stable ids and no layout jump while loading.
- ✅ **Done.** `QuickAddButton` on every card; `VariantSheet` asks for size and colour when there is a choice.

7.6 **"See all" works.**
- Each section header pushes a `ProductGridView(source:)`: a collection, category or promotion with sort and filter.
- Removes the three "coming soon" `SideButton`s (`ShopView.swift:23, 32, 40`).
- *Done when:* no "coming soon" toast remains on Shop.
- ✅ **Done.** `ProductGridView(source:)`; `SideButton` is gone.

7.7 **Real flash sale (fixes F).**
- A promotion from 4.9 with a real `ends_at`. `CTimer` reads it (`ProfileView.swift:215-261`, keep `TimelineView`).
- Sale prices flow through `PriceView` on the card, the product page, the bag and the order.
- The section hides itself when the sale ends.
- *Done when:* the bag total reflects the sale price (with a test).
- ✅ **Done.** One `FlashSale` value sets the price on cards, product page, bag and checkout; it switches off at its end time, even offline.

7.8 **"Picked for you".**
- Rank by the onboarding favourites, recently viewed categories and wishlist categories. This is a simple scoring function in `Catalog`, unit tested.
- *Done when:* changing favourites changes the rail.
- ✅ **Done.** `Catalog.pickedForYou`: favourite 3, saved 2, viewed 1.

7.9 **Recently viewed on Shop**, moved here from Profile, with a "Clear" action.
- *Done when:* shown only when non-empty.
- ✅ **Done.**

7.10 **Announcement / promo card.**
- Replace the lorem-ipsum `AnnouncementBanner` (`ProfileView.swift:151-174`) with a data-driven `PromoCard`, for example "Free shipping over $50" or a promo code.
- *Done when:* the copy comes from `collections` or `promotions`.
- ✅ **Done.** New `announcements` table (migration 20261222090000, in production since 2026-12-22; the table is empty there, so the Shop shows no promo card until the messages are added).

7.11 **Pull to refresh and pagination.**
- `.refreshable` on Shop, and paged loading (`range` queries) on "See all" grids.
- *Done when:* the grid of all products loads 24 at a time with a footer loader.
- ✅ **Done.** 24 at a time.

7.12 **Scroll performance.**
- No `GeometryReader` per card (today's `ProductImage` uses one). Images are downsampled to the display size. The `LazyVStack` for sections is restored once each section has a fixed height (the old empty-row bug, `ShopView.swift:14-15`).
- *Skill:* `swiftui-pro` (`performance.md`), `impeccable optimize` · *Done when:* Instruments shows no hitches above 16 ms on an SE.
- ⏳ **Mostly done.** No `GeometryReader` per card and card photos decode at 640 px. The Instruments run on a real device is still to do.

7.13 **Empty, loading and error states for every section** (2.13), including a whole-page offline state with a retry.
- *Done when:* each state appears in a preview.
- ✅ **Done.** The Shop never goes blank: saved, then bundled content, with the offline banner on top.

7.14 **Motion.**
- Matched geometry from card to product hero (`.matchedTransitionSource` and the `.navigationTransition(.zoom)` from iOS 18+), off with Reduce Motion.
- *Skill:* `impeccable animate` · *Done when:* the zoom transition feels continuous at 120 Hz.
- ✅ **Done.** Photo to page zoom, off with Reduce Motion.

7.15 **Shop tests.**
- Model tests for section loading, partial failure, cache fallback and flash-sale expiry (with an injected clock).
- A UI test that opens Shop, opens a product, goes back and keeps the scroll position.
- *Done when:* green.
- ✅ **Done.** `ShopHomeTests`, `ProductQueryTests`, and a UI test.

7.16 **Phase gate.**
- An impeccable critique and a native audit of Shop, in light and dark, at AX5, on an SE.
- The before/after screenshots go in `docs/redesign/after/`.

---

## Phase 8 — Search, browse & product detail

8.1 **Search home.**
- Recent searches (stored locally, clearable), popular searches, and categories as a visual grid.
- Replaces the plain category list (`SearchView.swift:84-112`).
- *Skill:* `search-ux-design` · *Done when:* the empty search is useful, not blank.
- ✅ **Done.**

8.2 **Server-side search.**
- `CatalogService.search(query:filters:sort:page:)` uses Postgres full-text or trigram search over name, description and category (4.7 index).
- Debounced 300 ms with `.task(id: query)`, which cancels stale requests.
- *Done when:* typing fast never shows out-of-order results.
- ✅ **Done.** `search_products` (trigram, so "snekers" finds sneakers); in production since 2026-12-22. Without it, or offline, the same query runs on the bundled catalog.

8.3 **Suggestions and scopes.**
- `searchSuggestions` shows matching product names and categories. `searchScopes` covers All, Clothing, Shoes and Accessories.
- *Done when:* suggestions are tappable and update as you type.
- ✅ **Done.**

8.4 **Results grid with filters and sort.**
- Two-column `LazyVGrid` cards.
- A filter sheet: price range, size, color, on sale and in stock.
- Sort: relevance, newest, price ↑↓ and rating.
- Active filters show as removable chips.
- *Skill:* `ui-ux-pro-max --domain ux` ("filter chips"), `swiftui-app-design:screen` · *Done when:* filters combine, and the result count updates live.
- ✅ **Done.** Size, colour and stock must hold for the same variant.

8.5 **No results.**
- `ContentUnavailableView.search` plus "Did you mean" (the closest category) and a "Clear filters" action when filters are on.
- *Done when:* both cases are handled.
- ✅ **Done.**

8.6 **Redesign the product page.**
- A full-width image gallery (paged, with pinch-to-zoom in a full-screen viewer).
- Name, `PriceView`, rating, variant pickers (size and color), description, details and care (a disclosure group), delivery estimate, then "You may also like".
- A sticky bottom bar with price + "Add to Bag", always visible.
- *Files:* `ProductDetailView.swift` · *Skill:* `swiftui-app-design:screen`, `ecommerce-ux-audit` · *Done when:* you approve the comp and the page is built. 🔑
- ⏳ **Built**, waiting for the owner's look. Each product has one photo, so the gallery has one page.

8.7 **Variant selection.**
- Size and color chips, with out-of-stock variants shown struck through and disabled.
- "Add to Bag" asks for a size if none is chosen (it scrolls to the picker and shakes it, or crossfades with Reduce Motion).
- *Done when:* items can't be added without a valid variant.
- ✅ **Done.**

8.8 **Add-to-bag feedback.**
- A haptic (keep `.sensoryFeedback`), the bag badge bounces, and a mini confirmation with "View Bag" replaces the generic toast (`ProductDetailView.swift:66`).
- *Skill:* `micro-interaction-design` · *Done when:* the feedback is clear without reading the text.
- ⏳ **Mostly done.** Haptic, live badge, and a toast with "View Bag". The system tab bar offers no way to bounce a badge.

8.9 **Wishlist heart on the product page.**
- The heart gets `.symbolEffect(.bounce)`, syncs to the server (4.10) and is optimistic, with rollback on failure.
- *Done when:* toggling offline queues the change and syncs later.
- ✅ **Done.** Bag and wishlist changes go through a saved outbox: sent when the network is back, rolled back if the server refuses.

8.10 **Reviews (read-only demo).**
- A `product_reviews` table seeded with 3–5 reviews per product. Show the average stars, a distribution bar and the latest reviews.
- *Done when:* reviews load for each product. A "Write a review" flow belongs to 10.5 ("To Review").
- ✅ **Done.** `product_reviews` (migration 20261222100000, in production since 2026-12-22, without the demo reviews yet). Ratings now always equal the reviews.

8.11 **Related products.**
- Same category, similar price, excluding the current product. Shown as a rail.
- *Done when:* the rail is never empty for seeded products.
- ✅ **Done.**

8.12 **Barcode search (replaces "Scan barcode" coming soon).**
- `DataScannerViewController` (VisionKit) reads a product's demo barcode or QR code and opens the product.
- Barcodes are printed on the image or provided in the README for demoing.
- *Skill:* `swiftui-pro` · *Done when:* scanning the README QR code opens a product on a device.
- ⏳ **Built.** Needs a real device to try; codes are in `docs/demo-codes/`.

8.13 **Photo search (replaces the camera "coming soon").**
- Vision feature-print similarity against the seeded product images, computed on the device. Or drop the button. 🔑 Your call; dropping it is the honest default.
- *Done when:* the control either works or is gone.
- ✅ **Dropped**, the plan's honest default.

8.14 **Product page accessibility.**
- Group the gallery as one element ("Image 2 of 4, Denim Shirt, front"), use `alt_text` from `product_images`, make variant chips toggle buttons, and keep "Add to Bag" reachable at the end of the rotor.
- *Skill:* `swiftui-pro` (`accessibility.md`) · *Done when:* the VoiceOver walkthrough passes.
- ⏳ **Built** (labels, traits, focus moves to the sizes). A VoiceOver walk on a device is still to do.

8.15 **Tests.**
- Search debounce and cancellation, filter combination, variant validation, wishlist rollback, and a UI test from search to add to bag.
- *Done when:* green.
- ✅ **Done.**

8.16 **Phase gate.**
- impeccable critique, plus `ecommerce-ux-audit` on Search and Product.

---

## Phase 9 — Bag, wishlist & checkout

9.1 **Rename Cart to Bag and redesign it.** 🔑 Confirm the naming (1.7).
- A row per variant with image, name, size and color, `PriceView` and a compact quantity stepper (an inline `−  2  +` with 44 pt targets).
- Swipe actions stay (they already work well, `CartView.swift:126-139`).
- *Done when:* the row passes AX5 without truncating the name or the price.
- ✅ **Done.** Named Bag. The minus turns into a bin at one, and removing offers Undo.

9.2 **Sync the bag with the server.**
- A `BagStore` with optimistic local updates, then upserts to `bag_items` (4.10).
- On sign-in, merge the guest bag (local) with the server bag (summing quantities and capping at `maxQuantity`).
- *Skill:* `swift-concurrency`, `offline-first-design` · *Done when:* the merge rules are unit tested and two devices converge.
- ✅ **Done** in Phase 8's saved outbox (`ShopStore`), covered by `BagSyncTests`.

9.3 **Order summary card.**
- Subtotal, sale savings, shipping (free over a threshold, with a "You're $12 away from free shipping" bar), promo discount and total.
- *Done when:* totals match `place_order`'s server calculation (with a contract test).
- ✅ **Done.** `OrderTotals`, with the same six cases in `OrderTotalsTests` and `checkout_test.sql`.

9.4 **Promo codes.**
- A "Have a code?" field in a sheet, validated by an RPC against `promotions`, with clear invalid and expired messages.
- *Done when:* the demo code `WELCOME10` works.
- ✅ **Done.** `check_promo_code` (migration 20261222110000, in production since 2026-12-22).

9.5 **Saved for later.**
- "Save for later" in the bag moves the item to the wishlist (keep the existing behavior). Also show a "Saved for later" section below the bag.
- *Done when:* the item moves both ways without duplicates.
- ✅ **Done.**

9.6 **Redesign the wishlist.**
- A two-column grid of cards with a "Move to Bag" button (picking a variant if needed), sort by recently added or price, and a share action for the list.
- Keep the empty state with the "Browse" action (`WishlistView.swift:22-31`).
- *Done when:* the wishlist syncs with the server and works offline.
- ✅ **Done.**

9.7 **Checkout flow.**
- A pushed flow from the bag with a progress indicator ("Step 2 of 3"): **Delivery → Payment → Review**.
- Replaces `ToastManager.shared.showComingSoon("Checkout")` (`CartView.swift:92`).
- *Skill:* `swiftui-app-design:flow`, `ui-ux-pro-max --domain ux` ("progress indicators", "submit feedback") · *Done when:* you approve the flow comp. 🔑
- ⏳ **Built**, waiting for the owner's look. A sheet over the Bag with its own steps, so closing it always leads back to the bag.

9.8 **Address entry.**
- Fields with `.textContentType` (`.fullStreetAddress`, `.postalCode`, …) so AutoFill fills them.
- A MapKit address search (`MKLocalSearchCompleter`) for suggestions.
- Saved addresses go in an `addresses` table (own-row RLS) with a default address.
- *Skill:* `form-design-guide` · *Done when:* AutoFill fills the form in one tap.
- ✅ **Done.** Content types for AutoFill, Apple Maps suggestions, `addresses` table (in production since 2026-12-22). Autofill itself wasn't tried: the simulator has no contact card.

9.9 **Delivery options.**
- Standard (free over the threshold), Express and Pickup (demo), each with a date estimate calculated from today.
- *Done when:* the chosen option changes the total.
- ✅ **Done.**

9.10 **Payment (demo).** 🔑
- **Option A:** Apple Pay via PassKit `PayWithApplePayButton` with a sandbox merchant ID. The token is ignored and the order is marked "paid (demo)". This needs a Merchant ID in the developer portal.
- **Option B:** a "Demo card" that's clearly labelled, with test card number entry and Luhn validation, never sent anywhere.
- Recommend A, with B as a fallback.
- *Skill:* `pci-dss-compliance` (to confirm nothing sensitive is stored) · *Done when:* no real payment can occur and the UI says "Demo" plainly.
- ⏳ **Option B built** (demo card, only published test numbers, never saved or sent). Apple Pay needs a Merchant ID from the owner.

9.11 **Review & place order.**
- An editable summary of items, address, delivery and payment. "Place Order" calls `place_order` (4.12) and shows a loading state on the button.
- Errors stay on the screen with the input kept (a stock change or price change shows a "Your bag was updated" diff).
- *Done when:* placing twice can't create two orders (idempotency key).
- ✅ **Done.** One key per bag, kept across retries and reopened checkouts; the server refuses a total the shopper didn't see.

9.12 **Order confirmation.**
- A celebratory but calm screen: the order number, delivery estimate, "Track order" and "Keep shopping".
- Offer to start the Live Activity (11.4) and to turn on notifications if they're not on yet.
- *Skill:* `impeccable delight` · *Done when:* the bag is empty and the order shows up in Orders.
- ✅ **Done**, except the Live Activity (11.4).

9.13 **Guest browsing** (optional). 🔑
- Browse, wishlist and bag without an account. Sign-in is required at checkout (a "Sign in to check out" sheet), then the guest data is merged (9.2).
- *Done when:* the decision is recorded. If you approve it, the auth gate moves from launch to checkout.
- ✅ **Done** (default taken: yes). "Browse as a guest" on Start; signing in at checkout brings the bag along and returns to it.

9.14 **Bag and checkout accessibility.**
- Totals are read as one sentence, the steppers announce their value, the checkout progress is announced, and errors move VoiceOver focus to the field.
- *Done when:* a VoiceOver purchase works end to end (metric 1.14).
- ⏳ **Built** (one-sentence totals, adjustable steppers, focus moves to errors). A VoiceOver purchase on a device is still to do.

9.15 **Tests.**
- `BagStore` merge and optimistic rollback, totals math with sale, promo and shipping, the checkout flow model's state machine, and a UI test of the full purchase in the `Demo` configuration.
- *Done when:* green.
- ✅ **Done.** `CheckoutTests`, `OrderTotalsTests`, UI tests `testPurchase` and `testGuestIsAskedToSignInAtCheckout`.

9.16 **Phase gate.**
- `ecommerce-ux-audit` on the bag and checkout, a `dark-pattern-audit` (no pre-ticked upsells, no fake urgency beyond the real flash sale), and an impeccable critique.

---

## Phase 10 — Account, orders & settings

10.1 **Redesign the Account tab.**
- A header with the avatar, name, email and "Edit profile".
- Order status shortcuts (To Pay / Shipped / Delivered / To Review) with real counts.
- Then lists: Orders, Addresses, Payment (demo), Notifications, Appearance, Help, About and Sign out.
- Replaces `TopBar`, `CircleButton`s and the capsule row (`ProfileView.swift:92-109, 263-275`).
- *Skill:* `settings-page-design`, `swiftui-app-design:screen` · *Done when:* no "coming soon" remains on Account.
- ✅ **Done.** The tab is now called Account. "To Pay" became "Preparing": orders are paid when placed.

10.2 **Fix the avatar loading flicker.**
- `PFP` starts with `isLoading = true` and fetches on every appear (`ProfileView.swift:113, 138-146`).
- Replace it with a `ProfileStore.avatar` loaded once through the cached loader, showing initials, not a stock artist photo (`artist21`), while loading or when there's no photo.
- *Done when:* no spinner shows on tab switches, and `artist21` is deleted.
- ✅ **Done.** `Avatar` shows the photo or initials; `PFP` and `artist21` are gone.

10.3 **Orders list.**
- Grouped by status, with `OrderCard` (thumbnails, number, date, total, status pill) and pull to refresh.
- Realtime updates via a Supabase Realtime channel on `orders` (own rows).
- *Done when:* a status change from the 4.13 job appears live.
- ⏳ **Built** in `OrderStore` and `OrdersView`: reloads on every Realtime change. Only checked against the fake service; a live status change on the real server is still to be seen.

10.4 **Order detail.**
- A status timeline (placed → delivered with timestamps), items, address, delivery and payment summary, "Buy again" (adds the items to the bag) and "Get help".
- *Done when:* a deep link to `/orders/<id>` opens it (6.6).
- ✅ **Done.** Migration 20261222110000 adds `order_events` for the dates (in production since 2026-12-22).

10.5 **"To Review" → write a review.**
- For delivered items: a star rating plus optional text, saved to `product_reviews` (own-row insert, one per order item).
- *Done when:* the review appears on the product page (8.10).
- ⏳ **Built.** The rules are tested in the database; the whole path from the app against the real server is still to be tried.

10.6 **Edit profile.**
- Name, photo (choose, crop or remove; keep TOCropViewController's circular crop) and email change (Supabase `update(user: email)` with re-verification).
- The password change asks for the current password via reauthentication.
- *Done when:* each change shows a confirmation and handles errors inline.
- ⏳ **Built.** Changing the email or password against the real server wasn't tried.

10.7 **Saved addresses screen.**
- Add, edit, delete and set default (the `addresses` table from 9.8), with swipe to delete and an undo toast.
- *Done when:* checkout uses the default.
- ✅ **Done.**

10.8 **Notifications settings.**
- Toggles for order updates, sale alerts and back-in-stock, saved to the profile. It shows the system permission state, with a "Turn on in Settings" deep link if denied.
- *Skill:* `notification-ux-design` · *Done when:* the toggles reflect the real system state.
- ⏳ **Built.** `notification_preferences` (migration 20261222120000, in production since 2026-12-22). Nothing is sent until push exists (11.3).

10.9 **Appearance.**
- System, Light or Dark (`preferredColorScheme`), stored in preferences.
- An optional alternate app icon (`setAlternateIconName`) if the direction supplies one.
- *Done when:* the choice survives relaunch.
- ✅ **Done.** No alternate icon: the direction doesn't have one.

10.10 **Help & About.**
- An FAQ (static), a "Contact us" `mailto:`, the privacy policy and terms (hosted pages, 6.5 domain), open-source licenses (supabase-swift, TOCropViewController), the app version, and "Built by Abdallah Kamash" with your portfolio link. 🔑 Wording.
- *Done when:* every row opens something real.
- ⏳ **Built.** Policies are in the app until there is a domain (6.5); the contact address is a placeholder. The owner checks the wording and adds a portfolio link.

10.11 **Sign out.**
- Keep the confirmation dialog (`SettingsView.swift:100-104`).
- Because the bag and wishlist now live on the server (4.10), signing out clears only the local cache. Update the dialog copy: "Your bag is saved to your account".
- *Done when:* signing back in restores the bag.
- ✅ **Done.** Warns when bag changes haven't reached the account yet.

10.12 **Delete account.**
- Keep the confirmation, add a typed "DELETE" for safety, show what gets removed (profile, photo, bag, wishlist, order history anonymised), and call the hardened `delete_user` (4.14).
- *Skill:* `ios-app-review-prep` (guideline 5.1.1(v)) · *Done when:* the account and all related data are gone (verified in the database).
- ✅ **Done.** `account_test.sql` checks that everything personal is gone.

10.13 **Data export (privacy).**
- "Download my data" builds a JSON of the profile, orders, addresses and reviews and offers it via `ShareLink`.
- *Skill:* `privacy-by-design` · *Done when:* the export opens in Files.
- ✅ **Done.** Fails out loud rather than leaving a part out, with one exception: on a server without `my_reviews`, it falls back to what that server can give.

10.14 **Account accessibility and copy pass.**
- Every row is a `NavigationLink` or `Button` with a label. Status counts are read as values. Copy is clarified ("To Receive", not "To Recieve", and so on).
- *Skill:* `impeccable clarify`, `accessibility-audit-ux` · *Done when:* there are zero unlabeled controls.
- ⏳ **Built** (labels and values). A VoiceOver walk is still to do.

10.15 **Tests.**
- Orders model (realtime merge), review submission rules, address CRUD, the sign-out cache clear, and a UI test for delete account against the fake service.
- *Done when:* green.
- ✅ **Done.** `AccountTests`, `CheckoutTests` (orders, addresses) and UI test `testAccountAndDeleteAccount`.

10.16 **Phase gate.**
- `settings-page-design` review and an impeccable critique of Account, Orders and Order detail.

---

## Phase 11 — System & service integrations

*Why:* "better integrations" means the app behaves like part of iOS, and its emails feel like part of the brand.

11.1 **Branded auth emails via Resend.** 🔑
- Set Supabase Auth's custom SMTP to Resend, with a verified sending domain.
- Restyle `docs/email-templates/confirm-signup.html` and add templates for recovery, email change and magic code. Each template shows the 6-digit code prominently and the button link.
- *Skill:* Resend MCP (`create-domain`, `verify-domain`), `accessible-document-design` · *Done when:* the test emails render in Apple Mail, Gmail and dark mode.
- ⏳ **Built, needs you.** One layout for four emails (confirm, recover, change email, sign-in code) in the new brand, looked at in light and dark in WebKit. Resend needs a domain you own; not seen in Apple Mail or Gmail.

11.2 **Order emails.**
- A `send-order-email` Edge Function, called by `place_order`, sends the confirmation and shipping updates via Resend's API. The key lives only in Edge Function secrets, never in the app.
- *Skill:* `secrets-management` · *Done when:* placing an order sends one email with the right totals.
- ⏳ **Built, needs you.** Choice: `place_order` doesn't call the function. A status change queues a message and `send-order-messages` sends it, so an order never fails because mail does. Tested locally with a stand-in mail server: one receipt with the right total, also after a failure. Not deployed.

11.3 **Push notifications.** 🔑
- APNs key, `UNUserNotificationCenter` and device tokens saved to a `device_tokens` table. An Edge Function sends the order status changes from 4.13.
- Ask for permission in onboarding (5.13), never at launch.
- *Done when:* a status change produces a notification that deep-links to the order.
- ⏳ **Built, needs you.** Device tokens, sending through Apple's push service (tested with a stand-in), and tapping a notification opens its order. iOS only gives a token with the push capability, which needs a paid membership, so nothing has arrived on a phone yet.

11.4 **Live Activity for delivery.**
- An ActivityKit `OrderActivityAttributes` (status, ETA, step x of 5), with Dynamic Island compact and expanded layouts.
- Started from order confirmation (9.12) and updated via push-to-update tokens (11.3) or locally in the demo.
- *Files:* new Widget Extension target · *Skill:* `swiftui-expert-skill` · *Done when:* the activity shows progress on the Lock Screen and Dynamic Island and ends at "Delivered".
- ✅ **Done**, seen on the Lock Screen of the simulator. Limit: it moves on only while the app runs until push exists (11.3); after 20 minutes it says to open the app. Not seen: the Dynamic Island (iPhone 17e has none).

11.5 **Home Screen and Lock Screen widgets.**
- "Flash sale ends in…" (`Text(timerInterval:)`, no timeline spam), "Track my order" and "Picked for you" (small, medium and accessory sizes).
- Data is shared through an App Group container.
- *Done when:* the widgets update from the app and tap through to the right screen.
- ✅ **Done.** Flash Sale, My Order, Picked for You and Wishlist, fed through an App Group. The app leaves small photos there, so widgets never use the network.

11.6 **App Intents and Shortcuts.**
- `OpenProductIntent`, `SearchProductsIntent`, `TrackOrderIntent` and `ViewBagIntent`, as an `AppShortcutsProvider` with natural phrases ("Track my FakeShoppe order").
- *Done when:* Siri and Spotlight can run each intent, and the shortcuts show in the Shortcuts app.
- ✅ **Done**, plus Scan a Product Code. Track My Order answers without opening the app. Not tried by voice.

11.7 **Spotlight indexing.**
- `CSSearchableItem` for each product (name, category, price and thumbnail) and each order, updated when the catalog syncs. `onContinueUserActivity` opens it.
- *Done when:* searching "Denim Shirt" in Spotlight opens the product.
- ✅ **Done.** Signing out removes the orders.

11.8 **Handoff and user activities.**
- `NSUserActivity` on product and order screens (for Handoff and Siri suggestions), plus `webpageURL` for universal links.
- *Done when:* a product opened on the phone appears in the iPad dock.
- ⏳ **Built.** Products and orders hand over with a FakeShoppe link; a web address joins once there is a domain (6.5). Needs two devices to try.

11.9 **Interactive widget toggle.**
- On a wishlist widget, the heart toggles via `AppIntent` without opening the app.
- *Done when:* toggling updates the app's wishlist after sync.
- ✅ **Done.** The tap waits in the App Group; the app applies it when next opened and sends it to the account.

11.10 **Control Center / Lock Screen control** (iOS 18+ ControlWidget): "Open Bag" or "Scan barcode" (8.12).
- *Done when:* the control appears in the Control Center gallery.
- ✅ **Done**: both, Open Bag and Scan Code.

11.11 **Analytics (privacy-first).**
- A tiny `AnalyticsService` protocol, with a no-op default and a self-hosted `events` table (or nothing). It records funnel steps: view product → add → checkout → order.
- No third-party SDK without your OK. 🔑
- *Skill:* `web-analytics-implementation` (adapted), `privacy-by-design` · *Done when:* the funnel is queryable in Supabase and the privacy label is updated.
- ✅ **Done**, stored in our own database (`shop_events`, in production since 2026-12-22). No user, device or product; once per step and visit; can be turned off in Privacy & Data. Query: `select * from shop_funnel`.

11.12 **Crash and error reporting.**
- MetricKit (`MXMetricManager`) to collect diagnostics and hang reports, plus Supabase Edge Function logs.
- *Done when:* a forced test crash shows up in the next MetricKit payload.
- ⏳ **Built.** MetricKit reports stay on the phone (the newest five) until the user sends one from Help & About. iOS only delivers real ones on a device.

11.13 **Privacy manifest.**
- `PrivacyInfo.xcprivacy` for the app and the extensions: the UserDefaults reason codes, collected data (email, name, photo, purchase history) and no tracking.
- *Skill:* `ios-app-review-prep` · *Done when:* Xcode's privacy report has no missing reasons.
- ✅ **Done** for the app and the widgets. Xcode's privacy report needs an archive: with 12.15.

11.14 **Background refresh.**
- `BGAppRefreshTask` refreshes the catalog cache and the order statuses for widgets.
- *Done when:* the widgets are current after a night offline.
- ✅ **Done**: orders, sale and widgets, about every four hours when iOS allows. The simulator never runs it.

11.15 **Integration tests.**
- Deep link and intent routing tests, widget timeline provider tests (with an injected clock), and Live Activity state mapping tests.
- *Done when:* green.
- ✅ **Done**: `IntegrationTests` (17 tests), `messages_and_events_test.sql` and `test_order_messages.py`. Found on the way: `test-database.sh` reported success when a test failed; fixed.

11.16 **Phase gate.**
- Every integration is demoed on a physical device. 🔑 Live Activities and push need one.
- README has a "Try it" section for each.
- ⏳ README has the "Try it" table. The demo on a real iPhone is yours.

---

## Phase 12 — Accessibility, motion, performance, testing & release

12.1 **Native accessibility audit (`impeccable audit`, native).**
- Re-score all five dimensions against the 2026-12-20 baseline of 8/20.
- *Done when:* the score is at least 17/20 with no P0 or P1 findings.
- ✅ **Done.** A native audit from the code scored 14/20 with six P1s; all six and the P2s are fixed. A second, independent audit then scored **15/20** with two P1s; those are fixed as well (`133d74a`), but it hasn't been scored a third time, so the 17/20 gate isn't shown.

12.2 **VoiceOver end to end.**
- Sign up → browse → filter → product → add → checkout → order → track, with the screen curtain on.
- Record the issues and fix them.
- *Skill:* `accessibility-testing`, `assistive-technology-guide` · *Done when:* the whole journey can be completed without sight.
- ⏳ **From code and Apple's audit only.** Failures, search counts, toasts with their Undo, and the new Welcome step are now spoken; labels were checked by `AccessibilityAuditTests` on 14 screens. Owner: walk through sign-up to order with VoiceOver on a real phone.

12.3 **Dynamic Type at AX5 on an SE.**
- Every screen. Use `ViewThatFits` and `AnyLayout` reflows (the patterns already used in `ProductRow` and `SectionHeader`), with no clipped prices or buttons.
- *Done when:* there's a screenshot set at AX5 with no truncation of essential content.
- ✅ **Done** at 375 pt width and AX5, whole pages drawn by `SnapshotTests` and looked at. Fixed: hearts, quantity control, delivery choices, account rows, order card, toasts, reviews, the field being typed in hidden by the keyboard.

12.4 **Voice Control and Full Keyboard Access.**
- Every control has a speakable name, and focus order is logical on iPad with a keyboard.
- *Done when:* a purchase works with Voice Control alone.
- ✅ **Built.** Every text button and heart has a real 44 pt tap area (the frame used to sit outside the button), spoken names start with the visible words, ⌘1 to ⌘4 and ⌘F switch tabs. ⏳ Not tried with Voice Control or a keyboard on a device.

12.5 **Contrast, color and other display settings.**
- Increase Contrast variants (asset catalog), Differentiate Without Color (status pills get icons), Smart Invert (images exempt) and Reduce Transparency (glass falls back to solid).
- *Skill:* `ui-ux-pro-max` pro-rules checklist · *Done when:* each setting is checked on key screens.
- ✅ **Done from code.** Photos and swatches ignore Smart Invert, the hero's shade is stronger with Increase Contrast and large text, pale list titles and system red replaced by tokens, widgets handle tinted Home Screens. ⏳ Tinted widgets and Reduce Transparency not looked at.

12.6 **Motion pass (`impeccable animate`).**
- One coherent system: zoom transitions, add-to-bag, heart, checkout step, confirmation. Every one has a Reduce Motion fallback, and there are no gratuitous loops.
- *Skill:* `impeccable-motion-reviewer` agent · *Done when:* the motion review returns no material fixes.
- ✅ **Done from code.** A photo already in memory draws in the first frame (it used to flash its placeholder), "Added" plays once per add, hearts bounce for taps and not for syncs, one haptic per choice, bag, promo, filter and address changes move instead of jumping, and every scale has a Reduce Motion fade. The hero no longer advances by itself (WCAG 2.2.2). Not built: the Bag tab icon that fills in steps, which needs a custom symbol. Not timed on a device.

12.7 **Delight pass (`impeccable delight`).**
- Small, earned moments: the confirmation, empty-state art, the free-shipping bar filling. No confetti spam.
- *Done when:* you approve them. 🔑

12.8 **Localization readiness.**
- String Catalogs (`Localizable.xcstrings`), no concatenated strings (today `"Hello, " + firstName(...)` in `ProfileView.swift:18` and the plural "item"/"items" code in `CartView.swift:66`), automatic grammar agreement for plurals, and locale-aware currency and dates.
- Add one extra language (Arabic, to test right-to-left). 🔑 Choose the language.
- *Skill:* `i18n-implementation`, `swiftui-pro` (`localization.md`) · *Done when:* the app runs fully mirrored in RTL with no layout bugs.
- ✅ **Done.** `Shared/Localizable.xcstrings` holds every text of the app and widgets with Arabic translations; plurals (six forms in Arabic) and word order live there, not in code. Words from the data (categories, colours, collections) go through `String.localizedTerm`. Every page was drawn in Arabic, also at AX5, and looked at. Fixed: ranges of days that read backwards, email and card fields, and titles in a face without Arabic letters. `LocalizationTests` fails when a text has no translation. In English by choice: product names, descriptions and reviews. Not translated: Siri phrases, emails and pushes. ⏳ Owner, or another Arabic reader: read the translations once; they were written by the assistant.

12.9 **Performance pass (`impeccable optimize`).**
- Instruments: time profiler on launch, SwiftUI view-body counts on Shop and Product, an allocations check for image memory, and hitches while scrolling.
- *Skill:* `swiftui-pro` (`performance-plus.md`), `performance-optimization` · *Done when:* the 1.14 targets are met on an SE.
- ⏳ **Built; the targets need a real iPhone.** Lists are lazy, card photos decode small and side by side off the main thread. **Launch**, optimised build in the simulator, warm cache: 1.6 s to a Shop that answers to touch, over the 1 s target. About 0.3 s is the app's own work; the rest passes before its code runs, mostly loading `AuthenticationServices` and `PhotosUI`, which cost an *empty* app the same second there. iPhones keep system frameworks preloaded, so it should be far shorter on one. **Photos:** 0.4 to 1.2 s for a first download from Unsplash (target 0.3 s, missed), at once from the cache. **Scrolling:** the simulator reports no late frames; `testScrollPerformance` measures them on a device. Owner: run it and `testLaunchPerformance` on an iPhone, and read the launch time with `log stream --predicate 'category == "launch"'`.

12.10 **Unit test coverage.**
- Swift Testing for all stores, services (against the fakes), routers, deep links, pricing math and validators.
- Parameterized tests where they fit (validators, link parsing).
- *Skill:* `swift-testing-pro` · *Done when:* at least 70% line coverage on `Core/` and `Features/*/Models`.
- ✅ **Done.** 70.5 % of the lines in `Core/` and 78.8 % in the features' models and stores, measured with `-enableCodeCoverage YES`. The least covered are the Supabase services, whose real tests are the database's own.

12.11 **UI test suite.**
- Page objects, `accessibilityIdentifier`s and a `-UITest` launch argument that boots the `Demo` configuration with fakes.
- Journeys: sign up, sign in, purchase, wishlist, order tracking, delete account.
- *Skill:* `e2e-testing-framework` · *Done when:* the suite is stable across 5 consecutive runs.
- ✅ **Done.** Page objects in `Pages.swift`; 14 journeys on in-memory data plus a launch measurement: sign-up and its mistakes, sign-in, guest, search, wishlist to bag, purchase, order tracking, offline, delete account, Arabic. Thirteen of them passed five full runs in a row; the two added after that passed on their own. `docs/redesign/journeys.md` lists which test covers which failure, and which are covered by unit tests only. The new tests found a real fault: after a wrong code the six boxes stayed full, so the right one couldn't be typed.

12.12 **Visual regression.**
- Snapshot the gallery (2.15) and key screens in light, dark and AX5, using `ImageRenderer` in tests (no new package) or an approved snapshot library. 🔑
- *Skill:* `visual-regression-testing` · *Done when:* an unintended change to a token fails a test.
- ✅ **Done.** `SnapshotTests` draws the gallery, Bag, Account and an order in light, dark and AX5 and compares them with `FakeShoppeTests/Snapshots/`. It uses UIKit's drawing, since `ImageRenderer` can't draw lists or scroll views. `TEST_RUNNER_REVIEW_SNAPSHOTS=<folder>` also draws eleven more pages for a person to look at.

12.13 **CI.**
- A GitHub Actions workflow (macOS runner) that builds, runs the unit and UI tests in the `Demo` configuration, runs SwiftLint if you approve it 🔑, and checks for new warnings (`-warnings-as-errors` on the app target).
- *Skill:* `testing-automation-framework`, `ci-cd-security` · *Done when:* pull requests show a green check.
- ✅ **Built.** `.github/workflows/ci.yml` runs unit and snapshot tests, UI journeys with the accessibility audit, and the database tests on every push, on GitHub's free runners, without secrets. No SwiftLint: it needs the owner's OK. ⏳ **Never run yet:** GitHub refuses to start jobs because the account is locked over a billing issue. Owner: settle that under Billing, then re-run the workflow and add its badge to the README.

12.14 **Security review.**
- Check for secrets in the repo, keys only in xcconfig or Edge Function secrets, RLS on every table (`get_advisors` clean), and no sensitive data in logs (`privacy: .private`).
- *Skill:* `security-review`, `security-audit-checklist` · *Done when:* the checklist is signed off.
- ✅ **Done**, by code review and tests of each attack. `20261222150000_hardening.sql` (in production since 2026-12-22): a bag line's size must belong to its product (a cheap product with an expensive one's size was charged the cheap price), a size is required so stock is always checked, ten orders an hour, one photo file per user, size limits. Anonymous counts and devices are capped. However a session ends, the bag is cleared from the phone; sign-in links are no longer logged; Siri needs an unlocked phone to read an order. ⏳ Owner: turn on "Secure password change" in the dashboard, and look at the old `index.html`, which points at another Supabase project. Left as is: one review per order line, so buying twice allows two.

12.15 **App Store readiness.**
- App icon (light, dark and tinted, iOS 26 layered via Icon Composer), launch screen, screenshots (6.9" and 6.3", plus iPad), description, keywords, privacy labels, demo account for review, and the 5.1.1(v) deletion path.
- *Skill:* `ios-app-review-prep`, `app-store-optimization` · *Done when:* a TestFlight build is uploaded. 🔑
- ⏳ **Prepared, not uploaded.** Texts, privacy answers and a checklist in [docs/app-store](../app-store/README.md), six iPhone screenshots, icon, launch screen. An unsigned Release archive builds (13 MB app) and carries the privacy manifests of the app, the widgets and two packages. Uploading, the 6.9" and iPad screenshots, a review account and a public privacy page need the owner.

12.16 **Portfolio packaging.**
- A README with the hero, features, architecture diagram, tech stack, "Try it" (TestFlight link and demo account) and the before/after gallery (1.2 vs final).
- A short screen recording of the purchase plus Live Activity.
- `DESIGN.md` and `PRODUCT.md` are linked.
- *Skill:* `ux-portfolio-builder` · *Done when:* a reviewer understands the app in 60 seconds from the README.
- ⏳ **README done:** what it is, pictures, before and after, an architecture diagram, how to run it. 56 pictures (14 screens, light and dark, default and largest text) from `scripts/take-screenshots.sh`, looked at. [A 22-second recording of a purchase](../redesign/purchase.mp4). Left: the Live Activity on video, and the owner's portfolio link.

12.17 **Final `impeccable polish` and `verification-before-completion`.**
- Fresh clone → build → tests → run the whole journey on a device.
- Every success metric from 1.14 is checked, with evidence attached.
- *Done when:* every metric is shown with output or screenshots, not assumed.
- ⏳ **Checked, not all met.** Results in [phase-12-gate.md](phase-12-gate.md). A real iPhone and the owner are needed for the rest.

---

## Order of work and dependencies

```
1 Direction ─► 2 Design system ─┐
             └► 3 Architecture ─┼─► 5 Auth ─┐
                4 Backend ──────┘           ├─► 7 Shop ─► 8 Search/Product ─► 9 Bag/Checkout ─► 10 Account ─► 11 Integrations ─► 12 Quality & release
                6 Shell/Nav ────────────────┘
```

- **Phases 2, 3 and 4 can run in parallel** after Phase 1, because they touch different files: tokens and components, Swift architecture, and SQL.
- **Phase 6** needs Phase 3's typed router.
- **Phases 7–10** each need Phases 2, 3, 4 and 6.
- **Phase 11** needs orders (Phases 4 and 9).
- **Phase 12** runs last. Its test and accessibility habits also apply inside every earlier phase gate.

### Decisions that need you (🔑) before their phase starts

| # | Decision | My recommendation |
|---|---|---|
| 1.4 / 1.5 | Product brief and visual direction | ~~Refined blue, editorial and image-led~~ **Chosen: "Carrier bag"** (see `docs/redesign/direction.md`) |
| 1.7 | Cart vs Bag naming, and the tab set | Bag; five tabs |
| 1.10 | Backend scope | Full Supabase |
| 1.11 | Sign-in methods | Email+password on one screen, OTP, and Sign in with Apple |
| 1.12 / 9.10 | Checkout depth and payment | Apple Pay sandbox, with a demo card as fallback |
| 1.13 | Product imagery source | Licensed stock in Supabase Storage |
| 5.11 | Stay signed in after a password reset | Yes |
| 8.13 | Photo search | Drop it |
| 9.13 | Guest browsing | Yes, and gate at checkout |
| 11.1 / 11.3 / 6.5 | Resend domain, APNs and Universal Links domain | Needs a domain you own |
| 12.8 | Second language | Arabic, to test right-to-left |

### Steps per phase

| Phase | Steps |
|---|---|
| 1 Baseline & direction | 16 |
| 2 Design system | 16 |
| 3 Architecture & Swift 6 | 17 |
| 4 Backend & security | 17 |
| 5 Auth & onboarding | 17 |
| 6 Shell & navigation | 16 |
| 7 Shop | 16 |
| 8 Search & product | 16 |
| 9 Bag & checkout | 16 |
| 10 Account & orders | 16 |
| 11 Integrations | 16 |
| 12 Quality & release | 17 |
