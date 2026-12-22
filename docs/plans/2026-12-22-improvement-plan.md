# Improvement plan 2: twelve phases after the redesign

**Goal:** finish what the redesign promised but left out, and add the few features a shopper would miss.

**Rules**
- App only: no database changes (the seven waiting migrations were applied on 2026-12-22, afterwards), no new packages, no paid services.
- Same "Carrier bag" design language and tokens ([DESIGN.md](../../DESIGN.md)).
- Every new text gets Arabic. Every new screen is looked at in light, dark, AX5 and Arabic.
- One commit per phase, after the build, the unit tests and the journeys it touches pass. The whole UI
  suite and the accessibility audit run at least every third phase.

| # | Phase | Why | Done when |
|---|---|---|---|
| 1 | **The bag fills up.** The Bag tab's icon shows 0, 1–2, 3–5 and 6+ items | `DESIGN.md` calls it the signature, and it was never built | The four levels are visible in the tab bar; VoiceOver still reads the count |
| 2 | **Search understands people.** "navy hoodie under $60", "size M shirts", "on sale", Arabic category and colour words | Today only whole names match, so two words in the wrong order find nothing | Words become filters the shopper sees and can turn off; tests cover English and Arabic |
| 3 | **Reviews you can use.** One menu to see only some stars and to sort, report by mail, hide on this phone | Long lists can't be narrowed; App Store rule 1.2 asks for report and hide | Works offline; hidden reviews stay hidden after a relaunch |
| 4 | **Size guide** from the size picker, in cm and inches | Size is required, and nothing helps to choose it | Opens only for products with sizes; readable at AX5 |
| 5 | **Price drops in the wishlist.** "$12 less than when you saved it" | The wishlist never gives a reason to come back | Based on the price remembered on the phone when saved |
| 6 | **Receipt.** An order shared as a PDF | Data export is JSON, which nobody can file | One tidy page, right totals, in both languages |
| 7 | **iPad and landscape.** Bag beside its summary, pointer and keyboard | iPad got wider columns, not a layout | ⏳ Built. Looked at on an iPad Pro 11-inch in portrait only; landscape, split view and pointer still need a look |
| 8 | **Tips** for the hidden things: scan a code, quick add, widgets | Nobody finds them | One at a time, never twice, off in tests |
| 9 | **What reviewers say**, summed up by Apple's on-device model | Private, free, and only where the phone has it | Invisible where the model isn't available |
| 10 | **Smaller stores.** `ShopStore` (460 lines) split by job | It does bag, wishlist, history, saving and sync | Same tests pass, none changed |
| 11 | **Look at everything new** in light, dark, AX5 and Arabic | | Pictures checked, faults fixed |
| 12 | **Fresh review and final checks** | | Review findings fixed; clean clone builds and passes |

Phase 9 is dropped first if time runs short.

## Review (phase 12)

A fresh reader went through the whole diff and found twelve faults, no lost data. All twelve are fixed,
with tests: prices like "under 1,000" and "٦٠ دولارًا", "black t-shirt", "watch for men", hats that
matched "that", letter sizes for hats and gloves, a colour typed alone, hidden reviews that would have
come back once reviews live on the server, a summary that used hidden reviews, sale prices when the phone
answers instead of the server, inch sizes that overlapped, two Arabic display faults, and four weak tests.

Final checks are in [phase-12-gate.md](phase-12-gate.md).

**Known and left:** the server's own search (`search_products`) still finds a word
in the middle of another one, so "tees" also finds the Steel Watch there. Fixing it needs one more migration.
