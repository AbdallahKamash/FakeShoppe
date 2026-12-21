-- 4.9 Merchandising: the shop's sections come from data instead of fixed
-- slices of the product list.
--   * collections drive the banner carousel and the "New In", "Trending",
--     "Most Popular" and "Picked for You" rails
--   * promotions back the flash sale, with a real end time for the countdown
-- Readable by everyone; written only by the service role.

create table public.collections (
  slug text primary key check (slug ~ '^[a-z0-9-]+$'),
  title text not null,
  subtitle text not null default '',
  hero_image_path text,
  sort int not null default 0
);

create table public.collection_products (
  collection_slug text not null references public.collections (slug) on delete cascade on update cascade,
  product_id text not null references public.products (id) on delete cascade,
  sort int not null default 0,
  primary key (collection_slug, product_id)
);

create table public.promotions (
  slug text primary key check (slug ~ '^[a-z0-9-]+$'),
  title text not null,
  discount_percent int not null check (discount_percent between 1 and 90),
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  check (ends_at > starts_at)
);

create table public.promotion_products (
  promotion_slug text not null references public.promotions (slug) on delete cascade on update cascade,
  product_id text not null references public.products (id) on delete cascade,
  primary key (promotion_slug, product_id)
);

create index collection_products_product_id_idx on public.collection_products (product_id);
create index promotion_products_product_id_idx on public.promotion_products (product_id);

alter table public.collections enable row level security;
alter table public.collection_products enable row level security;
alter table public.promotions enable row level security;
alter table public.promotion_products enable row level security;

create policy "Anyone can read collections" on public.collections for select to anon, authenticated using (true);
create policy "Anyone can read collection products" on public.collection_products for select to anon, authenticated using (true);
create policy "Anyone can read promotions" on public.promotions for select to anon, authenticated using (true);
create policy "Anyone can read promotion products" on public.promotion_products for select to anon, authenticated using (true);

revoke all on public.collections, public.collection_products, public.promotions, public.promotion_products from anon, authenticated;
grant select on public.collections, public.collection_products, public.promotions, public.promotion_products to anon, authenticated;

-- What a product costs right now: the best running promotion's price, else the list price.
-- security_invoker so the caller's own access rules apply.
create view public.product_prices with (security_invoker = true) as
select p.id as product_id,
       p.price_cents,
       min(round(p.price_cents * (100 - pr.discount_percent) / 100.0)::int) as sale_price_cents,
       min(pr.ends_at) as sale_ends_at
from public.products p
left join public.promotion_products pp on pp.product_id = p.id
left join public.promotions pr on pr.slug = pp.promotion_slug and now() between pr.starts_at and pr.ends_at
group by p.id, p.price_cents;

grant select on public.product_prices to anon, authenticated;
