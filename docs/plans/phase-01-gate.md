# Phase 1 gate: baseline and direction

**Date:** 2026-12-21.

**Branch:** `redesign/phase-01-direction`. Pushed, **not merged**: merging waits for Abdallah's sign-off.

| Step | Result | Where |
|---|---|---|
| 1.1 Baseline | Clean build, 0 warnings, 44/44 tests | `docs/plans/baseline-2026-12.md` |
| 1.2 Before screenshots | 120 shots: 15 screens × 2 devices × light/dark × default/AX5. Adds the debug-only `-DebugScreen` launch argument. | `docs/redesign/before/` |
| 1.3 Old audit superseded | Header and per-item status table | `docs/plans/2026-12-20-codebase-audit-plan.md` |
| 1.4 PRODUCT.md | Users, purpose, constraints, principles, accessibility | `PRODUCT.md` |
| 1.5 Visual direction | **Carrier bag**, picked by Abdallah from 3 options | `docs/redesign/direction.md`, `docs/redesign/directions/` |
| 1.6 Typography | SF Pro for UI, Bricolage Grotesque for display; 3 bundled fonts → 1 | `docs/redesign/typography.md` |
| 1.7 Information architecture | 5 tabs (Shop · Search · Wishlist · Bag · Account), one stack per tab, checkout as a sheet | `docs/redesign/ia.md` |
| 1.8 Journeys | First launch, returning, purchase; every step has a failure path | `docs/redesign/journeys.md` |
| 1.9 Control inventory | 12 dead or decor controls, each assigned to a step or removed | `docs/redesign/inventory.md` |
| 1.10 Backend scope | Full Supabase *(auto-mode call)* | `PRODUCT.md` → Decisions |
| 1.11 Sign-in | One-screen email + password, code or link verify, Sign in with Apple; SMS removed *(auto-mode call)* | `PRODUCT.md` → Decisions |
| 1.12 Checkout | Full flow, demo Apple Pay or demo card, server-checked orders *(auto-mode call)* | `PRODUCT.md` → Decisions |
| 1.13 Imagery | 95 products → about 118 licensed stock images, with licence rules and sizes | `docs/redesign/imagery.md` |
| 1.14 Success metrics | Measurable targets for the Phase 12 gate | `PRODUCT.md` → Success Metrics |
| 1.15 Dead assets | 3.8 MB of flags, 3 icons, `CountryFlag.swift` and `.phone` removed; build clean, 44/44 tests | commit `488ab94` |

## Corrections found on the way

- **The catalog has 95 products, not "about 60".** PRODUCT.md and the imagery list now say 95.
- **The plan's draft for 1.6 ("keep Nunito Sans for body") was overruled by the chosen direction.** The new choice and the reasoning are in `typography.md`.

## Waiting on Abdallah

1. **Sign-off** on PRODUCT.md, the direction and the IA, then **merge** this branch to `main`.
2. **The root `index.html`.** It is a hosted "Reset Password" page, and a Supabase redirect may point at it. Choose one:
   - keep it where it is
   - move it to `web/`, which changes its URL if it's served by GitHub Pages
   - delete it, once Phase 5 serves reset from the app's universal link
3. **The auto-mode calls for 1.10–1.12.** Overturn any of them before Phase 4 (backend) or Phase 5 (auth) starts.
4. **Naming:** "Account" for the Profile tab was my call (you confirmed only "Bag").
5. **Setup only Abdallah can do,** needed later: Sign in with Apple (Phase 5), the Apple Pay merchant ID (Phase 9), and Supabase leaked-password protection (Phase 4).

## Carried into Phase 2

- **Not done yet:** the impeccable surface brief (`impeccable surface-brief write`) with the direction contract, and the FORM line's list position. It is the first step of Phase 2, before any UI code. The plan now says so at the top of Phase 2.
- **The plan has an override block** at the start of Phase 2. Later steps that still mention the old blue, Nunito or Raleway are superseded by it.

