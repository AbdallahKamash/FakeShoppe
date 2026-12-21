-- Phase 9 Checkout: saved addresses (9.8), delivery options (9.9), promo codes checked
-- before ordering (9.4), and orders that can't be placed twice (9.11). Also the dated
-- status history for the order page (10.4) and live order updates (10.3).

-- 9.8 Saved addresses, own rows only, at most one default each.
create table public.addresses (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users (id) on delete cascade,
  name text not null check (char_length(trim(name)) between 1 and 100),
  line1 text not null check (char_length(trim(line1)) between 1 and 200),
  line2 text check (char_length(line2) <= 200),
  city text not null check (char_length(trim(city)) between 1 and 100),
  postcode text not null check (char_length(trim(postcode)) between 1 and 20),
  country text not null check (country ~ '^[A-Z]{2}$'),
  is_default boolean not null default false,
  created_at timestamptz not null default now()
);
create index addresses_user_id_idx on public.addresses (user_id);
create unique index addresses_one_default_idx on public.addresses (user_id) where is_default;

alter table public.addresses enable row level security;
create policy "Users manage their own addresses" on public.addresses for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
revoke all on public.addresses from anon, authenticated;
grant select, insert, update, delete on public.addresses to authenticated;

-- Making one address the default clears the old one; the first address is the default.
create or replace function public.keep_one_default_address()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' and not exists (select 1 from public.addresses where user_id = new.user_id) then
    new.is_default := true;
  end if;
  if new.is_default then
    update public.addresses set is_default = false
    where user_id = new.user_id and id <> new.id and is_default;
  end if;
  return new;
end;
$$;
revoke execute on function public.keep_one_default_address() from public, anon, authenticated;
create trigger addresses_keep_one_default before insert or update of is_default on public.addresses
for each row execute function public.keep_one_default_address();

-- 9.4 Codes can end, and can be checked before ordering.
alter table public.promo_codes add column expires_at timestamptz;

-- SECURITY DEFINER, deliberately: clients can't list promo_codes, only ask about one.
create or replace function public.check_promo_code(code text)
returns int
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  found_code public.promo_codes;
begin
  select * into found_code from public.promo_codes pc where pc.code = upper(trim(check_promo_code.code)) and pc.active;
  if found_code.code is null then
    raise exception 'invalid_promo_code' using errcode = '22023';
  end if;
  if found_code.expires_at <= now() then
    raise exception 'expired_promo_code' using errcode = '22023';
  end if;
  return found_code.percent_off;
end;
$$;
revoke execute on function public.check_promo_code(text) from public;
grant execute on function public.check_promo_code(text) to anon, authenticated;

-- 9.9 What each delivery option costs. The app's DeliveryOption shows the same numbers.
create or replace function public.delivery_cost_cents(delivery text, spent_cents int)
returns int
language sql
immutable
set search_path = ''
as $$
  select case delivery
    when 'standard' then case when spent_cents >= 7500 then 0 else 599 end
    when 'express' then 1499
    when 'pickup' then 0
  end;
$$;
revoke execute on function public.delivery_cost_cents(text, int) from public, anon, authenticated;

alter table public.orders
  add column delivery text not null default 'standard' check (delivery in ('standard', 'express', 'pickup')),
  add column payment_label text check (char_length(payment_label) <= 60),
  add column idempotency_key uuid;
create unique index orders_idempotency_key_idx on public.orders (user_id, idempotency_key);

-- 10.4 When an order reached each status.
create table public.order_events (
  order_id uuid not null references public.orders (id) on delete cascade,
  status public.order_status not null,
  happened_at timestamptz not null default now(),
  primary key (order_id, status)
);
alter table public.order_events enable row level security;
create policy "Users read their own order events" on public.order_events for select to authenticated
  using (exists (select 1 from public.orders o where o.id = order_id and o.user_id = (select auth.uid())));
revoke all on public.order_events from anon, authenticated;
grant select on public.order_events to authenticated;

insert into public.order_events (order_id, status, happened_at)
select id, 'placed', placed_at from public.orders
union all
select id, status, status_changed_at from public.orders where status <> 'placed';

create or replace function public.record_order_event()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.order_events (order_id, status, happened_at)
  values (new.id, new.status, case when tg_op = 'INSERT' then new.placed_at else new.status_changed_at end)
  on conflict do nothing;
  return null;
end;
$$;
revoke execute on function public.record_order_event() from public, anon, authenticated;
create trigger orders_record_event after insert or update of status on public.orders
for each row execute function public.record_order_event();

-- 9.11 place_order, with a delivery option, the total the shopper saw, and a key that
-- makes a repeated request (a retry after a lost connection, a double tap) return the
-- first order instead of placing another. SECURITY DEFINER for the reasons given in
-- 20261221120200_place_order.sql.
drop function public.place_order(jsonb, text);

create function public.place_order(
  address jsonb,
  promo_code text default null,
  delivery text default 'standard',
  payment_label text default null,
  expected_total_cents int default null,
  idempotency_key uuid default null
)
returns public.orders
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := auth.uid();
  line record;
  line_no int := 0;
  subtotal int := 0;
  discount int := 0;
  shipping int;
  percent int;
  normalized_code text := nullif(upper(trim(place_order.promo_code)), '');
  new_order public.orders;
begin
  if uid is null then
    raise exception 'not_signed_in' using errcode = '28000';
  end if;

  -- One order at a time per shopper, so two requests with the same key can't both pass.
  perform pg_advisory_xact_lock(hashtextextended(uid::text, 0));
  if place_order.idempotency_key is not null then
    select * into new_order from public.orders o
    where o.user_id = uid and o.idempotency_key = place_order.idempotency_key;
    if found then
      return new_order;
    end if;
  end if;

  if public.delivery_cost_cents(place_order.delivery, 0) is null then
    raise exception 'invalid_delivery' using errcode = '22023';
  end if;

  if place_order.address is null
     or jsonb_typeof(place_order.address) <> 'object'
     or coalesce(trim(place_order.address ->> 'name'), '') = ''
     or coalesce(trim(place_order.address ->> 'line1'), '') = ''
     or coalesce(trim(place_order.address ->> 'city'), '') = ''
     or coalesce(trim(place_order.address ->> 'postcode'), '') = ''
     or coalesce(trim(place_order.address ->> 'country'), '') = '' then
    raise exception 'invalid_address' using errcode = '22023';
  end if;

  if not exists (select 1 from public.bag_items where user_id = uid) then
    raise exception 'empty_bag' using errcode = '22023';
  end if;

  if normalized_code is not null then
    percent := public.check_promo_code(normalized_code);
  end if;

  insert into public.orders (user_id, subtotal_cents, shipping_cents, discount_cents, total_cents,
                             promo_code, address, delivery, payment_label, idempotency_key)
  values (uid, 0, 0, 0, 0, normalized_code, place_order.address, place_order.delivery,
          place_order.payment_label, place_order.idempotency_key)
  returning * into new_order;

  for line in
    select b.product_id, b.variant_id, b.quantity, p.name,
           coalesce(pp.sale_price_cents, pp.price_cents) as unit_cents,
           v.size, v.color, v.stock
    from public.bag_items b
    join public.products p on p.id = b.product_id
    join public.product_prices pp on pp.product_id = b.product_id
    left join public.product_variants v on v.id = b.variant_id
    where b.user_id = uid
    -- Always the same order, so two orders for the same sizes can't deadlock.
    order by b.variant_id, b.id
    for update of b
  loop
    if line.variant_id is not null then
      update public.product_variants
      set stock = stock - line.quantity
      where id = line.variant_id and stock >= line.quantity;
      if not found then
        raise exception 'out_of_stock: %', line.product_id using errcode = '22023';
      end if;
    end if;

    line_no := line_no + 1;
    subtotal := subtotal + line.unit_cents * line.quantity;
    insert into public.order_items (order_id, line, product_id, variant_id, name_snapshot, size, color, price_cents, quantity)
    values (new_order.id, line_no, line.product_id, line.variant_id, line.name, line.size, line.color,
            line.unit_cents, line.quantity);
  end loop;

  discount := coalesce(round(subtotal * percent / 100.0)::int, 0);
  shipping := public.delivery_cost_cents(place_order.delivery, subtotal - discount);

  -- Never charge more, or less, than the shopper was shown: a sale that ended meanwhile
  -- is reported, and the order rolled back.
  if place_order.expected_total_cents is not null
     and place_order.expected_total_cents <> subtotal - discount + shipping then
    raise exception 'price_changed: %', subtotal - discount + shipping using errcode = '22023';
  end if;

  update public.orders
  set subtotal_cents = subtotal,
      discount_cents = discount,
      shipping_cents = shipping,
      total_cents = subtotal - discount + shipping
  where id = new_order.id
  returning * into new_order;

  delete from public.bag_items where user_id = uid;
  return new_order;
end;
$$;

revoke execute on function public.place_order(jsonb, text, text, text, int, uuid) from public, anon;
grant execute on function public.place_order(jsonb, text, text, text, int, uuid) to authenticated;

-- 10.3 Order changes reach the app live. Row level security applies to what is sent.
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
     and not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime'
                     and schemaname = 'public' and tablename = 'orders') then
    alter publication supabase_realtime add table public.orders;
  end if;
end;
$$;

-- A deleted account's reviews stay, without the name.
create or replace function public.anonymise_reviews()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if old.user_id is not null and new.user_id is null then
    new.author_name := 'FakeShoppe customer';
  end if;
  return new;
end;
$$;
revoke execute on function public.anonymise_reviews() from public, anon, authenticated;
create trigger product_reviews_anonymise before update of user_id on public.product_reviews
for each row execute function public.anonymise_reviews();
