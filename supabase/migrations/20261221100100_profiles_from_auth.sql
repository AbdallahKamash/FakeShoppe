-- 4.3 + 4.4 The server owns profile creation and "verified".
--
--   * A new auth user gets a profile row from a trigger, named from the sign-up
--     metadata (raw_user_meta_data.name). Clients no longer insert profiles.
--   * verified mirrors auth.users.email_confirmed_at, and email mirrors
--     auth.users.email, kept in step by a trigger. Clients can't write either (4.5).
--
-- Both functions are SECURITY DEFINER because they run from triggers on
-- auth.users, which clients can't write to. They take no arguments, are not
-- callable through the API (execute is revoked) and use an empty search_path.

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, name, email, verified)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'name', ''),
    coalesce(new.email, ''),
    new.email_confirmed_at is not null
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

create or replace function public.sync_profile_from_auth()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.profiles
  set verified = new.email_confirmed_at is not null,
      email = coalesce(new.email, '')
  where id = new.id;
  return new;
end;
$$;

revoke execute on function public.handle_new_user() from public, anon, authenticated;
revoke execute on function public.sync_profile_from_auth() from public, anon, authenticated;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

drop trigger if exists on_auth_user_updated on auth.users;
create trigger on_auth_user_updated
  after update of email, email_confirmed_at on auth.users
  for each row execute function public.sync_profile_from_auth();

-- Users who signed up before this trigger existed but never got a row.
insert into public.profiles (id, name, email, verified)
select u.id, coalesce(u.raw_user_meta_data ->> 'name', ''), coalesce(u.email, ''), u.email_confirmed_at is not null
from auth.users u
where not exists (select 1 from public.profiles p where p.id = u.id);

-- Bring existing rows' verified and email in line with auth.
update public.profiles p
set verified = u.email_confirmed_at is not null,
    email = coalesce(u.email, '')
from auth.users u
where u.id = p.id;
