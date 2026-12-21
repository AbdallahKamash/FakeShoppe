-- Account deletion for FakeShoppe (Settings > Delete Account).
--
-- The app calls `supabase.rpc("delete_user")`. Already applied to production
-- (migration 20261220225906, the version this file is named after). The function runs with the owner's rights (security definer) but
-- only ever deletes the caller's own row, identified by auth.uid().
--
-- If public.profiles.id references auth.users(id) with ON DELETE CASCADE, the
-- profile row goes with it; otherwise the explicit delete below removes it.
-- Apple requires apps that let people create an account to let them delete it
-- (App Store Review Guideline 5.1.1(v)).

create or replace function public.delete_user()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := auth.uid();
begin
  if uid is null then
    raise exception 'Not signed in';
  end if;

  -- Cast both sides so this works whether profiles.id is uuid or text.
  delete from public.profiles where id::text = uid::text;
  delete from auth.users where id = uid;
end;
$$;

-- Only signed-in users may call it; anonymous callers may not.
revoke execute on function public.delete_user() from public, anon;
grant execute on function public.delete_user() to authenticated;
