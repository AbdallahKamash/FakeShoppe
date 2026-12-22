-- Addresses, promo codes, delivery and placing an order once (Phase 9). Rolls back.
begin;

do $$
declare
  ada uuid := gen_random_uuid();
  bob uuid := gen_random_uuid();
  home uuid; work uuid; key uuid := gen_random_uuid();
  a jsonb := '{"name":"Ada","line1":"1 Way","city":"London","postcode":"N1","country":"GB"}';
  first public.orders; second public.orders; item int; c record;
begin
  insert into auth.users (id, email) values (ada, 'ada-checkout@example.com'), (bob, 'bob-checkout@example.com');
  insert into public.promo_codes (code, percent_off, expires_at) values ('OLD20', 20, now() - interval '1 day');
  delete from public.promotion_products where product_id = 'item1';
  select price_cents into item from public.products where id = 'item1';
  perform set_config('role', 'authenticated', true);
  perform set_config('request.jwt.claims', json_build_object('sub', ada, 'role', 'authenticated')::text, true);

  -- Addresses
  insert into public.addresses (name, line1, city, postcode, country) values ('Ada', '1 Way', 'London', 'N1', 'GB') returning id into home;
  insert into public.addresses (name, line1, city, postcode, country, is_default) values ('Ada', '2 Way', 'London', 'N2', 'GB', true) returning id into work;
  assert (select array_agg(id) from public.addresses where is_default) = array[work], 'the newest default is the only one';
  perform set_config('request.jwt.claims', json_build_object('sub', bob, 'role', 'authenticated')::text, true);
  assert (select count(*) from public.addresses) = 0, 'addresses are private';
  begin
    insert into public.addresses (user_id, name, line1, city, postcode, country) values (ada, 'B', '1', 'L', 'N1', 'GB');
    assert false, 'no writing into someone else''s addresses';
  exception when insufficient_privilege then null; end;
  perform set_config('request.jwt.claims', json_build_object('sub', ada, 'role', 'authenticated')::text, true);
  raise notice 'ok: addresses';

  -- Promo codes
  assert public.check_promo_code(' welcome10 ') = 10, 'the demo code works';
  begin perform public.check_promo_code('OLD20'); assert false, 'expired';
  exception when invalid_parameter_value then assert sqlerrm = 'expired_promo_code', sqlerrm; end;
  begin perform public.check_promo_code('NOPE'); assert false, 'unknown';
  exception when invalid_parameter_value then assert sqlerrm = 'invalid_promo_code', sqlerrm; end;
  raise notice 'ok: promo codes';

  -- The price the shopper saw
  insert into public.bag_items (product_id, variant_id, quantity)
    select product_id, id, 1 from public.product_variants where product_id = 'item1' order by stock desc, id limit 1;
  begin
    perform public.place_order(a, expected_total_cents => item);
    assert false, 'a different total must be refused';
  exception when invalid_parameter_value then assert sqlerrm = 'price_changed: ' || item + 599, sqlerrm; end;
  assert (select count(*) from public.bag_items) = 1, 'and the bag is kept';

  -- Placing twice
  first := public.place_order(a, delivery => 'express', payment_label => 'Demo card 4242', idempotency_key => key);
  assert first.shipping_cents = 1499 and first.delivery = 'express', 'express costs $14.99';
  insert into public.bag_items (product_id, variant_id, quantity)
    select product_id, id, 1 from public.product_variants where product_id = 'item1' order by stock desc, id limit 1;
  second := public.place_order(a, idempotency_key => key);
  assert second.id = first.id, 'the same key returns the same order';
  assert (select count(*) from public.orders) = 1, 'and places nothing new';
  assert (select count(*) from public.bag_items) = 1, 'and leaves the new bag alone';
  assert (select array_agg(status) from public.order_events where order_id = first.id) = array['placed']::public.order_status[], 'the history starts';
  raise notice 'ok: placing once';

  -- The same totals the app computes (FakeShoppeTests/OrderTotalsTests.swift, serverCases).
  perform set_config('role', 'postgres', true);
  for c in select * from (values
      (1999, 1, null, 'standard', 1999, 0, 599), (7500, 1, null, 'standard', 7500, 0, 0),
      (8000, 1, 'WELCOME10', 'standard', 8000, 800, 599), (8333, 1, 'WELCOME10', 'standard', 8333, 833, 0),
      (1005, 1, 'WELCOME10', 'pickup', 1005, 101, 0), (4500, 3, 'WELCOME10', 'express', 13500, 1350, 1499)
    ) v(price, quantity, code, delivery, subtotal, discount, shipping)
  loop
    update public.products set price_cents = c.price where id = 'item1';
    delete from public.bag_items where user_id = ada;
    insert into public.bag_items (user_id, product_id, variant_id, quantity)
      select ada, product_id, id, c.quantity from public.product_variants where product_id = 'item1' order by stock desc, id limit 1;
    first := public.place_order(a, c.code, c.delivery);
    assert (first.subtotal_cents, first.discount_cents, first.shipping_cents) = (c.subtotal, c.discount, c.shipping),
      format('totals for %s x%s %s %s: %s', c.price, c.quantity, c.code, c.delivery, row_to_json(first));
  end loop;
  raise notice 'ok: totals match the app''s';
end;
$$;
rollback;
