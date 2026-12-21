-- 4.11 Orders. A user can read their own orders; nobody writes them directly.
-- place_order() (4.12) is the only way an order is created, so prices always
-- come from the catalog, never from the client.
--
-- Orders outlive the account that placed them: deleting the account clears
-- user_id and the address (4.14), keeping the anonymous totals.

create type public.order_status as enum
  ('placed', 'packed', 'shipped', 'out_for_delivery', 'delivered', 'cancelled');

create sequence public.order_number_seq start 10001;

create table public.orders (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users (id) on delete set null,
  number text not null unique default 'FS-' || nextval('public.order_number_seq'),
  status public.order_status not null default 'placed',
  subtotal_cents int not null check (subtotal_cents >= 0),
  shipping_cents int not null default 0 check (shipping_cents >= 0),
  discount_cents int not null default 0 check (discount_cents >= 0),
  total_cents int not null check (total_cents >= 0),
  promo_code text,
  address jsonb,
  placed_at timestamptz not null default now(),
  status_changed_at timestamptz not null default now(),
  check (total_cents = subtotal_cents + shipping_cents - discount_cents)
);

create table public.order_items (
  order_id uuid not null references public.orders (id) on delete cascade,
  line int not null,
  product_id text references public.products (id) on delete set null,
  variant_id uuid references public.product_variants (id) on delete set null,
  name_snapshot text not null,
  size text,
  color text,
  price_cents int not null check (price_cents >= 0),
  quantity int not null check (quantity > 0),
  primary key (order_id, line)
);

create index orders_user_id_placed_at_idx on public.orders (user_id, placed_at desc);
create index order_items_product_id_idx on public.order_items (product_id);
create index order_items_variant_id_idx on public.order_items (variant_id);

alter table public.orders enable row level security;
alter table public.order_items enable row level security;

create policy "Users read their own orders" on public.orders for select to authenticated
  using ((select auth.uid()) = user_id);

create policy "Users read their own order items" on public.order_items for select to authenticated
  using (exists (select 1 from public.orders o where o.id = order_id and o.user_id = (select auth.uid())));

revoke all on public.orders, public.order_items from anon, authenticated;
grant select on public.orders, public.order_items to authenticated;

-- Promo codes are checked only inside place_order(); clients can't list them.
create table public.promo_codes (
  code text primary key check (code = upper(code)),
  percent_off int not null check (percent_off between 1 and 90),
  active boolean not null default true
);
alter table public.promo_codes enable row level security;
revoke all on public.promo_codes from anon, authenticated;
