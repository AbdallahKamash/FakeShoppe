-- Baseline: the profiles table as it existed in production on 2026-12-21,
-- before any migration files. It was created in the dashboard, so production's
-- migration history doesn't list it; this file records it so a fresh database
-- can be built from the repo. Written to be safe to run against production too
-- (every statement is guarded), but it is not meant to change anything there.
--
-- Known problems, fixed by later Phase 4 migrations rather than here:
--   * name and email are nullable; image holds a base64 photo (4.2, 4.6)
--   * verified is writable by the client (4.3)
--   * clients insert their own row; anon has table grants (4.4, 4.5)
--   * policies call auth.uid() per row instead of (select auth.uid()) (4.5)

create table if not exists public.profiles (
  id uuid not null primary key references auth.users (id),
  name text,
  email text,
  image text,
  "firstTime" boolean default true,
  verified boolean default false
);

alter table public.profiles enable row level security;

do $$
begin
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'profiles'
                 and policyname = 'Users can view their own profile.') then
    create policy "Users can view their own profile." on public.profiles
      for select using (auth.uid() = id);
  end if;
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'profiles'
                 and policyname = 'Users can insert their own profile.') then
    create policy "Users can insert their own profile." on public.profiles
      for insert with check (auth.uid() = id);
  end if;
  if not exists (select 1 from pg_policies where schemaname = 'public' and tablename = 'profiles'
                 and policyname = 'Users can update their own profile.') then
    create policy "Users can update their own profile." on public.profiles
      for update using (auth.uid() = id);
  end if;
end
$$;
