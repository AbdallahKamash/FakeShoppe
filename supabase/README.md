# Supabase

The database schema for FakeShoppe, as migration files. Production is the
project `bpsowhqurvvshfifqmat` (eu-central-1).

## Rules

- Every schema change is a file in `migrations/`, named `<timestamp>_<what>.sql`.
  Nothing is changed by hand in the dashboard.
- Paid services are off the table, so Supabase branches aren't used. A migration
  is checked on a free local stack (Supabase CLI and Docker) before production.
  Applying anything to production needs the owner's go-ahead.

## Files

| Migration | What | In production |
|---|---|---|
| `20261220225900_baseline_profiles.sql` | The `profiles` table and its policies as they were before migrations existed | Yes (made in the dashboard; not in the migration history) |
| `20261220225906_create_delete_user_function.sql` | `delete_user()` for Settings > Delete Account | Yes |
| `20261221100000_profile_columns.sql` | `name`/`email` not null; `avatar_path`, `created_at`, `updated_at` | Yes |
| `20261221100100_profiles_from_auth.sql` | The server creates profile rows and keeps `email` and `verified` in step with the account | Yes |
| `20261221100200_profiles_rls.sql` | Own row only; clients may update just `name`, `firstTime`, `avatar_path`, `image` | Yes |
| `20261221100300_avatars_bucket.sql` | Private `avatars` bucket; each user reads and writes only `<their id>/avatar.jpg` | Yes |
| `20261221110000_catalog_tables.sql` | `categories`, `products`, `product_images`, `product_variants`; read by anyone, written only by the service role | Yes |
| `20261221110100_merchandising.sql` | `collections` and `promotions` behind the shop's rails and flash sale; `product_prices` view | Yes |
| `20261221120000_bag_and_wishlist.sql` | `bag_items` and `wishlist_items`, own rows only | Yes |
| `20261221120100_orders.sql` | `orders` and `order_items` (read own, never written directly) and `promo_codes` | Yes |
| `20261221120200_place_order.sql` | `place_order(address, promo_code)`: prices, stock, promo, shipping and the order in one transaction | Yes |
| `20261221120300_order_progression.sql` | A `pg_cron` job moves demo orders to delivered over 15 minutes | Yes |
| `20261221120400_harden_delete_user.sql` | `delete_user()` also clears the bag, wishlist and order addresses | Yes |
| `20261221130000_renew_flash_sale.sql` | A `pg_cron` job restarts the demo flash sale for 24 hours whenever it ends | Yes |
| `20261221140000_catalog_images_bucket.sql` | Public `catalog` bucket for product photos; only the service role uploads | Yes |
| `20261221150000_onboarding_preferences.sql` | `favorite_categories` (real categories only, at most 20) and `notifications_opt_in` on profiles, updatable by their owner | Not yet |

## Seed

`seed.sql` is generated from the app's `FakeShoppe/Resources/catalog.json` by
`scripts/generate_seed.py`; edit the JSON, never the SQL. To check the two are
in step: `python3 scripts/generate_seed.py && git diff --exit-code supabase/seed.sql`. The app's offline demo
reads the same JSON, so the two catalogs can't drift apart. Product photos aren't
in the seed yet (the licensed stock from `docs/redesign/imagery.md` isn't
downloaded); the app shows category symbols until they are.

## Production

All migrations were applied to production (`bpsowhqurvvshfifqmat`) on
2026-12-21 with the owner's go-ahead, and its migration history uses the same
versions as the files here. The catalog in `seed.sql` was loaded there once by
hand (seeds don't run on hosted projects); after editing `catalog.json`, load the
changes there deliberately.

## Accepted advisor warnings

The security advisor flags two `SECURITY DEFINER` functions that signed-in users
can call. Both are deliberate:

- `delete_user()` must delete from `auth.users`, which needs the owner's rights.
- `place_order()` must write orders, which clients can't, so an order's prices
  always come from the catalog and never from the app.

Both act only on `auth.uid()`, take no user id, set `search_path = ''` and use
schema-qualified names. `anon` can't call either.

Two more, also accepted:

- **`promo_codes` has RLS on but no policies** (info). Deliberate: clients never
  read it; only `place_order()` looks codes up.
- **Leaked password protection is off.** It needs the Pro plan and this project
  stays on the free plan (owner's decision, 2026-12-21). Passwords still need 8+
  characters with upper and lower case, a digit and a symbol, and email
  confirmation is on.

## Local stack

Needs the Supabase CLI (`brew install supabase/tap/supabase`) and Docker Desktop
with at least 4 GB of memory (Settings > Resources; on 1 GB the database stalls).

```bash
supabase start          # first run downloads about 3 GB of images
supabase db reset       # rebuild the local database from migrations/
./scripts/test-database.sh   # every check in supabase/tests/
supabase stop
```

The tests in `tests/` run in a transaction that is rolled back, and raise on
the first failed check.

### Running the app against the local stack

Create `Config/Local.local.xcconfig` (gitignored) with the local address and the
publishable key that `supabase status` prints:

```
SUPABASE_URL = http:/$()/127.0.0.1:54321
SUPABASE_PUBLISHABLE_KEY = sb_publishable_…
```

Debug builds then talk to the local stack; delete the file to go back to
production. Plain `http://127.0.0.1` works in the simulator without an App
Transport Security exception. Emails land in Mailpit at http://127.0.0.1:54324,
which shows the 6-digit codes.

Checked this way on 2026-12-21: sign-up, email code, Welcome and the shop all
work, and finishing Welcome saves `firstTime = false` as a real boolean.
