# Phase 12 gate: final checks

**Status (2026-12-22): built and tested on one simulator. Not everything is met, and some of it needs a real
iPhone or the owner.** Covers both plans: the [redesign](2026-12-21-redesign-plan.md) and the
[improvements](2026-12-22-improvement-plan.md).

## Checks

| Check | Result |
|---|---|
| Fresh clone of `b14244a`, built and tested | Pass: 320 unit tests, 16 journeys (1 skipped), the accessibility audit and the launch tests. The audit fixes below came after it, so the clone doesn't include them. The final code was cloned and built again, but not tested again from the clone. |
| Final code, same machine | Pass on 2026-12-22 at 06:15: 321 unit tests, 16 journeys (1 skipped: scroll performance needs an iPhone), accessibility audit with no issues. |
| Database tests, local stack | Pass: all eight files, with `scripts/test-database.sh`. |
| Code coverage (from the clone) | App 78 %. Stores 96 %, screen models 94 %, in-memory and device services 97 %. **Supabase services 18 %:** they need a server, so most of that code is only tried by hand. |

## Success metrics (PRODUCT.md)

| Metric | Result |
|---|---|
| No "coming soon" | **Met.** No `showComingSoon` in the code. |
| No dead or decor controls | Built or removed step by step, per `docs/redesign/inventory.md`. Not walked through again from that list at the end. |
| Three journeys as UI tests, with every failure path | **Partly.** First launch, returning and purchase are covered, with wrong passwords, a used email, offline and empty forms. Not every failure path has a UI test; declined payments, stock and price changes are unit tests. |
| Purchase with VoiceOver alone | **Not shown.** Needs a real iPhone. The automatic accessibility audit passes. |
| AX5 without clipped text | Looked at on 14 screens, light and dark. No later pass over every screen. |
| Impeccable audit at least 17/20 | **Not shown.** An independent audit scored **15/20** (it was 8/20), with two P1s. Its findings are fixed in `133d74a`, but nobody has scored it again. |
| No high-severity swiftui-pro findings | **Met** for the files that review read. |
| Cold launch under 1 s | **Not met on the simulator:** about 1.6 s, of which about 0.26 s is our code (optimised build, measured before the last fixes). Debug builds from before and after those fixes both start in about 3.3 s, so they didn't slow it down. Measure on an iPhone. |
| No scroll hitches | **Not measured.** The simulator can't; `testScrollPerformance` needs an iPhone. |
| First photo in under 300 ms | **Not met:** 0.4 to 1.2 s on the simulator. |
| 0 compiler warnings | **Met.** A second fresh clone, of `4d7f775`, builds with none. |
| Swift 6 language mode | **Met.** |
| At least 150 tests | **Met:** 321 unit tests, plus the journeys. |
| 0 Supabase advisor warnings | **Not met:** ten. Leaked-password protection is a dashboard switch (owner). The other nine are functions meant to be called by the app. |
| RLS on every table, with tests | **Met.** All migrations are in production since 2026-12-22, and every public table there has RLS. The policy tests run on the local stack. |
| README with recording, architecture, TestFlight | Recording (22 s) and architecture are there. **TestFlight needs the owner.** |
| Purchase within 60 s of install | A recorded purchase takes 22 s, starting inside the app. Not timed from install. |

## What the independent audit found

Fixed in `133d74a`:

- Closing checkout or the address editor threw a typed address away without asking.
- The privacy texts said searches never leave the phone. A search is sent to the shop, and now they say so.
- **The country couldn't be changed at checkout.** The row did nothing there. The new purchase test caught it;
  the audit had only marked it as untested. It is now a list of its own, with search.
- Sign in and Reset password opened scrolled past their own title, and the blue bar had two shades.
- Buttons over product photos were hard to see in dark mode, a full-screen photo that failed stayed black, and
  photos that failed offline didn't come back with the connection.

Still open:

- Products in production claim 23,696 ratings, but the reviews table there is empty until the 375 demo reviews are added. The two announcements are missing there too, so the Shop shows no promo card.
- Create account still opens with its title scrolled away, because its three fields and button fill the space above
  the keyboard.
- On an iPhone on its side, the tab bar covers part of the first card's button until the page is scrolled.
- Shared links only open where the app is installed. That needs a domain (6.5).
- iPad landscape, split view, pointer, and iPhone Duo haven't been looked at.
