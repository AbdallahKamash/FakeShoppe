# Information architecture (redesign step 1.7)

**Decided:** 2026-12-21.

**Naming:**
- "Bag" replaces "Cart" (confirmed by Abdallah).
- "Account" replaces "Profile". This was my call; it stands unless Abdallah objects.

## Today

```
Start ─┬─ Login (email) → Password → Shop
       ├─ Create account → Verify email → Welcome (4 cards) → Shop
       └─ Forgot password (email link · SMS "coming soon") → Reset password
Tabs: Shop · Wishlist · Cart · Profile · Search      (one NavigationStack wraps the TabView)
  Shop     : search field + camera ("coming soon"), banner (grey "0–4"), categories, 3× "See All" (dead), Top Products, Flash Sale, Just For You
  Profile  : "My Activity" / Scan / Menu (dead), Settings sheet, announcement (lorem ipsum), Recently Viewed, My Orders capsules (dead)
  Cart     : list, swipe actions, Checkout ("coming soon")
  Product  : pushed on top of the tab bar from any tab
```

**Problems:**
- **One stack around the TabView.** Pushing a product hides the tab bar, and switching tabs loses your place.
- **Three dead "See All" buttons**, and four dead Profile controls.
- **No category, collection, orders, checkout or address screens**, even though the UI points at them.
- **Search lives in two places:** the Shop field and the Search tab.

## Target

### Tabs (5, the HIG maximum)

| Tab | SF Symbol | Root screen | Its own stack holds |
|---|---|---|---|
| **Shop** | `house` | Shop home | Collection → Product, Category → Product, New In (all) → Product |
| **Search** | `magnifyingglass`, `role: .search` | Search (recent + suggested + categories) | Results (filters, sort) → Product |
| **Wishlist** | `heart` | Wishlist grid | Product |
| **Bag** | `bag` (fill level shows the contents) | Bag | Checkout (sheet) → Confirmation; Product |
| **Account** | `person.crop.circle` | Account | Orders → Order detail (tracking); Addresses; Payment (demo); Settings; Edit profile; About & credits |

**Rules**
- **One `NavigationStack` per tab** (`TabView` with `Tab` values, each owning a path in the Router). Product pages keep the tab bar. Re-tapping a tab pops it to its root.
- **The Shop search field goes.** The Search tab is the single search entry. The Shop large title carries only the account avatar.
- **Checkout is a sheet** over the Bag: a self-contained task that can be cancelled. Confirmation replaces the sheet's content, and "View order" deep-links into Account → Orders.
- **Settings stops being a sheet.** It becomes a pushed screen inside Account. Account becomes a native inset list (orders, addresses, payment, settings, sign out).

### Signed-out flow (full-screen, before the tabs)

```
Launch ─┬─ session valid ─────────────────────────────────────→ Tabs (Shop)
        └─ no session → Start ─┬─ Sign in (email + password, one screen; Sign in with Apple) → Tabs
                               ├─ Create account → Verify email (code or link) → Onboarding (1 screen) → Tabs
                               └─ Forgot password → "Check your email" → (link) → Reset password → Tabs
```

- Guest browsing (step 9.13) would let "Start" lead straight to Tabs, with sign-in asked for at checkout. It is still undecided.

### Every screen and how you reach it

| Screen | Reached from | Phase |
|---|---|---|
| Start | Launch, signed out | 5 |
| Sign in | Start; session expiry | 5 |
| Create account | Start, Sign in | 5 |
| Verify email | Create account; email link (universal link) | 5 |
| Forgot / Reset password | Sign in; email link | 5 |
| Onboarding | First verified launch | 5 |
| Shop home | Tab | 7 |
| Collection | Shop hero, Shop rails | 7 |
| Category | Shop categories, Search categories | 7 |
| New In / Popular (all) | Shop "See all" | 7 |
| Search + Results | Tab; Spotlight; Siri "search FakeShoppe for …" | 8 |
| Product | Any card; widget; Spotlight; share link | 8 |
| Wishlist | Tab | 8 |
| Bag | Tab; product "Go to Bag"; widget | 9 |
| Checkout (sheet) | Bag | 9 |
| Order confirmation | Checkout | 9 |
| Orders / Order detail | Account; confirmation; Live Activity; push notification | 10 |
| Addresses, Payment (demo) | Account; Checkout | 9–10 |
| Settings | Account | 10 |
| Edit profile (name, photo) | Account header | 10 |
| About & credits (photo licenses, "by Abdallah Kamash") | Settings | 10 |

### Deep links

Today the app handles only the auth links, through the `fakeshoppe://` scheme. Step 6.5 adds universal links in the form `https://<domain>/<path>` (the domain is decided there and in 11.1), and step 6.6 unifies them. The same routes resolve from notifications, widgets and Spotlight.

| Link | Opens |
|---|---|
| `/p/<product-id>` | Product, inside the Shop tab |
| `/c/<category>` | Category |
| `/bag` | Bag tab |
| `/orders/<order-number>` | Order detail, inside Account |
| `/auth/confirm`, `/auth/reset` | The existing auth links |
