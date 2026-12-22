# End-to-end journeys (redesign step 1.8)

These are the three journeys the redesign must make flawless. Every step lists:
- the state on screen
- what can go wrong, and what the shopper sees then
- how they can leave

"Phase" points to where the plan builds it. **Every arrow has an error path, and no step ends in a dead end.**

## 1. First launch: a new shopper

| # | Step | State on screen | Can fail with | What they see | Exits |
|---|---|---|---|---|---|
| 1 | App opens | Launch screen (cobalt) → Start | No network | Start still shows; an inline banner says "You're offline. You can browse once you're connected." | Quit |
| 2 | Start | Product photo collage, "Create account" (primary), "Sign in", "Sign in with Apple" | none | none | Sign in · Create account · Apple |
| 3 | Create account | Name, email, password (with strength meter) on one screen; AutoFill strong password | Email already used · weak password · network | Inline error under the field ("This email already has an account. Sign in instead?" with a link) · retry button on network errors | Back to Start · Sign in link |
| 4 | Verify email | "We sent a 6-digit code to ada@…": code field (one-time-code AutoFill); "Open Mail"; resend timer (60 s) | Wrong or expired code · resend limit hit (Supabase rate limit) | Inline "That code didn't match. Try again or send a new one." · "You can request another code in 0:42" | Change email (back) · Resend · Opening the email link instead also verifies |
| 5 | Onboarding | One screen: pick the styles you like (optional), then allow notifications (system prompt, asked only here, with the reason shown first) | Notification permission denied | Nothing. Order updates still show in the app. | Skip |
| 6 | Shop | Signed-in Shop home, Bag empty | Catalog fetch fails | Skeleton, then "Couldn't load the shop" with a Retry button; cached catalog if any | Any tab |

## 2. Returning shopper

| # | Step | State | Can fail with | What they see | Exits |
|---|---|---|---|---|---|
| 1 | App opens | Session restored from Keychain → straight to Shop. Cached catalog first, then refreshed. | Session expired or revoked | Sign in sheet with the email pre-filled; Bag and Wishlist kept on the server | Sign in · Sign in with Apple · Forgot password |
| 2 | Shop | Hero collection, New in, "Pick up where you left off" (recently viewed), Bag fill shown in the tab bar | Offline | Cached content with an "Offline" pill; add-to-Bag queues and syncs later (Phase 4 offline rules) | Any tab |
| 3 | Forgot password (branch) | Email → "Check your email" → link → Reset password | Link expired or used · opened on another device | "This link has expired. Send a new one." button · instructions to open the link on the iPhone | Back to Sign in |

## 3. Purchase

| # | Step | State | Can fail with | What they see | Exits |
|---|---|---|---|---|---|
| 1 | Shop → Product | Photo gallery, name, price (sale price if any), size picker, colour, "Add to Bag" | Product removed or out of stock | Out-of-stock sizes are disabled and labelled; "Notify me" is a stretch goal; a removed product shows "No longer available" plus similar items | Back · Wishlist · Share |
| 2 | Add to Bag | Size required → the button adds; Bag tab fill animates (crossfade with Reduce Motion); haptic | No size chosen · stock ran out · network | The size picker shakes and says "Choose a size" (announced to VoiceOver) · "Only 1 left, added 1" · queued offline | "View Bag" toast action · keep shopping |
| 3 | Bag | Rows with quantity stepper, swipe to remove or save for later; subtotal, delivery estimate, "Checkout" | Price changed or item sold out since it was added | Row badge "Price changed" / "Sold out, remove"; Checkout disabled until resolved | Keep shopping · Wishlist |
| 4 | Checkout (sheet) | Address (saved or new; system address AutoFill) → Delivery option → Payment: **Apple Pay demo** or "Demo card" (both clearly labelled "Demo, no charge") → Review | Address incomplete · Apple Pay unavailable on the device · network | Inline field errors · demo card is the fallback · "Couldn't place your order. Nothing was charged." with Retry | Cancel (sheet dismiss, with a confirm guard only after an address was typed) |
| 5 | Place order | Order row written to Supabase (server checks stock and price) | Server rejects (stock or price) · timeout | Back to Review with the changed lines highlighted · idempotent retry (same client order key) so no duplicate orders | Back to Bag |
| 6 | Confirmation | "Your bag is sealed": order sticker with the order number, delivery date; "View order", "Keep shopping"; Live Activity starts (if allowed) | Live Activity not permitted | Nothing; the order shows in Account → Orders | View order · Keep shopping |
| 7 | Order tracking | Order detail: status timeline (placed → packed → shipped → out for delivery → delivered), driven by a server-side simulator; push and Live Activity updates | Push not allowed · offline | Status refreshes on open and on pull-to-refresh | Account · Contact support (mailto) |

## Cross-cutting rules

- **Errors say what happened and what to do next.** They never show a raw `Error.localizedDescription` (step 3.13 maps errors).
- **Nothing destructive happens without a way back.** Remove-from-Bag gets an Undo toast. Delete account, sign out and clear Bag keep their confirmation dialogs.
- **Every journey is a UI test** (step 12.11), launched through `-DebugScreen` and the seeded fakes. All three journeys are also run once with VoiceOver and at AX5.

## Which test covers which failure (step 12.11)

UI tests are in `FakeShoppeUITests`, unit tests in `FakeShoppeTests`, database tests in `supabase/tests`.

| Journey | Can fail with | Covered by |
|---|---|---|
| First launch 1 | No network | UI `testOfflineShopping`, unit `ConnectivityStoreTests` |
| First launch 3 | Email already used · weak password | UI `testSignUpProblems` · unit `AuthFlowTests` |
| First launch 4 | Wrong code · resend limit | UI `testSignUpProblems` · unit only |
| First launch 5 | Notifications refused | UI `testSignUpToShop` ("Not now") |
| First launch 6 | Catalogue fetch fails | Unit `ShopHomeTests` |
| Returning 1 | Wrong password · session ended | UI `testSignIn` · unit `AuthFlowTests` |
| Returning 3 | Link expired or used | Unit only |
| Purchase 1 | Product removed or sold out | Unit only |
| Purchase 2 | No size chosen · offline | UI `testSearchToBag` · UI `testOfflineShopping` |
| Purchase 3 and 5 | Price changed · sold out · lost answer | Unit `CheckoutTests`, database tests |
| Purchase 4 | Address incomplete · signed out | UI `testPurchase` · UI `testGuestIsAskedToSignInAtCheckout` |
| Purchase 7 | Offline | Unit `CheckoutTests` |
