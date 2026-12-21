# ui-ux-improvements branch: what changed and how to check it

None of the SwiftUI changes on this branch have been built in Xcode yet.
Build first, then walk through the checklist on a small iPhone (SE) and a
large one (Pro Max), in light and dark mode.

## Before testing

- Run `supabase/migrations/20261220225906_create_delete_user_function.sql` (already applied) in the Supabase SQL editor, or Delete Account
  will show an error and delete nothing.

## Checklist

- [ ] Shop tab: categories, Top Products, New Items, Flash Sale, Most Popular
      and Just For You show real products; tapping one opens its page.
- [ ] Tapping a category opens Search filtered to it.
- [ ] Typing in the Shop search field and pressing Search opens the Search tab.
- [ ] Product page: Add to Cart (haptic + toast), heart toggles the wishlist,
      Go to Cart switches to the Cart tab; back swipe works.
- [ ] Cart tab badge counts units; stepper changes quantity (0 removes);
      swipe to remove or save for later; Clear asks first; total is right.
- [ ] Wishlist: swipe right moves to cart, swipe left removes; empty state
      button goes to Shop.
- [ ] Search: category list when empty, results while typing, "No results"
      state for nonsense text, clear button works.
- [ ] Profile: Recently Viewed fills as you open products.
- [ ] Avatar or gear opens Settings; Sign Out and Delete Account both confirm.
- [ ] Create Account photo: tapping an existing photo shows Choose / Remove.
- [ ] Email and password fields show inline errors and a red border.
- [ ] Largest Dynamic Type size: nothing important is cut off.
- [ ] Cart, wishlist and history survive relaunch, and clear on sign out.
