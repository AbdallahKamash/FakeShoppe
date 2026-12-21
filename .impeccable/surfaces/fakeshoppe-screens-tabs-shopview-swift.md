---
version: 1
slug: "fakeshoppe-screens-tabs-shopview-swift"
primary_target: "FakeShoppe/screens/tabs/ShopView.swift"
related_targets: ["FakeShoppe"]
---

# Surface brief: FakeShoppe app (all main screens)

- **Scope:** the iOS app's main screens. Shop is the first surface.
- **Mode:** operate.
- **Audience:** shoppers and portfolio reviewers, equally (see PRODUCT.md).
- **Job:** browse what's new, save, add to the Bag and check out (demo), with no dead ends.
- **Proof:** a real catalog (95 products, licensed photos), a real backend, native controls.
- **Constraints:**
  - native SwiftUI, iOS 26 target
  - Dynamic Type to AX5
  - Dark Mode and Increase Contrast
  - no new packages
- **Open decisions:** guest browsing (9.13); domain (6.5).

## Direction contract

**THESIS:** The shop's bag is its identity. A single cobalt colour, used the way a department store uses its carrier bag, owns the top of every main screen. Your own Bag in the tab bar fills as you add things. This rejects the category default of white, black type and photos, which could be any store.

**OWN-WORLD:**
- **Colours:**
  - cobalt #1D3BFF is the brand band and the one action tint (the band is its only non-interactive use)
  - white and warm off-white #F4F4F2 are the grounds
  - near-black #111 is the text
  - sticker yellow #FFD84D is for seals and labels only
- **Type:** Bricolage Grotesque for display; SF Pro for all UI.
- **Components:** native components (Liquid Glass tab bar, large titles, inset lists, system sheets), with cards rounded at 16–22 pt.

**STORY:**
- The shopper opens the app to the newest collection in the cobalt band.
- They scroll New In, heart items and add them to the Bag, and the Bag tab fills.
- They check out with demo Apple Pay. The confirmation seals the bag with an order sticker carrying the order number.
- They track the order to delivery.

**FIRST VIEWPORT:**
- The status bar and large title sit on the cobalt band, with the account button top right.
- The band holds the hero collection card (photo, yellow "New in" seal, headline, white "Shop the edit" button) and ends in a 30 pt rounded bottom edge.
- Below it, on off-white: "New in" with "See all", then a rail of product cards (photo, heart, name, price).
- The floating tab bar: Shop, Search, Wishlist, Bag (with fill level), Account.

**FORM:** "Carrier bag" world, position 1 of my grounded list (impeccable's pick, chosen over assigned position 4), seed:7cf772678de238e3.

**FINISH:** "unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance"
