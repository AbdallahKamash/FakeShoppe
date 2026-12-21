-- 4.6 Profile photos move to Storage (fixes D: base64 photos in the profiles row).
--
--   * a private "avatars" bucket; each photo lives at <user id>/avatar.jpg
--   * JPEG only, at most 1 MB (the app sends 512 px at quality 0.8, ~60 KB)
--   * a signed-in user can read, add, replace and delete files in their own
--     folder only; nobody else's photo is reachable
--   * profiles.avatar_path holds the path; profiles.image (base64) is dropped
--     in a later migration, once existing photos have been moved over

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('avatars', 'avatars', false, 1048576, array['image/jpeg'])
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Users read their own avatar" on storage.objects;
drop policy if exists "Users add their own avatar" on storage.objects;
drop policy if exists "Users replace their own avatar" on storage.objects;
drop policy if exists "Users delete their own avatar" on storage.objects;

create policy "Users read their own avatar" on storage.objects
  for select to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "Users add their own avatar" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "Users replace their own avatar" on storage.objects
  for update to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text)
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "Users delete their own avatar" on storage.objects
  for delete to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = (select auth.uid())::text);

-- avatar_path may only point into the owner's own folder.
alter table public.profiles drop constraint if exists profiles_avatar_path_own_folder;
alter table public.profiles add constraint profiles_avatar_path_own_folder
  check (avatar_path is null or avatar_path = id::text || '/avatar.jpg');
