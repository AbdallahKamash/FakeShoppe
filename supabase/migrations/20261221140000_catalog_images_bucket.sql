-- A public "catalog" bucket for product photos, category covers and collection
-- heroes, laid out as docs/redesign/imagery.md describes:
--   products/<item id>/1.webp (+ 1-thumb.webp), categories/<slug>.webp,
--   collections/<slug>.webp
-- Public, so the app loads them by URL with no sign-in and they cache well.
-- No storage policies: nobody can upload, replace or delete through the API;
-- only the service role (scripts run by the owner) writes here.

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('catalog', 'catalog', true, 2097152, array['image/webp'])
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;
