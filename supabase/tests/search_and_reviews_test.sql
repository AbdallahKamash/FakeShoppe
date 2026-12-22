-- Product search (8.2) and reviews (8.10, 10.5). Rolls everything back.
begin;
\set QUIET 1

do $$
declare
  ada uuid := gen_random_uuid();
  bob uuid := gen_random_uuid();
  delivered uuid; pending uuid;
  before_count int; n int; prices int[];
begin
  insert into auth.users (id, email, raw_user_meta_data) values
    (ada, 'ada-review@example.com', '{"name":"Ada Lovelace"}'), (bob, 'bob-review@example.com', '{"name":"Bob"}');
  insert into public.orders (user_id, status, subtotal_cents, total_cents) values (ada, 'delivered', 1999, 1999) returning id into delivered;
  insert into public.orders (user_id, status, subtotal_cents, total_cents) values (ada, 'shipped', 1999, 1999) returning id into pending;
  insert into public.order_items (order_id, line, product_id, variant_id, name_snapshot, price_cents, quantity)
    select o, 1, 'item1', (select id from public.product_variants where product_id = 'item1' order by id limit 1), 'Tee', 1999, 1
    from unnest(array[delivered, pending]) o;
  select rating_count into before_count from public.products where id = 'item1';

  -- Search
  perform set_config('role', 'anon', true);
  select count(*) into n from public.search_products('snekers');
  assert n > 0, 'a typo should still find sneakers';
  select count(*) into n from public.search_products('%');
  assert n < 95, 'a percent sign must not match everything';
  assert not exists (select 1 from public.search_products('tee', page_limit => 100) s join public.products p on p.id = s.product_id where p.name = 'Steel Watch'),
    'letters inside a word are no match';
  assert (select count(*) from public.search_products('tees')) > 0, 'a plural finds the singular';
  assert (select p.name from public.search_products('shirt denim') s join public.products p on p.id = s.product_id limit 1) = 'Denim Shirt', 'word order does not matter';
  assert not exists (select 1 from public.search_products('black tee', page_limit => 100) s join public.products p on p.id = s.product_id where p.name = 'Black Chinos'),
    'near misses only when nothing matches';
  perform public.search_products(q) from unnest(array['(', '[a', '\', '*', 'a|b', '.*', '-20%', '_']) q;
  assert (select count(*) from public.search_products('.*')) = 0, 'a pattern is taken as plain text';
  select array_agg(coalesce(pp.sale_price_cents, pp.price_cents) order by s.ord) into prices
  from (select product_id, row_number() over () as ord from public.search_products(sort_by => 'price_low', page_limit => 100)) s
  join public.product_prices pp using (product_id);
  assert prices = (select array_agg(x order by x) from unnest(prices) x), 'price_low must sort by the price paid';
  select count(*) into n from public.search_products(category_names => array['Shoes'], page_limit => 5);
  assert n = 5, 'a page holds page_limit rows';
  select total into n from public.search_products(category_names => array['Shoes'], page_limit => 5) limit 1;
  assert n = 15, 'total counts every match';
  raise notice 'ok: search';

  -- Reviews: private columns, direct writes
  begin
    perform user_id from public.product_reviews limit 1;
    assert false, 'reviewer ids must stay private';
  exception when insufficient_privilege then null; end;
  perform set_config('role', 'authenticated', true);
  perform set_config('request.jwt.claims', json_build_object('sub', ada, 'role', 'authenticated')::text, true);
  begin
    insert into public.product_reviews (product_id, author_name, rating) values ('item1', 'Fake', 5);
    assert false, 'reviews must not be inserted directly';
  exception when insufficient_privilege then null; end;

  perform public.submit_review(delivered, 1, 5, ' Lovely ');
  assert (select author_name from public.product_reviews where body = 'Lovely') = 'Ada', 'only the first name is shown';
  assert (select rating_count from public.products where id = 'item1') = before_count + 1, 'the rating count follows';
  assert (select count(*) from public.my_reviewed_lines()) = 1, 'the line is marked as reviewed';
  begin
    perform public.submit_review(delivered, 1, 4);
    assert false, 'one review per order line';
  exception when unique_violation then null; end;
  begin
    perform public.submit_review(pending, 1, 5);
    assert false, 'only delivered items can be reviewed';
  exception when invalid_parameter_value then assert sqlerrm = 'not_delivered', sqlerrm; end;

  perform set_config('request.jwt.claims', json_build_object('sub', bob, 'role', 'authenticated')::text, true);
  begin
    perform public.submit_review(delivered, 1, 1);
    assert false, 'someone else''s order';
  exception when insufficient_privilege then null; end;
  raise notice 'ok: reviews';
end;
$$;
rollback;
