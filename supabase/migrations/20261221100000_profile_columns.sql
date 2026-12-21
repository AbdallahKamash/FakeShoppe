-- 4.2 Fix the profile columns.
--   * name and email can no longer be null (empty string when unknown)
--   * avatar_path (the photo's path in Storage, filled in by 4.6), created_at, updated_at
--   * updated_at is kept current by a trigger
--   * image (a base64 photo) is deprecated; dropped once avatars live in Storage (4.6)

update public.profiles p
set email = coalesce(p.email, u.email, '')
from auth.users u
where u.id = p.id and p.email is null;

update public.profiles set name = '' where name is null;
update public.profiles set email = '' where email is null;

alter table public.profiles
  alter column name set default '',
  alter column name set not null,
  alter column email set default '',
  alter column email set not null,
  alter column "firstTime" set not null,
  alter column verified set not null,
  add column if not exists avatar_path text,
  add column if not exists created_at timestamptz not null default now(),
  add column if not exists updated_at timestamptz not null default now();

comment on column public.profiles.image is
  'Deprecated: base64 photo. Replaced by avatar_path (Storage) in 4.6, then dropped.';

create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists profiles_set_updated_at on public.profiles;
create trigger profiles_set_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();
