# Product

<!-- impeccable:product-schema 1 -->

## Platform

ios

## Users

FakeShoppe serves two audiences **equally** (confirmed 2026-12-21):

1. **Shoppers.** People browsing a fashion store on their iPhone, usually in short sessions: on a commute, on the sofa, or while waiting. They want to:
   - find something they like quickly
   - save it for later or buy it with as little typing as possible
   - know where their order is

   The store has to be believable enough that someone could use it as a real shop.
2. **Reviewers.** Hiring managers, recruiters, iOS engineers and designers evaluating Abdallah Kamash's work. They usually spend 1–5 minutes on it, through TestFlight, a screen recording, or the GitHub repo and README. They judge:
   - whether the full journey works with no dead ends
   - whether it feels native and polished
   - whether the code and backend behind it hold up

## Product Purpose

A complete, believable iPhone shopping experience covering:
- sign-up and sign-in
- discovery, search and product pages
- wishlist and bag
- checkout and order tracking
- account management

It exists as Abdallah Kamash's portfolio piece. It shows, in one product:
- native SwiftUI craft
- full-stack backend work
- product and UX design
- code quality and testing

All four strengths are in scope (confirmed 2026-12-21).

**Success means:**
- a shopper can go from first launch to a placed (demo) order without hitting a placeholder, a "coming soon" message or a dead control
- a reviewer comes away convinced of all four strengths

## Positioning

Most portfolio shopping apps are static UI mockups on hard-coded data. FakeShoppe is a working product:
- real accounts, email verification and password recovery
- a server-side catalog, bag, wishlist and orders, protected by row-level security
- realtime order status, plus system integrations (widgets, Live Activities, Siri and Spotlight)
- accessibility treated as a requirement, not an afterthought

The only fake part is payment, and it says so plainly.

## Operating Context

- **On iPhone:** used one-handed, often in short bursts. It has to cope with interruptions, weak or no network, and large text sizes.
- **On iPad:** must work, but iPhone comes first.
- **Reviewers** meet it through TestFlight builds, short screen recordings, the GitHub README and the source code itself. The repo and its docs (README, PRODUCT.md, DESIGN.md, `docs/plans/`) are part of the product as reviewers experience it.
- **Backend:** Supabase (Postgres, Auth, Storage, Edge Functions), project `bpsowhqurvvshfifqmat` in eu-central-1.

## Capabilities and Constraints

**Works today**
- Email + password accounts with email confirmation (6-digit code or link) and password recovery by email link.
- A demo catalog of 95 items in 8 categories (Shirts, Pants, Hoodies, Shoes, Bags, Watches, Hats, Accessories). The data is hard-coded and the pictures are SF Symbols.
- A device-only cart, wishlist and recently viewed list.
- Settings with sign-out and account deletion.

**Constraints**
- Native SwiftUI only. Deployment target iOS 26.0. No new third-party packages without approval. Existing packages: supabase-swift and TOCropViewController.
- **Payments are always demo.** No real charges, ever. The payment step labels itself as a demo.
- Test accounts only.
- The Supabase publishable key ships in the app. Access control must come from RLS.
- Apple requires in-app account deletion (App Store Review Guideline 5.1.1(v)).

**Terminology**
- The cart is called **"Bag"** in all user-facing copy (confirmed 2026-12-21). The code may keep `cart` names until Phase 9 renames them.
- "Wishlist" stays "Wishlist".
- Orders use the statuses placed → packed → shipped → out for delivery → delivered.

**Still undecided** (each has a plan step that decides it)
- Guest browsing: step 9.13.
- Second language: step 12.8.
- Domain for email, universal links and legal pages: steps 6.5 and 11.1.

## Brand Commitments

- **Name:** FakeShoppe. The name is a deliberate joke that tells reviewers it's a demo; the product itself should still look and work like a real store.
- **Visual direction:** "Carrier bag" (chosen 2026-12-21). The shop's bag is the identity: one bold cobalt field, and a Bag that fills as you shop. Details live in `docs/redesign/direction.md`; the old blue, Raleway and Nunito Sans are not commitments.
- **Credit:** the app is "by Abdallah Kamash". Where that credit lives (start screen vs About) is decided in step 5.12.

## Evidence on Hand

- **Catalog:** `FakeShoppe/FakeData.swift`, 95 items with names, prices and categories. The `imageUrl` values point at `example.com` and don't resolve.
- **Product photos:** none yet. They will come from **licensed stock** under a commercial-use license (for example Unsplash), credited in About (confirmed 2026-12-21; sourcing list in `docs/redesign/imagery.md`).
- **"Before" screenshots:** every screen, in `docs/redesign/before/`.
- **Email template:** `supabase/templates/`, written by `scripts/generate_auth_emails.py`.
- **What doesn't exist yet:** no reviews, testimonials, press, sales figures or real customers. Never fabricate them. Demo reviews (plan step 8.10) must be clearly labelled as demo content.

## Product Principles

1. **No dead ends.** Every visible control does something real, or it isn't shown. "Coming soon" is not a feature.
2. **Honest demo.** Fake only what has to be fake (payment, order shipping) and say so. Everything else (accounts, data, security) is real.
3. **Native first.** Use the platform's own patterns (navigation, search, sharing, AutoFill, widgets) before custom ones. It should feel like it belongs on iOS.
4. **Accessible by default.** VoiceOver, Dynamic Type up to AX5 and Reduce Motion are acceptance criteria for every screen.
5. **Shows its work.** Code, backend and docs are part of what reviewers judge, so they are held to the same bar as the UI.

## Accessibility & Inclusion

- **Target:** WCAG 2.2 AA-equivalent on iOS.
- **Every screen must:**
  - be usable with VoiceOver and Voice Control
  - support Dynamic Type up to AX5 without losing essential content
  - provide a Reduce Motion alternative for all non-essential motion
  - work with Increase Contrast and Reduce Transparency
  - keep touch targets at least 44×44 pt
- A full purchase must be possible with VoiceOver alone (redesign plan, success metrics).
- Right-to-left layout must work (a second, RTL language is tested in Phase 12).

## Decisions

These were made in auto mode on 2026-12-21, as the plan recommended. Abdallah can still overturn them before the phase they affect starts.

### Backend scope (step 1.10)

**Decision:** full Supabase. The catalog, Bag, Wishlist, recently viewed, orders, addresses and avatars all move to Postgres and Storage, with RLS on every table (Phase 4).

**Alternatives rejected:**
- **Keep the data local and fake:** it shows no backend skill.
- **A third-party commerce API (Shopify Storefront):** a new dependency, and it hides the backend work this portfolio exists to show.

**Rules:**
- Prices and stock are checked on the server when an order is placed.
- The app is read-mostly with an offline cache.
- Schema changes ship as migration files in the repo, applied only after Abdallah approves them.

### Sign-in methods (step 1.11)

**Decision:**
- **Email + password on one screen.** This replaces today's two-step email → password flow, and works with password AutoFill and passkey-style suggestions.
- **Email confirmation by 6-digit code or link**, kept.
- **Password reset by email link**, kept.
- **Sign in with Apple** added.
- **Passkeys** are a stretch goal only.
- **SMS is removed** (there is no SMS provider, and it costs money).

**Setup only Abdallah can do (listed in Phase 5):**
- Apple Developer: enable the Sign in with Apple capability and create a Services ID and key.
- Supabase dashboard: enable the Apple provider.
- Supabase: turn on leaked-password protection (an advisor warning today).

**Auth rules:**
- The session lives in the Keychain (the supabase-swift default).
- No email is shared with third parties.
- Account deletion stays in the app, and it also deletes the user's Storage objects.

### Checkout depth (step 1.12)

**Decision:** a full checkout flow with demo payment:
1. Address: saved, or new with system AutoFill.
2. Delivery option: Standard (free over $75) or Express ($9.95). Both are demo options.
3. Payment: an **Apple Pay sheet** in demo mode, using a sandbox merchant ID with no capture, or a **"Demo card"** fallback. Both are labelled "Demo, no charge" on the screen.
4. Review.
5. Place order.

**What happens on the server:**
- Placing an order writes an `orders` row and its `order_items` through one server function.
- The function re-checks price and stock and takes an idempotency key, so a retry can never create two orders.
- A server-side job moves the order through placed → packed → shipped → out for delivery → delivered on a demo clock. That drives push notifications and the Live Activity (Phase 11).

**What is never done:**
- No payment processor.
- No real card numbers, stored or accepted.
- No real charges.

**Apple Pay needs (Phase 9, Abdallah):** a merchant ID and the Apple Pay capability in the developer account. Without them, only the "Demo card" path ships.

## Success Metrics (step 1.14)

Each metric is checked at the Phase 12 release gate, and the result is recorded in `docs/plans/`.

**No dead ends**
- Zero "coming soon" toasts: `showComingSoon` no longer exists in the code.
- Zero dead or decor controls in `docs/redesign/inventory.md`.

**Journeys**
- All three journeys in `docs/redesign/journeys.md` pass as UI tests, including each listed failure path.
- A purchase can be completed with VoiceOver alone.
- Every screen works at AX5 with no clipped essential text.

**Quality scores**
- The impeccable audit score goes from **8/20** (2026-12-20) to **≥ 17/20**.
- The swiftui-pro review finds no high-severity issues.

**Performance** (on iPhone 17e)
- Cold launch to an interactive Shop in **< 1 s** with a warm cache (Instruments App Launch).
- Scrolling stays at 60/120 fps with no hitches over 1 frame in Shop and Search (Instruments Hitches).
- Product image first paint in **< 300 ms** on Wi-Fi.

**Code**
- 0 compiler warnings.
- Swift 6 language mode with complete concurrency checking.
- Test count goes from 44 to **≥ 150**, and covers stores, services and every journey.

**Backend**
- 0 Supabase security-advisor warnings: leaked-password protection is on, and `delete_user` is locked down.
- RLS is on every table, with policy tests.

**For reviewers**
- The README shows a 30-second screen recording, architecture notes and a TestFlight link.
- A reviewer can reach the full purchase journey in under 60 s from install.

