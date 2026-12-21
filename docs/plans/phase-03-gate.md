# Phase 3 gate — Architecture & Swift 6 modernization

**Status:** gate passed on 2026-12-21, at `2722803` on branch `redesign/phase-03-architecture`. Not yet merged to main.

## Steps done

| Step | Commit | Verified by |
|---|---|---|
| 3.1 Feature folders, one type per file | `ad0dea2`, `56157dd` | Build |
| 3.2 Swift 6 language mode | `3c3c3b2` | Unit tests (53). Committed before the run finished; rerun afterwards and passed. |
| 3.3 `@Observable` everywhere | `eb2c2a4` | Full suite (56) |
| 3.4 / 3.7 / 3.8 Services behind protocols; findings A and B | `24f7ee8` | Unit tests (64) and UI tests (4) |
| 3.5 AppEnvironment (live or in-memory) | `db721ab` | Unit tests (64) and a `-DebugScreen profile` launch on fakes |
| 3.6 SessionStore, ProfileStore and AuthCoordinator | `65f8d9a` | Unit tests (64) and UI tests (4) |
| 3.9 No singletons in Features | `9b9bd00` | Unit tests (64) |
| 3.10 Typed, Codable navigation path | `d056764` | Unit tests (69) and UI tests (4) |
| 3.11 Screen models with ViewState | `b518198` | Unit tests (90) and UI tests (4) |
| 3.12 Deprecated API | `b122f37` | Unit tests (90) and UI tests (4); no deprecation warnings |
| 3.13 AppError and logger categories | `39eaa4c` | Unit tests (96) |
| 3.14 App data in files, not UserDefaults | `70794a6` | Unit tests (100), including migration tests, and UI tests (4) |
| 3.15 Catalog injected into ShopStore | `13b52bc` | Unit tests (100); the store tests use their own fixture |
| 3.16 xcconfig files and an offline Demo configuration | `c916804` | Each configuration's resolved settings, plus an offline Demo sign-up on the 17e |
| Release build fix | `56aff8b` | The Release build had been failing since before Phase 3 (Debug-only preview helper) |
| 3.17 Review fixes | `2722803` | Full suite 103/103 |

Findings A (an update cleared the photo) and B (booleans sent as strings) are fixed and covered by tests, **against the in-memory fake only**. They have not been checked against the live Supabase project.

## Deferred, on purpose

- **Bag, Order and Storage services → Phase 4.** Their tables don't exist yet, so their protocols would be guesses.
- **CatalogService → 3.15.**
- **Per-tab typed paths → Phase 6.1.** 3.10 made the single path a `[Route]` (Codable), but kept one stack. The plan's `[AuthRoute]`, `[ShopRoute]` and so on arrive with the per-tab stacks.
- **Phase 5.8 was done early in 3.10.** Marked in the plan.
- **Resend countdowns stay in Verify Email and Forgot Password.** They are screen timing, not business logic, and the two copies go when Phase 5 rebuilds both screens.

## Gate checks (3.17)

| Check | Result |
|---|---|
| Swift 6, zero warnings | Pass. A clean Debug build-for-testing, the Release build and the Demo build all have zero compiler warnings. |
| Tests | Pass. The result bundle holds 103 test cases, 4 of them UI tests, and all 103 pass. One run on the iPhone 17e, with parallel testing off. Phase 2 ended at 56; Phase 3 moved those tests to the new types and added more. They haven't been matched one-to-one against the plan's original 41. |
| No `do`/`catch` in views | Pass. Nothing matches in `*View.swift` or `App/`. |
| swiftui-pro full review, no high findings | **Partial.** A partial review found one high finding, which is fixed; a full review hasn't been run. Your call whether that's enough to merge. |

### The swiftui-pro review: what it covered

Phase 3 changed architecture, not visual design, so the review applied the **data-flow, navigation, Swift and hygiene** references. It checked the Phase 3 files by reading them and the whole app by searching for each rule. The design, views, accessibility, localization, performance and resizability references were **not** applied. They belong to the screen redesigns in Phases 5 to 10 and the audit in Phase 12.

Fixed in `2722803`:
- **High:** `Router` and `ToastManager` were owned by the `App`, so every window shared them (iPad, and iPhone Duo's inner display). Each window now owns its own.
- **Medium:** a `Binding(get:set:)` built inside Settings' view for its alert.
- **Medium:** a non-private `@State` in Forgot Password.
- **Low:** `String(format:)` in CTimer; force unwraps in DebugLaunch.

Left open, each with an owner:
- `CartRow`'s custom quantity binding → Phase 9 (the Bag redesign).
- `ForEach(texts.indices, id: \.self)` on Welcome, over a fixed array → Phase 5.13 (Welcome rebuild).
- The Supabase publishable key is committed in `Config/Shared.xcconfig`. It's meant to ship in the app and row-level security protects the data, so this is not a secret. Phase 4 reviews the RLS policies.

## Skills the plan names that weren't run

- **`impeccable clarify` (3.13).** The new error copy in `AppError` and the screen models was written by hand without it. Phase 5.10 rewrites the recovery copy anyway.
- **`offline-first-design` (3.14).** The file storage follows the plan's own description, without that skill's review.

## Not verified

- The built Info.plist has the right Supabase URL and key in Debug and Release (checked with `plutil`). But nothing has used them at runtime since 3.16, because every run used the Demo build or `-DebugScreen`.

- Findings A and B are checked against the in-memory fake only, not the live Supabase project.
- The move from UserDefaults to files is unit-tested, but hasn't been run on an install that has real old data. Every run here used `-DebugScreen` or Demo, which skip the move, because a live launch reaches the real project.
- The live service's new error mapping (rate limits on resend and reset, `URLError` passing through) is compiled but not exercised. The fakes stand in for Supabase.
