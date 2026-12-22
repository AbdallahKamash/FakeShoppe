# FakeShoppe

[![CI](https://github.com/AbdallahKamash/FakeShoppe/actions/workflows/ci.yml/badge.svg)](https://github.com/AbdallahKamash/FakeShoppe/actions/workflows/ci.yml)

A native iOS shop, built with SwiftUI and Supabase as a portfolio project by Abdallah Kamash.
Nothing is sold: products, prices and orders are made up, and checkout only takes test cards.

- **Shop:** collections, a timed flash sale, search with filters, sizes and colours, reviews, code scanning
- **Buy:** a bag that syncs and works offline, promo codes, delivery options, orders that can't be placed twice
- **After:** order tracking, reviews, saved addresses, data export, account deletion
- **Beyond the app:** widgets, Live Activity, Siri and Shortcuts, Spotlight, Handoff, Control Center

## Run it

Xcode 27.1 or later, iOS 26 or later.

1. Open `FakeShoppe.xcodeproj`.
2. Choose the **FakeShoppe Demo** scheme and run. It works offline with made-up data; any email and
   password can create an account.

The **FakeShoppe** scheme talks to the Supabase project. [supabase/README.md](supabase/README.md)
explains the database and how to run all of it on your own computer.

## Try it

| What | How |
|---|---|
| Live Activity | Place an order, then lock the phone or look at the Dynamic Island |
| Widgets | Touch and hold the Home Screen, Edit, Add Widget, FakeShoppe. On the Wishlist widget, tap a heart: it changes without opening the app |
| Siri and Shortcuts | "Track my FakeShoppe order", "Show my FakeShoppe bag", "Search FakeShoppe" |
| Spotlight | Search the phone for "Denim Shirt" or an order number |
| Handoff | Open a product on an iPhone, then look at the Dock of an iPad with the same Apple Account |
| Control Center | Edit Control Center, Add a Control, FakeShoppe: Open Bag or Scan Code |
| Code scanning | Search, then the scan button, with a code from [docs/demo-codes](docs/demo-codes/README.md) (needs a real camera) |
| Links | `xcrun simctl openurl booted fakeshoppe://product/item4` |

The Live Activity only moves on while the app runs: updating it from the server needs push
notifications, which need a paid Apple Developer membership. The server side is ready.

## How it is built

- SwiftUI and Observation, Swift 6 with full concurrency checking. The one package besides
  Supabase is TOCropViewController, for profile photos.
- Services are protocols with a Supabase version and an in-memory one, chosen in
  `App/AppEnvironment.swift`. Previews, tests and the Demo scheme never touch the network.
- `Shared/` is what the app and its widgets have in common; `FakeShoppeWidgets/` is the extension.
- Prices, stock and totals are decided by the database, never by the app.
- [DESIGN.md](DESIGN.md) holds the design system, [PRODUCT.md](PRODUCT.md) who it is for, and
  [the plan](docs/plans/2026-12-21-redesign-plan.md) every step with what was checked.

## Test it

```bash
xcodebuild test -scheme FakeShoppe -destination 'platform=iOS Simulator,name=iPhone 17e'
```

```bash
./scripts/test-database.sh
```

```bash
python3 scripts/test_order_messages.py
```

The last two need the local database (`supabase start`).

## Privacy

No ads, no tracking, no third-party analytics. Visits are counted anonymously and can be turned off
in Account, Privacy & Data.
