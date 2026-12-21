-- 4.5 Tighten access to profiles.
--   * signed-in users read and update only their own row; nobody else gets anything
--   * clients can't insert (the server creates rows, 4.4) or delete (delete_user does)
--   * clients may update only name, firstTime, avatar_path and the deprecated
--     image; id, email, verified and the timestamps are server-owned
--   * auth.uid() is wrapped in a select so it is evaluated once per query

drop policy if exists "Users can insert their own profile." on public.profiles;
drop policy if exists "Users can view their own profile." on public.profiles;
drop policy if exists "Users can update their own profile." on public.profiles;

create policy "Users can view their own profile." on public.profiles
  for select to authenticated
  using ((select auth.uid()) = id);

create policy "Users can update their own profile." on public.profiles
  for update to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

revoke all on public.profiles from anon;
revoke all on public.profiles from authenticated;
grant select on public.profiles to authenticated;
grant update (name, "firstTime", avatar_path, image) on public.profiles to authenticated;
