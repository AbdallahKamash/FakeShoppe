-- Notification preferences, own reviews, and that deleting an account removes everything
-- personal (Phase 10). Rolls back.
begin;

do $$
declare
  ada uuid := gen_random_uuid();
  bob uuid := gen_random_uuid();
  placed public.orders;
begin
  insert into auth.users (id, email) values (ada, 'ada-account@example.com'), (bob, 'bob-account@example.com');
  perform set_config('role', 'authenticated', true);
  perform set_config('request.jwt.claims', json_build_object('sub', ada, 'role', 'authenticated')::text, true);

  insert into public.notification_preferences (sale_alerts) values (true);
  assert (select order_updates and sale_alerts and not back_in_stock from public.notification_preferences), 'defaults: order updates only';
  insert into public.addresses (name, line1, city, postcode, country) values ('Ada', '1 Way', 'London', 'N1', 'GB');
  insert into public.wishlist_items (product_id) values ('item2');
  insert into public.bag_items (product_id, variant_id, quantity)
    select product_id, id, 1 from public.product_variants where product_id = 'item1' order by stock desc, id limit 1;
  placed := public.place_order('{"name":"Ada","line1":"1 Way","city":"London","postcode":"N1","country":"GB"}');
  insert into public.bag_items (product_id, variant_id, quantity)
    select product_id, id, 1 from public.product_variants where product_id = 'item1' order by stock desc, id limit 1;
  perform set_config('role', 'postgres', true);
  update public.orders set status = 'delivered' where id = placed.id;
  perform set_config('role', 'authenticated', true);
  perform public.submit_review(placed.id, 1, 4, 'Good');
  assert (select array_agg(body) from public.my_reviews()) = array['Good'], 'own reviews are listed';

  perform set_config('request.jwt.claims', json_build_object('sub', bob, 'role', 'authenticated')::text, true);
  assert (select count(*) from public.notification_preferences) = 0, 'preferences are private';
  assert (select count(*) from public.my_reviews()) = 0, 'and so is who wrote a review';
  raise notice 'ok: preferences and own reviews';

  perform set_config('request.jwt.claims', json_build_object('sub', ada, 'role', 'authenticated')::text, true);
  perform public.delete_user();
  perform set_config('role', 'postgres', true);
  assert not exists (select 1 from auth.users where id = ada), 'the account is gone';
  assert not exists (select 1 from public.profiles where id = ada), 'the profile is gone';
  assert not exists (select 1 from public.addresses where user_id = ada), 'the addresses are gone';
  assert not exists (select 1 from public.bag_items where user_id = ada), 'the bag is gone';
  assert not exists (select 1 from public.wishlist_items where user_id = ada), 'the wishlist is gone';
  assert not exists (select 1 from public.notification_preferences where user_id = ada), 'the preferences are gone';
  assert (select user_id is null and address is null from public.orders where id = placed.id), 'the order stays, without a person';
  assert (select user_id is null and author_name = 'FakeShoppe customer' from public.product_reviews where order_id = placed.id),
    'the review stays, without a name';
  raise notice 'ok: deleting an account';
end;
$$;
rollback;
