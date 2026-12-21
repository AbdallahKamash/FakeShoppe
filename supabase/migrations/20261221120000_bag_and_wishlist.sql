-- 4.10 The bag and wishlist live on the server (fixes G: they were only on the
-- device, so a new account inherited the last user's bag and nothing followed
-- the user to another device).
--
-- A bag line is a product, plus a size/color variant once the product page lets
-- the shopper pick one (until then variant_id is null). Each user reads and
-- writes only their own rows; rows go when the account is deleted.

create table public.bag_items (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  product_id text not null references public.products (id) on delete cascade,
  variant_id uuid references public.product_variants (id) on delete cascade,
  quantity int not null check (quantity between 1 and 10),
  updated_at timestamptz not null default now(),
  unique nulls not distinct (user_id, product_id, variant_id)
);

create table public.wishlist_items (
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  product_id text not null references public.products (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, product_id)
);

create index bag_items_product_id_idx on public.bag_items (product_id);
create index bag_items_variant_id_idx on public.bag_items (variant_id);
create index wishlist_items_product_id_idx on public.wishlist_items (product_id);

create trigger bag_items_set_updated_at
  before update on public.bag_items
  for each row execute function public.set_updated_at();

alter table public.bag_items enable row level security;
alter table public.wishlist_items enable row level security;

create policy "Users manage their own bag" on public.bag_items for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "Users manage their own wishlist" on public.wishlist_items for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

revoke all on public.bag_items, public.wishlist_items from anon, authenticated;
grant select, insert, update, delete on public.bag_items to authenticated;
grant select, insert, delete on public.wishlist_items to authenticated;
