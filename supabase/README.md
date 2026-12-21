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
| `20261221100000_profile_columns.sql` | `name`/`email` not null; `avatar_path`, `created_at`, `updated_at` | No |
| `20261221100100_profiles_from_auth.sql` | The server creates profile rows and keeps `email` and `verified` in step with the account | No |
| `20261221100200_profiles_rls.sql` | Own row only; clients may update just `name`, `firstTime`, `avatar_path`, `image` | No |
| `20261221100300_avatars_bucket.sql` | Private `avatars` bucket; each user reads and writes only `<their id>/avatar.jpg` | No |

## Local stack

Needs the Supabase CLI (`brew install supabase/tap/supabase`) and Docker Desktop
with at least 4 GB of memory (Settings > Resources; on 1 GB the database stalls).

```bash
supabase start          # first run downloads about 3 GB of images
supabase db reset       # rebuild the local database from migrations/
docker exec -i supabase_db_FakeShoppe psql -U postgres -v ON_ERROR_STOP=1 -qtA < supabase/tests/profiles_test.sql
supabase stop
```

The tests in `tests/` run in a transaction that is rolled back, and raise on
the first failed check.
