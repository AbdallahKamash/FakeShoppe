# Control inventory (redesign step 1.9)

Every interactive control in the app on 2026-12-21, with:
- its status today: **live**, **dead** (shows "coming soon" or does nothing useful), or **decor** (looks tappable but isn't)
- its fate in the redesign

Taken from the source (`grep` for `Button`, `LongButton`, `SideButton`, `CircleButton`, `CapsuleButton`, `onTapGesture`, swipe and context actions, fields) and checked against the "before" screenshots.

**Result:** 12 dead or decor controls. Every one has a destination: built in a named step, or removed.

## Shop (`ShopView.swift`)

| Control | Today | Fate | Step |
|---|---|---|---|
| Search field | live (sends the query to the Search tab) | **Removed.** The Search tab is the only search entry (see [ia.md](ia.md)). | 6.11 |
| Camera button "Search by photo" (`:240`) | dead | **Moved** to the Search tab as photo search | 8.13 |
| Banner carousel (grey "0–4") | decor | **Rebuilt** as the collection hero in the cobalt band, linking to a Collection | 7.3 |
| Categories "See All" (`:23`) | dead | **Built:** all categories → Category screen | 7.6 |
| Category tiles | live (search by category) | **Rebuilt** as a category rail that opens the Category screen | 7.4 |
| New Items "See All" (`:32`) | dead | **Built:** New In list | 7.6 |
| Most Popular "See All" (`:40`) | dead | **Built:** Popular list | 7.6 |
| Flash Sale grid cells | live (open product) | **Kept.** The sale price is actually applied. | 7.7 |
| Product cards (all rails) | live | **Kept.** Heart added on the card. | 7.5 |

## Product (`ProductDetailView.swift`)

| Control | Today | Fate | Step |
|---|---|---|---|
| Add to Cart | live | **"Add to Bag"**, with size selection first | 8.7, 8.8 |
| Go to Cart | live | **"View Bag"**, as a toast action after adding | 8.8 |
| Wishlist heart | live | **Kept** (toolbar) | 8.9 |
| *(missing)* Share | none | **Added:** `ShareLink` with the universal link | 6.7 |

## Search (`SearchView.swift`)

| Control | Today | Fate | Step |
|---|---|---|---|
| Search field (`.searchable`-like `TextField`) | live | **Rebuilt** on `.searchable` with suggestions, recents and scopes | 8.1, 8.3 |
| Result rows | live | **Kept**, with filters and sort added | 8.4 |

## Wishlist (`WishlistView.swift`)

| Control | Today | Fate | Step |
|---|---|---|---|
| Browse Products (empty state) | live | **Kept** (copy updated) | 9.6 |
| Row tap | live | **Kept** | none |
| Swipe Remove / Move to Cart | live | **Kept**, renamed "Move to Bag", with Undo | 9.6 |

## Cart → Bag (`CartView.swift`)

| Control | Today | Fate | Step |
|---|---|---|---|
| Clear (with confirmation) | live | **Kept** | none |
| Start Shopping (empty state) | live | **Kept** | none |
| **Checkout** (`:92`) | dead | **Built:** checkout sheet | 9.7 |
| Swipe Remove / Save for Later | live | **Kept**, with Undo | 9.1, 9.5 |
| Context menu View / Remove | live | **Kept** | none |
| *(missing)* Quantity stepper | none | **Added** | 9.1 |

## Profile → Account (`ProfileView.swift`)

| Control | Today | Fate | Step |
|---|---|---|---|
| "My Activity" capsule (`:98`) | dead (and balloons at AX5) | **Removed.** Orders becomes a row in the Account list. | 10.1, 10.3 |
| Scan barcode (`:100`) | dead | **Moved** to the Search tab (barcode search) | 8.12 |
| Menu (`:101`) | dead | **Removed.** The Account list *is* the menu. | 10.1 |
| Settings (gear, `:102`) | live (sheet) | **Becomes** a pushed Settings row | 10.1 |
| Avatar | live (photo picker + crop) | **Kept** in Edit profile; the reload spinner bug fixed | 10.2, 10.6 |
| Announcement banner (`:155`, lorem ipsum) | dead | **Removed** from Account. Real announcements are the Shop hero. | 7.10 |
| Recently Viewed rail | live | **Moved** to Shop ("Pick up where you left off") | 7.9 |
| My Orders capsules: To Pay / To Receive / To Review (`:267–271`) | dead | **Built:** Orders list with status filters; "To Review" becomes write-a-review on delivered orders | 10.3, 10.5 |

## Settings (`SettingsView.swift`)

| Control | Today | Fate | Step |
|---|---|---|---|
| Clear Recently Viewed | live | **Kept** | none |
| Sign Out (with confirmation) | live | **Kept** | none |
| Delete Account (with confirmation and error alert) | live | **Kept**; the server function hardened | 4.14, 10.12 |
| Done | live | **Removed** (a pushed screen has a back button) | 10.1 |

## Sign-in flow (`screens/auth/`)

| Control | Today | Fate | Step |
|---|---|---|---|
| Start: "Let's Get Started" / "I already have an account" | live | **Rebuilt:** Create account · Sign in · Sign in with Apple | 5.12, 5.4 |
| Login: email field, Next, Cancel | live (two-step) | **Merged** into one Sign in screen (email + password) | 5.2 |
| Password: field, Sign in, Forgot password, "Not you?" | live | **Merged** into Sign in, with a "Welcome back" touch | 5.2, 5.3 |
| Create account: name, email, password, Done, Cancel | live | **Kept**, with AutoFill strong password and a strength meter | 5.5 |
| Verify email: code field, Verify, Send Again, Back to start | live | **Kept**, with one-time-code AutoFill and a resend timer | 5.7 |
| Forgot password: **SMS option** (`:92`) | dead ("SMS · Coming soon") | **Removed** (no SMS provider; email only) | 5.9 |
| Forgot password: email option, Next, Send Again, Cancel | live | **Kept** | 5.9 |
| Reset password: two fields, Save, Cancel | live | **Kept** | 5.11 |
| Welcome: 4 swipe cards with custom dots, Get Started | live (dots not accessible) | **Replaced** by a single Onboarding screen | 5.13 |
| Tap-to-dismiss-keyboard gestures (Login, Password, Reset) | live | **Replaced** by `.scrollDismissesKeyboard` | 5.2, 5.11 |

## Also removed (not controls)

These are dead code paths and assets the inventory found, handled in step 1.15:
- `ToastManager.showComingSoon`: deleted once its last caller is gone (9.7).
- `ProgressInWorkView` overlays: replaced by inline progress in buttons (2.7, 2.12).
- `CountryFlag.swift` and `flags/`: unused since the phone field went (done in 1.15).
