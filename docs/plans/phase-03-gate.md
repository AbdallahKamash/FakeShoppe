# Phase 3 gate — Architecture & Swift 6 modernization

**Status:** in progress. Branch `redesign/phase-03-architecture`. This record is filled in as steps land, and closed at 3.17.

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

Findings A (an update cleared the photo) and B (booleans sent as strings) are fixed and covered by tests, **against the in-memory fake only**. They have not been checked against the live Supabase project.

## Deferred, on purpose

- **Bag, Order and Storage services → Phase 4.** Their tables don't exist yet, so their protocols would be guesses.
- **CatalogService → 3.15.**
- **Per-tab typed paths → Phase 6.1.** 3.10 made the single path a `[Route]` (Codable), but kept one stack. The plan's `[AuthRoute]`, `[ShopRoute]` and so on arrive with the per-tab stacks.
- **Phase 5.8 was done early in 3.10.** Marked in the plan.
- **Resend countdowns stay in Verify Email and Forgot Password.** They are screen timing, not business logic, and the two copies go when Phase 5 rebuilds both screens.
