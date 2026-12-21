-- 4.14 Deleting an account removes everything that is the user's (fixes M).
--
--   * profile: deleted here (its foreign key has no cascade)
--   * bag and wishlist: cascade from auth.users
--   * orders: kept for the shop's records but anonymised: user_id is cleared by
--     its foreign key and the address is removed here
--   * photo: Storage doesn't allow deleting files with SQL, so the app removes
--     <user id>/avatar.jpg through the Storage API before calling this
--
-- SECURITY DEFINER, deliberately (the advisor flags it): deleting from
-- auth.users needs the owner's rights. It only ever acts on auth.uid(), takes
-- no arguments, and uses an empty search_path with qualified names.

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

  update public.orders set address = null where user_id = uid;
  delete from public.profiles where id = uid;
  delete from auth.users where id = uid;
end;
$$;

revoke execute on function public.delete_user() from public, anon;
grant execute on function public.delete_user() to authenticated;
