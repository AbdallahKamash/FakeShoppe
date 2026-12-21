-- 4.7 Catalog tables. Everyone can read the catalog (signed in or not); only
-- the service role (seed, admin) writes it.
--
-- Product ids are the app's existing ids ("item1", ...) so bags and wishlists
-- saved on devices keep pointing at the same products. Prices are integer cents.
-- Sale prices come from promotions (4.9), not from the product row.

create extension if not exists pg_trgm with schema extensions;

create table public.categories (
  slug text primary key check (slug ~ '^[a-z0-9-]+$'),
  name text not null,
  sort int not null default 0,
  image_path text
);

create table public.products (
  id text primary key,
  slug text not null unique check (slug ~ '^[a-z0-9-]+$'),
  name text not null check (length(name) between 1 and 80),
  description text not null default '',
  category_slug text not null references public.categories (slug) on update cascade,
  price_cents int not null check (price_cents > 0),
  currency char(3) not null default 'USD',
  rating numeric(2, 1) check (rating between 0 and 5),
  rating_count int not null default 0 check (rating_count >= 0),
  created_at timestamptz not null default now()
);

create table public.product_images (
  product_id text not null references public.products (id) on delete cascade,
  sort int not null default 0,
  path text not null,
  alt_text text not null default '',
  primary key (product_id, sort)
);

create table public.product_variants (
  id uuid primary key default gen_random_uuid(),
  product_id text not null references public.products (id) on delete cascade,
  size text not null,
  color text not null,
  stock int not null default 0 check (stock >= 0),
  unique (product_id, size, color)
);

create index products_category_slug_idx on public.products (category_slug);
create index products_created_at_idx on public.products (created_at desc);
create index products_name_trgm_idx on public.products using gin (name extensions.gin_trgm_ops);
create index product_variants_product_id_idx on public.product_variants (product_id);

alter table public.categories enable row level security;
alter table public.products enable row level security;
alter table public.product_images enable row level security;
alter table public.product_variants enable row level security;

create policy "Anyone can read categories" on public.categories for select to anon, authenticated using (true);
create policy "Anyone can read products" on public.products for select to anon, authenticated using (true);
create policy "Anyone can read product images" on public.product_images for select to anon, authenticated using (true);
create policy "Anyone can read product variants" on public.product_variants for select to anon, authenticated using (true);

revoke all on public.categories, public.products, public.product_images, public.product_variants from anon, authenticated;
grant select on public.categories, public.products, public.product_images, public.product_variants to anon, authenticated;
