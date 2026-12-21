# Baseline before the redesign (Phase 1, step 1.1)

**Recorded:** 2026-12-21
**Commit:** `8bbd3c5` (main), plus the redesign plan
**Toolchain:** Xcode 27.3 (27C47). The simulator is an iPhone 17e on iOS 27.2.
**Project settings:**
- deployment target iOS 26.0
- `SWIFT_VERSION = 5.0`
- `SWIFT_APPROACHABLE_CONCURRENCY = YES`
- devices iPhone and iPad (`1,2`)

## Build

| Check | Result |
|---|---|
| `xcodebuild build` (generic iOS Simulator) | **Succeeded** |
| Compiler warnings | **0** |
| Other build messages | 1 informational note from `appintentsmetadataprocessor`: "Metadata extraction skipped, no AppIntents.framework dependency found". This is expected because the app has no App Intents yet (they arrive in plan step 11.6). |

## Tests

`xcodebuild test` on the iPhone 17e simulator (iOS 27.2):

| Target | Tests | Passed | Failed | Skipped |
|---|---|---|---|---|
| FakeShoppeTests (Swift Testing) | 41 | 41 | 0 | 0 |
| FakeShoppeUITests (XCTest) | 3 | 3 | 0 | 0 |
| **Total** | **44** | **44** | **0** | **0** |

- **Overall result:** Passed. The whole run took about 9 minutes. Almost all of that is the simulator cloning itself and launching the UI test runner.
- **Noise:** the log shows `NSMachErrorDomain -308 "(ipc/mig) server died"` while the test clones shut down. It has no effect on the results.
- **Unit suites:** Validation, Name, DeepLink, Router, DemoData, Catalog, ShopStore and AuthFailure.
- **UI tests:**
  - `testStartToLogin`, about 49 s
  - the launch test
  - the template example

## Size

| Measure | Value |
|---|---|
| Swift files in the app target | 44 |
| Lines of Swift in the app target | about 4,580 |
| Test files | 6, about 500 lines |
| "Coming soon" call sites (`showComingSoon`) | 7, in Profile (4), Shop (1), Cart (1) and the helper (1) |
| Flag SVGs in the asset catalog | 271 files, 3.8 MB |
| Bundled fonts | 3 families, 1.0 MB |

## Backend (Supabase `bpsowhqurvvshfifqmat`, eu-central-1, Postgres 17)

| Check | Result |
|---|---|
| Tables in `public` | 1: `profiles` (`id uuid` primary key and foreign key to `auth.users`, `name`, `email`, `image text`, `firstTime bool`, `verified bool`), with RLS on |
| Functions | `public.delete_user()`, which is `SECURITY DEFINER` |
| Security advisors | 2 warnings: `delete_user` is callable by signed-in users (intended, but it has to be documented and hardened; plan step 4.14), and leaked-password protection is off (plan step 4.15) |

## Why this matters

Every later phase gate compares against these numbers:
- the build has to stay at zero warnings
- the test count can only grow
- the advisors have to end up with only the documented `delete_user` note
