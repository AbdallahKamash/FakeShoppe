# Visual direction (redesign step 1.5)

**Chosen on:** 2026-12-21, by Abdallah.

**Look:** "Carrier bag". FakeShoppe looks like a famous department store's carrier bag: one bold colour you'd recognise across the street, and a Bag that visibly fills up as you shop.

The three options are kept in [`directions/`](directions/). Each one shows the Shop screen at 390×844; open it in a browser.

| Option | File | Outcome |
|---|---|---|
| Carrier bag | `carrier-bag.html` | **Chosen** |
| Sewing pattern | `sewing-pattern.html` | Not chosen. Its disciplines were kept (see below). |
| The usual | `the-usual.html` | Not chosen. This is the category standard. |

**How the options were made:** with impeccable's direction round (mode: operate, `seed:7cf772678de238e3`). Five catalog challengers were weighed and declined: guide map, character catalog, orienteering map, record catalog and departure board. Your answers ruled them out as too gimmicky or not shopping-shaped.

**Inputs from your answers:**
- **Nothing is sacred.** The old blue, Raleway, Nunito Sans and the logo can all be replaced.
- **The Shop screen leads with what's new.**
- **It must not:**
  - look like a template
  - be gimmicky
  - feel non-native

## Direction contract

**THESIS:** The shop's bag is its identity. A single cobalt colour, used the way a department store uses its carrier bag, owns the top of every main screen. Your own Bag in the tab bar fills as you add things. This rejects the category default of white, black type and photos, which could be any store.

**OWN-WORLD:**
- **Colours:**
  - cobalt `#1D3BFF` is the brand field and the one action tint
  - white and warm off-white (`#F4F4F2`) are the grounds
  - near-black `#111` is the text
  - a sticker yellow (`#FFD84D`) is used only for seals and labels ("New in", order stickers, the sale tag)
- **Type:** a grotesque with character (Bricolage Grotesque or equivalent; final pick in step 1.6) for display moments only. SF Pro carries all UI text with Dynamic Type.
- **Components:** native iOS throughout, including Liquid Glass tab bar, large titles, inset lists and system sheets. Cards are rounded at 16–22 pt.
- **Dark mode:** the cobalt band deepens and stays the brand field. Grounds go to near-black.

**STORY:**
- The shopper opens the app and sees the newest collection inside the cobalt band.
- They scroll New In, heart what they like, and add to their Bag.
- The Bag icon fills as items go in.
- They check out with the demo Apple Pay. The confirmation "seals the bag" with an order sticker carrying the order number.
- They track the order until it's delivered.
- A reviewer sees a store with one strong, ownable idea, built with native components.

**FIRST VIEWPORT (Shop):**
- The status bar and large title sit on the cobalt band, with the account button at the top right.
- The band holds the hero collection card (photo, a yellow "New in" seal, the headline, and a white "Shop the edit" button). The band ends in a 30 pt rounded bottom edge.
- Below it, on the off-white ground: the "New in" header with "See all", then a horizontal rail of product cards (photo, heart, name and price).
- The standard floating tab bar: Shop, Search, Wishlist, Bag (with fill level) and Account.

**FORM:** the "Carrier bag" world, from impeccable's grounded list. It was my top-ranked candidate ("Impeccable's pick"), chosen over the assigned roll. `seed:7cf772678de238e3`.

**FINISH:** "unreviewed and undocumented is unfinished; this build ends with the finish review, the verdict, DESIGN.md, and every shipping raster carrying its provenance"

## Disciplines kept from the options that lost

These are rules borrowed from the other options, not their look:

- **One dominant element per screen.** The band's hero owns the first view and nothing competes beside it. (From the guide map.)
- **The same fixed facts in the same place on every product card:** name, price and, where relevant, sizes and colours. (From the character catalog and sewing pattern.)
- **Cobalt is reserved for "yours and active":** the selected size, the active tab, your Bag, order progress. It is never decoration. (From the orienteering map.)
  - **The one sanctioned exception** is the brand band at the top of the main screens. It is the only non-interactive cobalt. Inside the band, actions use white buttons, so cobalt still means "yours and active" everywhere else.
- **Real order numbers** on the confirmation sticker, receipts, emails and Spotlight. (From the record catalog.)
- **Live changes update in place** (Bag count, stock, order status) without moving the layout. (From the departure board.)

## Honest risk

This is the direction most shop redesigns land on. It is familiar and effective, and only the Bag-as-identity idea keeps it from being "any store". Phases 2 and 9 must make the filling Bag and the order "seal" real, polished moments. If they don't, this turns into "the usual" in blue.

## Open details (decided later)

| Detail | Step |
|---|---|
| Display face | 1.6 |
| Exact cobalt shades for dark mode and Increase Contrast | Phase 2 tokens, with contrast checks |
| The Bag fill animation and Reduce Motion fallback | 2.5 and 8.8 |
