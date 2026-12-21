# Supabase

The database schema for FakeShoppe, as migration files. Production is the
project `bpsowhqurvvshfifqmat` (eu-central-1).

## Rules

- Every schema change is a file in `migrations/`, named `<timestamp>_<what>.sql`.
  Nothing is changed by hand in the dashboard.
- A migration is applied to a Supabase **branch** first, checked (app end to end,
  advisors), then applied to production. Each step needs the owner's go-ahead.

## Files

| Migration | What | In production |
|---|---|---|
| `20261220225900_baseline_profiles.sql` | The `profiles` table and its policies as they were before migrations existed | Yes (made in the dashboard; not in the migration history) |
| `20261220225906_create_delete_user_function.sql` | `delete_user()` for Settings > Delete Account | Yes |

## Local stack

Running a local stack needs the Supabase CLI and Docker, which aren't installed
yet. Until then, migrations are checked on a Supabase branch.
