# FakeShoppe — Codebase Audit & Fix Plan

> **Superseded on 2026-12-21. Don't work from this plan.**
> Most items below have since been fixed. What is still open has moved into
> [`2026-12-21-redesign-plan.md`](2026-12-21-redesign-plan.md) (see its "Where the app stands today" section).
>
> | Item | Status |
> |---|---|
> | 1.1 deep-link casing | Done (`DeepLink.swift`) |
> | 1.2 auth listener | Done (stored `authChangesTask`) |
> | 1.3 strength rule on sign-in | Done (`validatesStrength: false`) |
> | 1.4 force-unwrap crashes | Done |
> | 1.5 Cancel / "Go to Mainpage" | Done (explicit destinations) |
> | 1.6 Welcome spinner and dots | Done; the dots still aren't accessible → redesign 5.13 |
> | 1.7 avatar sign-out | Done (Settings → Sign Out) |
> | 1.8 / 1.9 offline logout, blank launch | Done |
> | 2.1 pre-sign-in profile lookup | Done (profile is read after sign-in) |
> | 2.2 client-written `verified` | **Open** → redesign 4.3 |
> | 2.3 verify before auth | Done |
> | 2.4 orphaned users | Mostly done → server-side trigger in redesign 4.4 |
> | 2.5 swallowed errors | Mostly done → redesign 3.13, 5.10 |
> | 2.6 wrong email on Forgot | Done |
> | 2.7 hard-coded phone / SMS | Done (SMS labelled "coming soon") → removed in redesign 5.9 |
> | 2.8 base64 photo | **Open** → redesign 4.6 |
> | 2.9 `@AppStorage` in the object | Done |
> | 2.10 duplicated profile fetches | **Open** → redesign 3.7 |
> | 2.11 error-string matching | Done |
> | 2.12 recovery flow | Done (`pendingPasswordRecovery`, `whenReady`) |
> | 3.1–3.3, 3.7 timers and toasts | Done |
> | 3.4 base64 decoded in `body` | Done (`profileImage` decoded once) |
> | 3.5 image loading and lists | Partly done → redesign 2.9 |
> | 3.6 Swift 6 | **Open** → redesign 3.2 |
> | 4.1–4.8 | Done |
> | 4.9 dead controls | Now "coming soon" toasts → real features across redesign phases 7–10 |
> | 4.10, 4.11, 4.13, 4.14 | Done |
> | 4.12 copy | Mostly done → redesign 5.13, 10.14 |
> | 5.1 logic in views | **Open** → redesign 3.11 |
> | 5.2 dead code | Mostly done → redesign 1.15 |
> | 5.3, 5.5, 5.6, 5.9 | Done |
> | 5.4 naming | Done |
> | 5.7 tests | 44 tests now → redesign 12.10–12.11 |
> | 5.8 deployment target | Done (26.0) |

**Date:** 2026-12-20
**Scope:** All 44 tracked source/config files (~3,150 lines of Swift): `FakeShoppe/`, tests, Xcode project, repo root.
**Method:**
- Every file was read line by line.
- A clean simulator build was run. It succeeded with 1 compiler warning.
- Suspicious behaviour was checked with small scripts: URL scheme casing, font registration, and the supabase-swift 2.37.0 listener source.
- An impeccable native audit covered UI, accessibility and platform conformance (Phase 4).

**Status:** Plan only. Nothing has been fixed yet.

> ⚠️ **Uncommitted change in progress.** `FakeShoppe/auth/Supabase.swift` points at a *new* Supabase project (`bpsowhqurvvshfifqmat`). Every "verify in Supabase" item below applies to **that** project. Its tables, columns, RLS policies and redirect URLs must match what the code expects.

Legend: **[Confirmed]** = proven by build, a script, or library source. **[Code]** = clear from reading the code. **[Verify]** = depends on something outside the repo, such as the Supabase dashboard.

---

## Phase 0 — Verify open questions (≈30 min, no code changes)

These answers decide how some items in Phases 1–2 get fixed.

| # | Check | Where | Why it matters |
|---|---|---|---|
| 0.1 | Column types of `profiles.firstTime` and `profiles.verified` (bool or text?) | Supabase → Table editor | The app **inserts strings** `"true"`/`"false"` (`Supabase.swift:96-97, 305-306`) but **decodes `Bool`** (`Supabase.swift:349-350`). If the columns are `text`, `JSONDecoder` fails. `fetchProfileByID` and `fetchProfileByEmail` then silently return `nil` every time. |
| 0.2 | RLS policies on `profiles` (select / insert / update) | Supabase → Auth → Policies | Login reads `profiles` by email **before** the user is signed in (`LoginView.swift:118-123`). For that to work, anonymous users must be able to read the table. Sign-up inserts a profile when there may be no session yet. See 2.1 and 2.4. |
| 0.3 | "Confirm email" on or off | Supabase → Auth → Providers → Email | When it is on, `signUp` returns **no session**, which breaks the profile insert and `authState` logic (2.4). |
| 0.4 | Redirect allow-list contains `FakeShoppe://signup` and `FakeShoppe://recovery` | Supabase → Auth → URL Configuration | Without them, the email links never reach the app. |
| 0.5 | What `index.html` at the repo root is for | repo root | It looks like a hosted reset-password page. Decide whether it belongs in this repo (5.6). |

---

## Phase 1 — Crashes & broken flows (P0, fix first)

### 1.1 Deep links never get past the session exchange **[Confirmed]**
- **Where:** `auth/FakeShoppeApp.swift:25` and `:34`
- **What:** The code compares `url.scheme == "fakeshoppe"` in lowercase, but the registered scheme and all redirect URLs are `FakeShoppe` (`Info.plist`, `Supabase.swift:84, 174, 181`). `URL.scheme` keeps the original case: a script test returned `FakeShoppe`. So neither the **recovery** branch nor the **signup-confirm** branch can ever run.
- **Impact:** Tapping "reset password" or "confirm email" in the email opens the app and nothing happens. Reset-password is unreachable.
- **Fix:** Use `url.scheme?.lowercased() == "fakeshoppe"`. Better: switch on `url.host` after a single scheme check. Show a toast in the empty `else {}` at `:44-46` when `session(from:)` fails.
- **Verify:** Run `xcrun simctl openurl booted "FakeShoppe://recovery#..."` with a real link, then confirm the app lands on ResetPassword.

### 1.2 Auth listener is cancelled right after it is registered **[Confirmed]**
- **Where:** `auth/Supabase.swift:60-78`
- **What:** `onAuthStateChange` returns an `ObservationToken`. The code throws it away, and in supabase-swift 2.37.0 `ObservationToken.deinit` calls `cancel()`. The listener gets the initial session and then stops.
- **Impact:** The app never hears about token refreshes, server sign-outs, expired sessions or `passwordRecovery` events, so `authState` goes stale.
- **Fix:** Store the token in a property, e.g. `private var authListener: (any AuthStateChangeListenerRegistration)?`. Or replace the callback with `for await (event, session) in supabase.auth.authStateChanges` inside a stored `Task`. This also fixes the one compiler warning at `:62` (weak/strong capture).
- **Verify:** Sign out from the dashboard (or wait for a refresh) and confirm `authState` updates.

### 1.3 Existing users can be blocked from signing in **[Code]**
- **Where:** `screens/auth/PasswordView.swift:38-45` plus `components/text fields/RoundedTextField.swift:71-75`
- **What:** The login password box uses `type: .password`, and that type runs the **sign-up strength rule** (8+ chars, upper, number, special) as the user types. `attemptSignIn` then refuses to submit whenever `passwordError` is non-empty.
- **Impact:** Anyone whose real password doesn't meet today's rule, or who signed up before it, can never log in. The error text also wrongly tells them their password is "invalid".
- **Fix:** Add a `validatesStrength: Bool` flag, or a `.passwordEntry` vs `.newPassword` type, to `RoundedTextField`. Validate strength only on Create Account and Reset Password.

### 1.4 Force-unwrap crashes **[Code]**
| Where | Code | Risk |
|---|---|---|
| `screens/auth/ForgotPasswordView.swift:78` | `tabText[currentPage!]` | `scrollPosition(id:)` can write `nil` back into `currentPage` (e.g. during layout or paging), and the force-unwrap then crashes. Use `tabText[currentPage ?? 0]`. |
| `auth/Router.swift:34` | `path.removeLast()` | Crashes if the path is empty. That happens when a root screen calls `pop()`, e.g. a double tap on Cancel or "Go to Mainpage" after `replaceWith`. Add a `guard !path.isEmpty` check. |
| `components/scrolls/NamePriceHScroller.swift:39, 44` | `fakeItems["item\(i+1)"]!` | Keys `item16`–`item20` don't exist in `FakeData.swift`. Any range that reaches 15–19 crashes. Use an ordered array plus `?? ""`, or fix the data. |

### 1.5 "Go to Mainpage" / "Cancel" pop to the wrong place or crash **[Code]**
- **Where:**
  - `VerifyEmailView.swift:92-94`
  - `ForgotPasswordView.swift:157-159`
  - `ResetPasswordView.swift:138-140`
- **What:** All three call `router.pop()`. ResetPassword is reached via `reset()` and then `push`, so `pop()` lands on whatever the root is (Start). VerifyEmail's button reads "Go to Mainpage" but only pops one screen. After `backHomeThen`, that is Start, so the label is misleading.
- **Fix:** Give each button an explicit destination (`router.reset()` / `replaceWith(.start)`), and make `pop()` safe (1.4).

### 1.6 Welcome "Get Started" spinner is switched off before the work runs **[Code]**
- **Where:** `screens/auth/WelcomeView.swift:27-40`
- **What:** `isLoading = false` (`:39`) runs synchronously, right after the `Task` is launched, so the overlay never shows and the user can tap repeatedly. If `fetchProfileByID` returns `nil`, nothing happens and no error appears.
- **Fix:** Move `isLoading = false` inside the Task, using `defer`. Handle the `nil` case with a toast.
- **Also:** The page dots never move. `.tag(index)` is on the inner `WelcomeCardView` (`:71`), not on the direct child of the `TabView`'s `ForEach`, so `currentPage` never updates. Move `.tag` to the outer `VStack` (`:68-72`).

### 1.7 "Not you?" / avatar tap doesn't sign out **[Code]**
- **Where:** `screens/tabs/ProfileView.swift:91-96`
- **What:** Tapping the profile picture goes back to Start, but `signOut()` and `clearProfile()` are commented out. On the next launch, `NavigationRootView` restores the session and sends the user straight back to Homepage.
- **Fix:** Decide what the avatar tap should do. If it means "log out", restore the calls and await them before `replaceWith(.start)`. Otherwise add a real Sign Out button.

### 1.8 Launching offline logs the user out **[Code]**
- **Where:** `auth/NavigationRootView.swift:63-85` and `auth/Supabase.swift:321-334`
- **What:** `checkIfEmailExists` returns `false` on **any** error, including no network. The launch check then calls `signOut()` and `clearProfile()`.
- **Impact:** Opening the app in airplane mode or on a weak network wipes the session.
- **Fix:** Return a three-state result (`exists / notFound / failed`). Only sign out on a definite `notFound`. On `failed`, trust the stored session and the cached profile.

### 1.9 Blank white screen while the launch check runs **[Code]**
- **Where:** `auth/NavigationRootView.swift:54-56`
- **What:** The `else {}` branch renders nothing during the network round-trip. On a slow network that is a long blank screen.
- **Fix:** Show a launch view: logo, a `ProgressView`, and the same background.

---

## Phase 2 — Auth, data & security (P1 — portfolio demo)

> **Decision (2026-12-20): FakeShoppe is a portfolio demo with no real users.** That makes this phase P1, not P0.
> - The data-exposure items (2.1, 2.2, 2.8) don't put real people at risk.
> - Reviewers reading the code will still notice them, so they're worth fixing after Phase 1.
> - Use throwaway test accounts only, because the `profiles` table is likely world-readable until 2.1 is done.
> - 2.4, 2.5 and 2.6 cause visible failures during a demo, so do those first within this phase.

### 2.1 Profiles table must be anonymously readable for login to work **[Code → Verify 0.2]**
- **Where:**
  - `LoginView.swift:118-123`
  - `Supabase.swift:251-282` (`select("*")` by email)
  - `Supabase.swift:321-334`
- **What:** The login flow looks up the profile by email **before** authentication. For that to succeed, RLS must let the anon key read `profiles`. Anyone with the publishable key (which ships in the app binary) can then list every user's email, name and photo, and check whether a given email is registered.
- **Fix:**
  - Use one email+password step and call `signIn` directly, with no pre-lookup. Fetch the profile *after* sign-in.
  - If a two-step UI is required, put the lookup behind an RPC/Edge Function that returns only `exists: bool` and is rate-limited.
  - Lock `profiles` to `auth.uid() = id`.

### 2.2 "Verified" is a client-writable flag, not Supabase's confirmation **[Code]**
- **Where:**
  - `Supabase.swift:163-168`
  - `FakeShoppeApp.swift:37`
  - `Supabase.swift:301-315`
- **What:** `isEmailVerified` reads `profiles.verified`, and the app sets that column itself. Any signed-in client could set `verified=true`. Supabase already tracks the real value in `user.emailConfirmedAt` / `confirmedAt`, and `isEmailConfirmed()` (`:336`) exists but is never used.
- **Fix:** Use `session.user.emailConfirmedAt != nil` as the source of truth. Drop the `verified` column, or make it derived and read-only (a trigger or view).

### 2.3 Sign-in order: verification check happens before authentication **[Code]**
- **Where:** `PasswordView.swift:46-60`
- **What:** If the profile says "not verified", the app sends a verification email **without checking the password**. So anyone can trigger verification emails to any address. When Supabase's own confirmation is on, `signIn` already fails with "Email not confirmed", which can be handled directly.
- **Fix:** Call `signIn` first, then catch the not-confirmed error and route to VerifyEmail.

### 2.4 Sign-up can leave orphaned auth users and fake an authenticated state **[Code → Verify 0.3]**
- **Where:** `Supabase.swift:80-107`
- **What:**
  - (a) The profile `insert` runs *after* `auth.signUp`. If the insert fails because of RLS, a missing session or a type mismatch (0.1), the auth user exists but has no profile. The user sees an error. Retrying gives "already registered", or `checkIfEmailExists` returns false while signUp says the user exists.
  - (b) `authState = .authenticated(response.user)` is set even when `response.session == nil`, which is the email-confirm-on case.
  - (c) `if let userId = response.user.id.uuidString as String?` is a no-op optional dance.
- **Fix:**
  - Create the profile server-side with a Postgres trigger on `auth.users` insert, passing name and image via `signUp(data:)` metadata.
  - Only set `.authenticated` when a session exists.

### 2.5 Errors are swallowed, so the UI reports success after a failure **[Code]**
| Where | Problem |
|---|---|
| `Supabase.swift:170-176` `sendEmailVerification` | Declared `throws` but uses `try?`. The callers' `catch` never runs, and "Verification email sent" shows even when Supabase rate-limits or fails. |
| `Supabase.swift:301-315` `updateProfile` | `try?`. WelcomeView and the deep-link handler assume it worked. |
| `Supabase.swift:124-127` `signOut` | `try?`, then sets `.unauthenticated` regardless. That is acceptable, but it should log. |
| `Supabase.swift:317-319` `resetPassword(email:)` | Unused, and it has no `redirectTo`. Delete it. |
| `ForgotPasswordView.swift:149` | Sets `errorText`, but `errorText` is never displayed. Show it as a toast. |
| `VerifyEmailView.swift:82`, `ForgotPasswordView.swift:125` | The `catch` only clears loading, with no message. |

**Fix:** Make the service methods `throw`. Let views show toasts. Log with `os.Logger`.

### 2.6 Wrong email used on Forgot Password **[Code]**
- **Where:** `ForgotPasswordView.swift:104, 122, 139`
- **What:** The view uses `authManager.currentProfile.email`, which comes from the earlier `fetchProfileByEmail`. That only works when the user arrived from PasswordView. On ResetPassword (`:62`), the email shown is `storedProfileEmail`, which `clearProfile()` may already have emptied.
- **Fix:** Pass the email explicitly through the route, e.g. `case forgotPassword(email: String)`.

### 2.7 Hard-coded phone number and a disabled SMS option **[Code]**
- **Where:** `ForgotPasswordView.swift:86-90, 104`
- **What:** The masked number `+21891*****63` is hard-coded. The SMS option is visible but disabled, with no explanation.
- **Fix:** Remove it, or label it "Coming soon".

### 2.8 Profile photo stored as base64 in the DB and in UserDefaults **[Code]**
- **Where:**
  - `Supabase.swift:36, 95, 242, 353-358`
  - `CreateAccountView.swift:149`
- **What:** A full-resolution JPEG (quality 0.8, no resize) is stored as base64. It goes into a table column, then into `@AppStorage`, which is unencrypted UserDefaults intended for small values.
- **Impact:** Multi-MB rows and slow queries. A UserDefaults plist that loads on launch. Personal data at rest without protection.
- **Fix:**
  - Upload to **Supabase Storage** (`avatars/{uid}.jpg`), resized to about 512 px.
  - Store only the path or URL.
  - Cache on disk with `URLCache` or the file system.

### 2.9 `@AppStorage` inside an `ObservableObject` **[Code]**
- **Where:** `Supabase.swift:33-38`
- **What:** `@AppStorage` is designed for Views. Inside an `ObservableObject` it doesn't trigger `objectWillChange`, so views reading `storedProfile*` (e.g. `ResetPasswordView:62`) won't refresh. Six separate keys also duplicate `currentProfile`.
- **Fix:** Persist one `Codable` `Profile` (without the image) to UserDefaults or the Keychain in a `didSet` on `currentProfile`. Restore it in `init`.

### 2.10 Duplicated, inconsistent profile fetches **[Code]**
- **Where:** `Supabase.swift:185-299`
- **What:** `fetchProfileByID` drops the image, then `fetchProfileImage` re-fetches it. `fetchProfileByEmail` gets everything. `getUserIdByEmail` is unused. Each fetch overwrites `currentProfile`, including as a side effect of a check (`isEmailVerified` → `fetchProfileByEmail`). Some code uses `.single()`, which errors on 0 rows, while `checkIfEmailExists` treats `data.isEmpty` as meaningful when that can never happen.
- **Fix:** One `fetchProfile(id:)` that returns the value, with assignment done explicitly by the caller. Use `.maybeSingle()` or `.limit(1)` for existence checks. Delete the dead functions.

### 2.11 Brittle error-string matching **[Code]**
- **Where:** `CreateAccountView.swift:153-156`
- **What:** The code compares `error.localizedDescription` to one exact Supabase message, and it breaks if Supabase changes the wording.
- **Fix:** Match on `AuthError.weakPassword` (supabase-swift exposes error codes) or on the error `code`.

### 2.12 Recovery flow trusts any existing session **[Code]**
- **Where:** `FakeShoppeApp.swift:23-33`, `NavigationRootView.swift:59`
- **What:** `handleRecoverySession()` is really just "load the current session", and it is reused for sign-up confirmation too. Navigation also depends on `asyncAfter(1s)`, which races the root view if the app was cold-launched by the link.
- **Fix:**
  - Rename it to `refreshSession()`.
  - Handle the `.passwordRecovery` auth event, which needs 1.2 fixed, and route from there.
  - Replace the timed `asyncAfter` with state-driven navigation.

---

## Phase 3 — Performance, leaks & concurrency (P1)

### 3.1 `BackgroundIslands` timer runs forever and multiplies **[Code]**
- **Where:** `components/miscellaneous/BackgroundIslands.swift:73-84`
- **What:**
  - `Timer.scheduledTimer(0.1s, repeats: true)` is never invalidated.
  - It is started on **every** `onAppear`, and the view is on 7 screens.
  - It rewrites `@State` 10×/sec, forever, even after the screen is gone, so CPU and battery drain grows with navigation.
  - The `.smooth(duration: Double.random(...))` values are picked inside `body`, so the animation changes on every render.
  - Reduce Motion is ignored.
- **Fix:**
  - Use `.task { while !Task.isCancelled { …; try? await Task.sleep(for: .seconds(8)) } }`, which cancels automatically on disappear.
  - Store the duration in `IslandConfig`.
  - Skip the animation when `accessibilityReduceMotion` is on.
  - Or use `TimelineView`/`PhaseAnimator`.

### 3.2 Countdown timers stack up and speed up **[Code]**
- **Where:**
  - `VerifyEmailView.swift:18-33, 103-105`
  - `ForgotPasswordView.swift:32-47`
- **What:** Each `startResendTimer()` launches an untracked `Task`. Re-appearing, or tapping "Send Again", starts another loop while the old one keeps decrementing, so the countdown runs 2×, then 3×, and so on. The tasks also outlive the view.
- **Fix:** Store the `Task` and cancel it before starting a new one, or drive it from `.task(id:)`. Compute the remaining time from a `Date` deadline so it survives backgrounding.

### 3.3 Banner auto-scroll pause doesn't pause **[Code]**
- **Where:** `screens/tabs/ShopView.swift:99-104, 127`
- **What:** `timer.upstream.connect().cancel()` opens a **new** connection and cancels it immediately, so the running autoconnect timer keeps firing while the user drags. Each `restartTimer()` also stacks publishers.
- **Fix:** Replace it with `.task(id: currentIndex) { try? await Task.sleep(for: .seconds(3)); advance() }`, which resets naturally on any change. Pause while dragging with a `@GestureState`.

### 3.4 Base64 image decoding inside `body` **[Code]**
- **Where:**
  - `PasswordView.swift:78`
  - `VerifyEmailView.swift:42`
  - `ForgotPasswordView.swift:59`
  - `ProfileView.swift:80`
- **What:** `base64StringToImage(...)` decodes a multi-MB string and JPEG on every render. The islands timer forces a re-render 10×/sec, which makes this much worse.
- **Fix:** Decode once and keep a `UIImage?` on `AuthManager`, or switch to URL-based images (2.8).

### 3.5 Image loading & lists **[Code]**
- **Where:**
  - `NamePriceHScroller.swift:21`: 12× `AsyncImage` of the same placeholder URL, with no caching beyond the default `URLCache` and a red error icon on failure.
  - `ProfileView.swift:127-143`: `RVScroller` hard-codes 10 identical cards and has no `Lazy` stack.
- **Fix:** Use `LazyHStack`. Use `ForEach` over real `Item`s. Use a shared cached image loader. Show a neutral failure placeholder.

### 3.6 Swift 6 / strict concurrency readiness **[Confirmed by build settings]**
- **Where:** `project.pbxproj`: `SWIFT_VERSION = 5.0`, no strict-concurrency setting.
- **What:**
  - `Router` and `ToastManager` aren't `@MainActor`, yet they publish UI state. `ToastManager` is also called from background contexts.
  - There are redundant `await MainActor.run` calls inside the already-`@MainActor` `AuthManager`.
  - `Task {}` in `AuthManager.init` is unowned.
- **Fix:**
  - Mark `Router` and `ToastManager` `@MainActor`.
  - Remove the redundant `MainActor.run` calls.
  - Move to Swift 6 language mode, or at least `SWIFT_STRICT_CONCURRENCY = complete`, and fix the diagnostics.
  - Use the `swift-concurrency` skill for this pass.

### 3.7 Toast timing **[Code]**
- **Where:** `Toast.swift:48-63`
- **What:** `DispatchWorkItem` with `asyncAfter`. If a drag-dismiss happens and a new toast appears, the old work item can't clear it because it was cancelled, so behaviour is fine. However, toasts are often shown **twice** for the same error: `LoginView.swift:30/37` and then `:112`, and `:46` and then `:128/133`.
- **Fix:** Remove the duplicate `showToast` calls. Use a `Task` and `Task.sleep` on `@MainActor`.

---

## Phase 4 — UI, accessibility & platform (impeccable native audit)

### Audit Health Score

| # | Dimension | Score | Key finding |
|---|---|---|---|
| 1 | Accessibility | 1 | Icon-only controls have no labels. Many taps are `onTapGesture` on non-buttons, so VoiceOver can't reach them. Every font is a fixed size, with no Dynamic Type. |
| 2 | Performance | 1 | The perpetual 10 Hz islands timer on every screen, plus base64 decoding in `body` (Phase 3). |
| 3 | Appearance & Theming | 3 | Light/dark color tokens are a good foundation (`Colors.swift`). There are a few raw `.red`/`.gray`/`.green` values. |
| 4 | Platform Conformance | 2 | Back buttons are hidden on every screen, which kills edge-swipe back. The status bar is hidden app-wide. Custom page dots. |
| 5 | Adaptivity | 1 | Portrait-only. Fixed pixel offsets (islands ±500 pt, 105 pt avatars, 200 pt capsules). Untested on iPad and larger text. |
| **Total** | | **8/20** | **Poor** — expected for an in-progress portfolio app. The foundations are fixable. |

**Platform verdict:** The app reads as a custom-skinned app rather than a native one. Navigation fights the system, and accessibility is mostly absent. The tab bar and `NavigationStack` choices are right; the main problem is the hidden back buttons.

### P1 findings
| # | Issue | Where | Fix | Suggested command |
|---|---|---|---|---|
| 4.1 | Edge-swipe back disabled everywhere | `NavigationRootView.swift:20-50` (`.navigationBarBackButtonHidden()` ×20) | Keep system back on push screens (Login, CreateAccount, Password, ForgotPassword). Hide it only on true roots. Collapse the duplicated `switch` into one `destination(for:)` function. | `/impeccable adapt` |
| 4.2 | Tappables that aren't buttons | `PasswordView.swift:141-148` ("Not you?"), `ProfileView.swift:91` (avatar), `RadioCapsule.swift:36`, `ImagePickerWithCrop.swift:78-85`, `ShopView.swift:150` (banner dots) | Wrap each in `Button`, or add `.accessibilityAddTraits(.isButton)` and a label. Long-press-only "delete photo" needs a visible alternative or a `.contextMenu`. | `/impeccable harden` |
| 4.3 | Missing accessibility labels | `ProfileView.swift:64-66` (barcode / menu / gear icons), `ShopView.swift:169` (camera), `RoundedTextField.swift:84` (eye toggle), `StartView.swift:19` (logo) | Add `.accessibilityLabel("Show password")` etc. Mark decorative images `.accessibilityHidden(true)`, including the islands. | `/impeccable harden` |
| 4.4 | No Dynamic Type | `FontsExtensions.swift:11-21` | Use `.custom(name, size:, relativeTo: .body)`, or `Font.custom(_:size:relativeTo:)`, per text style. Test at AX5. | `/impeccable typeset` |
| 4.5 | Touch targets < 44 pt | `CircleButton` 35 pt (`ProfileView.swift:52`), `CapsuleText` 35 pt high, banner dots 10 pt, RadioCapsule check 24 pt | Add `.frame(minWidth:44, minHeight:44)` and `.contentShape`. | `/impeccable adapt` |
| 4.6 | Status bar hidden globally | `project.pbxproj` `INFOPLIST_KEY_UIStatusBarHidden = YES` | Remove it. Hiding time and battery in a shopping app isn't expected. | `/impeccable adapt` |
| 4.7 | Reduce Motion ignored | islands (3.1), banner slide, toast spring | Read `@Environment(\.accessibilityReduceMotion)` and use a crossfade or a static fallback. | `/impeccable animate` |
| 4.8 | Keyboard covers fields | `LoginView`, `ResetPasswordView` (`VStack`+`Spacer`, no `ScrollView`) | Wrap in a `ScrollView` with `.scrollDismissesKeyboard(.interactively)`. | `/impeccable adapt` |

### P2 findings
| # | Issue | Where | Fix | Suggested command |
|---|---|---|---|---|
| 4.9 | Dead controls look live | `ShopView.swift:165` search bound to `.constant("")`. "See All" (`:23, 34, 46`), camera button, CircleButtons, "Announcement" arrow, My Orders capsules: none do anything. | Wire them up or remove them. Placeholder tabs (Cart/Search/Wishlist show "Hello, World!") need empty states. | `/impeccable onboard` |
| 4.10 | Focus wiring may not work | `RoundedTextField` owns an internal `@FocusState` (`:27, 60, 63`) while parents apply `.focused($focusedField, …)` to the wrapper (Create/Login/Password/Reset) | Expose a `FocusState<Field?>.Binding` parameter, or apply `.focused` to the inner field only. Then test the "Next → next field" chain. | `/impeccable harden` |
| 4.11 | Text fields lack content types | `RoundedTextField.swift` | Add `.textContentType(.emailAddress / .password / .newPassword / .name)` so AutoFill and Passwords work. | `/impeccable harden` |
| 4.12 | Copy issues | `ProfileView.swift:211` "To Recieve" → "To Receive". `PasswordView.swift:88` "Hello, X!!". `StartView.swift:20` "FShoppe" vs app name. `CreateAccountView:69` "Create \nAccount" with a trailing space. Welcome copy is placeholder ("Not doing much, huh?"). | Fix and finalise the copy. | `/impeccable clarify` |
| 4.13 | Hard-coded colors | `Toast.swift:26-28`, `FlashSaleGird.swift:35`, `PasswordView.swift:111`, `NamePriceHScroller.swift:33`, `WelcomeView.swift:82` | Route through `Colors.swift` tokens or semantic system colors. | `/impeccable colorize` |
| 4.14 | CountdownTimer is fake | `ProfileView.swift:180-203` `CTimer` shows static "00 59 58" | Drive it from a real end date with `TimelineView`. | `/impeccable polish` |

**Positive findings:**
- The adaptive color tokens with dark variants are a solid base.
- `NavigationStack` with a typed `Route` enum is the right architecture.
- The Liquid Glass toast uses the system `glassEffect`.
- `PhotosPicker` plus TOCropViewController is a good native choice.
- Every screen honours dark mode.

---

## Phase 5 — Code health, tests & repo hygiene (P2–P3)

| # | Issue | Where | Fix |
|---|---|---|---|
| 5.1 | Business logic in views | `submit()` / `attemptSignIn()` / `handleSubmit()` in each auth view | Move flows into the view models (some already exist: `CreateAccountViewModel`, `LoginViewModel`). Inject an `AuthService` protocol so the logic can be tested. |
| 5.2 | Dead code | `CreateAccountViewModel.validateFields` and `firstNonEmptyError`, `getUserIdByEmail`, `resetPassword(email:)`, `isEmailConfirmed` (until 2.2), `PasswordField.swift` (unused, and has a hard-coded `"12345"` PIN at `:102`), unused `@State` in `ForgotPasswordView` (`newPassword`, `digits`, …), `Router.replaceLastWith`, `lastScreenPopped` hack, unused `GeometryReader`s | Delete them. |
| 5.3 | `Item` Codable mismatch | `FakeData.swift:11` `let id = UUID()` is excluded from `CodingKeys`, so IDs change on every decode. The dictionary keyed `"itemN"` has gaps (16–20) and no order. | Use `[Item]` with stable IDs. Make `id` decodable, or derive it from the key. |
| 5.4 | Naming | `FlashSaleGird` → `FlashSaleGrid`. `Supabase.swift` holds `AuthManager` and the helpers, so split it into `SupabaseClient+Config`, `AuthManager`, `Profile`, `ImageCoding`. `apb`/`asg`/`asb`/`apg` color names are cryptic. | Rename them. |
| 5.5 | Config in source | `Supabase.swift:12-20`: the URL and publishable key are inline. Publishable keys are designed to be public, so this is *not* a leak, **provided RLS is correct** (2.1). | Move them to an `.xcconfig` with Debug and Release values, so switching projects (the current uncommitted change) is a config change rather than a code edit. |
| 5.6 | Repo hygiene | There is no `.gitignore`. `xcuserdata/` is committed, including a breakpoint on the deleted `ProfileStore.swift`. There is an empty `package-lock.json` and an unrelated `index.html` at the root. | Add a standard Xcode `.gitignore`. Run `git rm --cached` on `xcuserdata`. Remove or relocate the web files (see 0.5). |
| 5.7 | No real tests | `FakeShoppeTests.swift` and the UI tests are empty templates | Add Swift Testing unit tests for: the password/email validators, `Router` (pop on empty, `replaceWith`), the deep-link parser (1.1 regression), `firstName`/`lastName` (they crash on nothing but mis-handle multiple spaces), and `AuthManager` against a mocked service. Add one UI test for the Start → Login → Password path. Use the `swift-testing-pro` skill. |
| 5.8 | Deployment target 26.1 | `project.pbxproj` | If the portfolio should run on more devices, consider iOS 26.0. Nothing used here needs 26.1. |
| 5.9 | Preview crashes | `CreateAccountView`/`LoginView`/`StartView`/`HomepageView` `#Preview` don't inject `Router`/`AuthManager` environment objects, so the previews crash. | Add `.environmentObject(...)` to the previews. |

---

## Suggested order of work

1. **Phase 0**, about 30 min, in the Supabase dashboard. The answers change how 1.8, 2.1, 2.2 and 2.4 are fixed.
2. **Phase 1**, one PR per item or a single "fix broken flows" PR. Each fix gets a regression check, plus a unit test where one is possible (Router, the URL parser, validators).
3. **Phase 2**: the auth redesign. Design it first, because the login flow and the DB schema change together.
4. **Phase 3**: performance and concurrency. Quick wins come first: 3.1, 3.2 and 3.3 are each roughly 10-line changes.
5. **Phase 4**: run the `/impeccable` commands listed, then `/impeccable polish`.
6. **Phase 5**: alongside the other phases, as files get touched. Add the `.gitignore` immediately.

**Counts (demo priorities):** P0 ≈ 9 (Phase 1) · P1 ≈ 30 (Phases 2–4) · P2 ≈ 15 · P3 ≈ 5

**Demo-specific priority:** For a portfolio piece, what a viewer or reviewer notices counts most. Within Phases 3–5, pull these forward:
- dead controls and the placeholder tabs (4.9)
- copy fixes (4.12)
- `.gitignore` / `xcuserdata` cleanup (5.6)
- the base64-in-`body` slowness (3.4)
