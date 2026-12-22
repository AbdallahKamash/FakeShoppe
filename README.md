# FakeShoppe

A native iOS shop, built with SwiftUI and Supabase as a portfolio project by Abdallah Kamash.
Nothing is sold: products, prices and orders are made up, and checkout only takes test cards.

<p align="center">
  <img src="docs/redesign/after/shop_iphone17e_light_default.jpg" width="24%" alt="The Shop: a cobalt band with a hero collection, categories and new products">
  <img src="docs/redesign/after/product_iphone17e_light_default.jpg" width="24%" alt="A product with its photo, price, sizes and Add to Bag">
  <img src="docs/redesign/after/cart_iphone17e_light_default.jpg" width="24%" alt="The bag with three products, their quantities and the checkout button">
  <img src="docs/redesign/after/profile_iphone17e_dark_default.jpg" width="24%" alt="Account in dark mode, with order counts and settings">
</p>

**[Watch a purchase](docs/redesign/purchase.mp4)** (22 seconds, from the bag to the order).

- **Shop:** collections, a timed flash sale, a search that understands "navy hoodie under 60" in English and Arabic, size guides, reviews with a summary made on the phone, code scanning
- **Buy:** a bag that syncs and works offline, promo codes, delivery options, orders that can't be placed twice
- **After:** order tracking, PDF receipts, price drops on saved items, reviews, saved addresses, data export, account deletion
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

## Before and after

The redesign took the first version, scored 8 out of 20 in a design audit, through
[twelve phases](docs/plans/2026-12-21-redesign-plan.md). The main screens of both versions are in
[before](docs/redesign/before) and [after](docs/redesign/after).

| | Shop | Bag | Start | Account |
|---|---|---|---|---|
| **Before** | <img src="docs/redesign/before/shop_iphone17e_light_default.jpg" width="170" alt="The old Shop"> | <img src="docs/redesign/before/cart_iphone17e_light_default.jpg" width="170" alt="The old cart"> | <img src="docs/redesign/before/start_iphone17e_light_default.jpg" width="170" alt="The old Start screen"> | <img src="docs/redesign/before/profile_iphone17e_light_default.jpg" width="170" alt="The old profile"> |
| **After** | <img src="docs/redesign/after/shop_iphone17e_light_default.jpg" width="170" alt="The new Shop"> | <img src="docs/redesign/after/cart_iphone17e_light_default.jpg" width="170" alt="The new bag"> | <img src="docs/redesign/after/start_iphone17e_light_default.jpg" width="170" alt="The new Start screen"> | <img src="docs/redesign/after/profile_iphone17e_light_default.jpg" width="170" alt="The new account page"> |

## How it is built

```mermaid
flowchart LR
    subgraph phone [On the phone]
        views[SwiftUI screens] --> stores["Stores (@Observable)"]
        stores --> protocols{{Service protocols}}
        stores --> cache[(Saved bag, catalogue<br>and orders)]
        stores --> snapshot[(Shared snapshot)]
        snapshot --> system[Widgets, Live Activity,<br>Siri, controls]
    end
    protocols -->|FakeShoppe| supabase
    protocols -->|FakeShoppe Demo,<br>tests, previews| memory[In-memory services]
    subgraph supabase [Supabase]
        rules[Row-level security] --> tables[(Postgres)]
        functions["Functions: place_order,<br>promo codes, reviews"] --> tables
        tables --> queue[Message queue] --> edge[Edge function:<br>email and push]
    end
```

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

## License

Copyright © 2025–2026 Abdallah Kamash. **All rights reserved.**

This code is not open source. You may not use, copy, modify or distribute any
part of it without written permission from me. See [LICENSE](LICENSE).
