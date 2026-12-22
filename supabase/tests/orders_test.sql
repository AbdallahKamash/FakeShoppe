-- Checks for the bag, wishlist, orders, place_order, order progression and
-- delete_user (4.10–4.14).
--   ./scripts/test-database.sh
begin;

create function pg_temp.check(ok boolean, what text) returns void language plpgsql as $$
begin
  if ok is not true then raise exception 'FAIL: %', what; end if;
  raise notice 'ok: %', what;
end $$;

create function pg_temp.as_user(uid text) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', uid, 'role', 'authenticated')::text, true);
  set local role authenticated;
$$;

-- The error a statement raises as this user, or null if it succeeds.
create function pg_temp.error_as(uid text, statement text) returns text language plpgsql as $$
begin
  perform pg_temp.as_user(uid);
  execute statement;
  reset role;
  return null;
exception when others then
  reset role;
  return sqlerrm;
end $$;

insert into auth.users (id, instance_id, aud, role, email, raw_user_meta_data, created_at, updated_at) values
  ('11111111-1111-1111-1111-111111111111', '00000000-0000-0000-0000-000000000000', 'authenticated',
   'authenticated', 'ada@example.com', '{"name":"Ada"}', now(), now()),
  ('22222222-2222-2222-2222-222222222222', '00000000-0000-0000-0000-000000000000', 'authenticated',
   'authenticated', 'bob@example.com', '{"name":"Bob"}', now(), now());

create temp table addr as select '{"name":"Ada Lovelace","line1":"1 Analytical Way","city":"London","postcode":"N1 1AA","country":"GB"}'::jsonb as a;
grant select on addr to authenticated;

-- Bag and wishlist: own rows only
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
insert into public.bag_items (product_id, variant_id, quantity)
    select product_id, id, 2 from public.product_variants where product_id = 'item1' order by stock desc, id limit 1;                         -- $19.99, not on sale
insert into public.bag_items (product_id, variant_id, quantity)
  select 'item23', id, 1 from public.product_variants where product_id = 'item23' and stock >= 1 limit 1;  -- leather boots
insert into public.wishlist_items (product_id) values ('item2');
reset role;

select pg_temp.as_user('22222222-2222-2222-2222-222222222222');
select pg_temp.check((select count(*) = 0 from public.bag_items), 'a user cannot see someone else''s bag');
select pg_temp.check((select count(*) = 0 from public.wishlist_items), 'a user cannot see someone else''s wishlist');
reset role;
select pg_temp.check(pg_temp.error_as('22222222-2222-2222-2222-222222222222',
  $$insert into public.bag_items (user_id, product_id, quantity) values ('11111111-1111-1111-1111-111111111111', 'item3', 1)$$) is not null,
  'a user cannot add to someone else''s bag');
select pg_temp.check(pg_temp.error_as('11111111-1111-1111-1111-111111111111',
  $$insert into public.bag_items (product_id, quantity) values ('item4', 11)$$) is not null,
  'a bag line is capped at 10');
select pg_temp.check(pg_temp.error_as('11111111-1111-1111-1111-111111111111',
  $$insert into public.bag_items (product_id, variant_id, quantity) select product_id, variant_id, 1 from public.bag_items where product_id = 'item1'$$) is not null,
  'the same product and size can''t be added as two lines');

-- Orders can't be written directly
select pg_temp.check(pg_temp.error_as('11111111-1111-1111-1111-111111111111',
  $$insert into public.orders (user_id, subtotal_cents, total_cents) values (auth.uid(), 1, 1)$$) is not null,
  'a user cannot write an order directly (only place_order can)');
select pg_temp.check(pg_temp.error_as('11111111-1111-1111-1111-111111111111',
  $$select public.advance_demo_orders()$$) is not null, 'a user cannot move orders along');

-- place_order guards
select pg_temp.check(pg_temp.error_as('11111111-1111-1111-1111-111111111111',
  $$select public.place_order('{"name":"Ada"}'::jsonb)$$) like 'invalid_address%', 'an incomplete address is refused');
select pg_temp.check(pg_temp.error_as('11111111-1111-1111-1111-111111111111',
  $$select public.place_order((select a from addr), 'NOPE')$$) like 'invalid_promo_code%', 'an unknown promo code is refused');
select pg_temp.check(pg_temp.error_as('22222222-2222-2222-2222-222222222222',
  $$select public.place_order((select a from addr))$$) like 'empty_bag%', 'an empty bag can''t be ordered');
select pg_temp.check((select count(*) = 2 from public.bag_items where user_id = '11111111-1111-1111-1111-111111111111'),
  'a refused order leaves the bag alone');

-- A sold-out size stops the whole order
create temp table boots as
  select v.id, v.stock from public.product_variants v
  join public.bag_items b on b.variant_id = v.id
  where b.user_id = '11111111-1111-1111-1111-111111111111' and b.product_id = 'item23';
update public.product_variants set stock = 0 where id = (select id from boots);
select pg_temp.check(pg_temp.error_as('11111111-1111-1111-1111-111111111111',
  $$select public.place_order((select a from addr))$$) like 'out_of_stock%', 'a sold-out size stops the order');
select pg_temp.check((select count(*) = 0 from public.orders), 'and nothing is written');
update public.product_variants set stock = (select stock from boots) where id = (select id from boots);

-- A real order, priced by the server
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
create temp table placed as select * from public.place_order((select a from addr), ' welcome10 ');
reset role;
create temp table expected as select 2 * (select price_cents from public.products where id = 'item1')
  + (select price_cents from public.products where id = 'item23') as subtotal;
select pg_temp.check((select subtotal_cents = (select subtotal from expected) from placed), 'the subtotal comes from catalog prices');
select pg_temp.check((select discount_cents = round((select subtotal from expected) * 0.10) from placed), 'WELCOME10 takes 10% off');
select pg_temp.check((select shipping_cents = 0 from placed), 'shipping is free over $75');
select pg_temp.check((select total_cents = subtotal_cents - discount_cents + shipping_cents and number like 'FS-%' from placed),
  'the total adds up and the order gets a number');
select pg_temp.check((select count(*) = 2 from public.order_items where order_id = (select id from placed)), 'both lines are recorded');
select pg_temp.check((select stock = (select stock from boots) - 1 from public.product_variants where id = (select id from boots)),
  'the boots'' stock went down by one');
select pg_temp.check((select count(*) = 0 from public.bag_items where user_id = '11111111-1111-1111-1111-111111111111'),
  'the bag is empty afterwards');

-- Sale prices and shipping under $75
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
insert into public.bag_items (product_id, variant_id, quantity)
  select v.product_id, v.id, 1 from public.promotion_products p join public.product_variants v using (product_id)
  where p.promotion_slug = 'flash-sale' and v.stock >= 1 order by v.product_id, v.id limit 1;
create temp table sale_order as select * from public.place_order((select a from addr));
reset role;
select pg_temp.check((select o.subtotal_cents = pp.sale_price_cents and pp.sale_price_cents < pp.price_cents
                      from sale_order o, public.order_items i, public.product_prices pp
                      where i.order_id = o.id and pp.product_id = i.product_id), 'a flash-sale item is charged its sale price');
select pg_temp.check((select shipping_cents = 599 from sale_order), 'shipping is $5.99 under $75');

-- Reading orders
select pg_temp.as_user('22222222-2222-2222-2222-222222222222');
select pg_temp.check((select count(*) = 0 from public.orders), 'a user cannot see someone else''s orders');
reset role;
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
select pg_temp.check((select count(*) = 2 from public.orders), 'a user sees their own orders');
select pg_temp.check((select count(*) = 3 from public.order_items), 'and their lines');
reset role;

-- Progression
update public.orders set placed_at = now() - interval '6 minutes' where id = (select id from placed);
select pg_temp.check((select public.advance_demo_orders() = 1), 'one order is due to move');
select pg_temp.check((select status = 'shipped' from public.orders where id = (select id from placed)),
  'after 6 minutes an order is shipped');
update public.orders set placed_at = now() - interval '20 minutes' where id = (select id from placed);
select public.advance_demo_orders();
select pg_temp.check((select status = 'delivered' from public.orders where id = (select id from placed)),
  'after 15 minutes it is delivered');
select pg_temp.check((select count(*) = 1 from cron.job where jobname = 'advance-demo-orders'), 'the job runs every minute');

-- Deleting the account
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
insert into public.bag_items (product_id, variant_id, quantity)
    select product_id, id, 1 from public.product_variants where product_id = 'item5' order by stock desc, id limit 1;
select public.delete_user();
reset role;
select pg_temp.check((select count(*) = 0 from public.profiles where id = '11111111-1111-1111-1111-111111111111'), 'the profile is gone');
select pg_temp.check((select count(*) = 0 from public.bag_items where user_id = '11111111-1111-1111-1111-111111111111'), 'the bag is gone');
select pg_temp.check((select count(*) = 0 from public.wishlist_items where user_id = '11111111-1111-1111-1111-111111111111'), 'the wishlist is gone');
select pg_temp.check((select count(*) = 2 and bool_and(user_id is null and address is null) from public.orders),
  'orders are kept, without the user or their address');

rollback;
