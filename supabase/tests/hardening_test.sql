-- The attacks found in the security review (12.14). Rolls back.
begin;
do $$
declare
  eve uuid := gen_random_uuid();
  address jsonb := '{"name":"Eve","line1":"1 Way","city":"London","postcode":"N1","country":"GB"}';
begin
  insert into auth.users (id, email) values (eve, 'eve@example.com');
  update public.product_variants set stock = 1000 where product_id = 'item1';
  perform set_config('role', 'authenticated', true);
  perform set_config('request.jwt.claims', json_build_object('sub', eve, 'role', 'authenticated')::text, true);

  begin
    insert into public.bag_items (product_id, variant_id, quantity)
      select 'item1', id, 1 from public.product_variants where product_id = 'item12' limit 1;
    assert false, 'a cheap product with another one''s variant';
  exception when foreign_key_violation then null; end;

  insert into public.bag_items (product_id, quantity) values ('item1', 1);
  begin
    perform public.place_order(address); assert false, 'ordering without a size skips the stock check';
  exception when sqlstate '22023' then assert sqlerrm = 'out_of_stock: item1', sqlerrm; end;
  delete from public.bag_items;
  raise notice 'ok: sizes belong to their product and are required';

  for i in 1..10 loop
    insert into public.bag_items (product_id, variant_id, quantity)
      select product_id, id, 1 from public.product_variants where product_id = 'item1' order by id limit 1;
    perform public.place_order(address);
  end loop;
  insert into public.bag_items (product_id, variant_id, quantity)
    select product_id, id, 1 from public.product_variants where product_id = 'item1' order by id limit 1;
  begin
    perform public.place_order(address); assert false, 'an eleventh order in an hour';
  exception when sqlstate '22023' then assert sqlerrm = 'too_many_orders', sqlerrm; end;
  raise notice 'ok: ten orders an hour';

  begin
    insert into storage.objects (bucket_id, name) values ('avatars', eve || '/more.jpg'); assert false, 'a second file';
  exception when insufficient_privilege then null; end;
  insert into storage.objects (bucket_id, name) values ('avatars', eve || '/avatar.jpg');
  raise notice 'ok: one photo each';

  for i in 1..12 loop perform public.register_device(lpad(to_hex(i), 64, '0')); end loop;
  perform set_config('role', 'postgres', true);
  assert (select count(*) from public.device_tokens where user_id = eve) = 10, 'ten phones each';
  insert into public.shop_events (id, name, visit) overriding system value values (900000000, 'view_product', eve), (900020000, 'view_product', eve);
  insert into public.shop_events (name, visit) values ('add_to_bag', eve);
  assert not exists (select 1 from public.shop_events where name = 'add_to_bag' and visit = eve), 'a flood of events is dropped';
  raise notice 'ok: phones and events are capped';
end;
$$;
rollback;
