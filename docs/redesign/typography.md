# Typography (redesign step 1.6)

**Decided:** 2026-12-21.

**From three bundled families to one:**
- **SF Pro** (the system font) carries all UI and reading text.
- **Bricolage Grotesque** is used for display moments only.
- **Raleway, Nunito Sans and Poppins** are all removed in Phase 2 (step 2.3), once nothing uses them.

## Why

- **The plan's draft was wrong.** It said "keep Nunito Sans for body". That was written before the direction was chosen. In the "Carrier bag" direction, the brand speaks through one colour field and a few loud display moments, not through body text.
- **SF Pro is the native choice** (impeccable iOS reference; HIG). Its benefits:
  - It follows Dynamic Type to AX5 with no work.
  - It has optical sizes and tabular numerals for prices.
  - Reviewers read it as "native".
- **Fewer custom fonts:** one bundled font instead of three, so a smaller bundle and fewer `Font.custom` call sites.
- **Bricolage Grotesque** is a grotesque with character, close to department-store signage. It has a variable weight axis (200–800) and an optical-size axis, and is SIL Open Font License 1.1, so it's free to bundle.
  - It's not on impeccable's list of overused defaults.
  - It is used only at 20 pt and up (plus the small sticker labels). The sketch for the chosen direction (`directions/carrier-bag.html`) used it this way.

## Scale

All sizes are at the default text size (Large). Every style scales with Dynamic Type through `relativeTo:`. Custom display styles use `Font.custom(_:size:relativeTo:)`.

| Role | Face | Weight | Size / leading | Scales with | Where |
|---|---|---|---|---|---|
| Screen title | Bricolage | 800 | 34 / 41 | `.largeTitle` | Large titles of the top-level tabs (via nav bar appearance) |
| Hero headline | Bricolage | 800 | 28 / 32 | `.title` | Collection hero, order confirmation |
| Section header | Bricolage | 700 | 22 / 26 | `.title2` | "New in", "Recently viewed", Bag summary |
| Sticker label | Bricolage | 800 | 11 / 12, uppercase, +4% tracking | `.caption2` | Yellow seals ("New in", "Sale", order sticker) |
| Headline | SF Pro | semibold | 17 / 22 | `.headline` | Product title on the product page, list row titles |
| Body | SF Pro | regular | 17 / 22 | `.body` | Descriptions, forms |
| Product name | SF Pro | semibold | 15 / 20 | `.subheadline` | Product cards |
| Price | SF Pro | regular (sale: semibold), `monospacedDigit()` | 15 / 20 | `.subheadline` | Cards, Bag rows (sale price in primary text, old price struck through in secondary, plus a yellow percent-off sticker; see DESIGN.md) |
| Meta | SF Pro | regular | 13 / 18 | `.footnote` | Size range, delivery date, counts |
| Caption | SF Pro | regular | 12 / 16 | `.caption` | Legal, photo credits |

**Rules**
- Display tracking is −2% at 28 pt and up. Never tighter than −4%.
- Never use Bricolage for body text, buttons, form fields or prices.
- At accessibility sizes (AX1–AX5), the hero headline and section headers may wrap to two lines. Layouts must stack, not truncate (this is checked against the AX5 "before" shots).
- Prices use `.formatted(.currency(code: "USD"))`. This keeps the shopper's locale grouping and is not hard-coded. The "before" shots show "US$45,00" because of the simulator's locale; that format is correct, not a bug.
- **Dark mode and Increase Contrast** use the same faces. Bricolage drops one weight step on dark backgrounds where it looks heavy (decided by eye in Phase 2).

## Files touched later (Phase 2, step 2.3)

- Add `Fonts/BricolageGrotesque-Variable.ttf` and its `OFL.txt`.
- Update `Info.plist` → `UIAppFonts`: the one new font only.
- Replace `FontsExtensions.swift` with `Typography.swift`: the semantic styles above as `Font` statics.
- Remove `Nunito.ttf`, `Raleway.ttf` and `Poppins-Medium.ttf`, after all 63 uses of the Raleway, Nunito and Poppins helpers are migrated.
