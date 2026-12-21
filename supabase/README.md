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

## Local stack

Running a local stack needs the Supabase CLI and Docker, which aren't installed
yet.
