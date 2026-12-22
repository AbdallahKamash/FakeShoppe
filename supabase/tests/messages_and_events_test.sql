-- Order messages, device tokens and anonymous events (Phase 11). Rolls back.
begin;
do $$
declare
  ada uuid := gen_random_uuid();
  bob uuid := gen_random_uuid();
  phone text := repeat('ab', 32);
  placed public.orders;
  message record;
begin
  insert into auth.users (id, email) values (ada, 'ada-messages@example.com'), (bob, 'bob-messages@example.com');
  delete from public.order_messages;
  perform set_config('role', 'authenticated', true);
  perform set_config('request.jwt.claims', json_build_object('sub', ada, 'role', 'authenticated')::text, true);
  perform public.register_device(phone, true);
  insert into public.bag_items (product_id, variant_id, quantity)
    select product_id, id, 2 from public.product_variants where product_id = 'item1' order by stock desc, id limit 1;
  placed := public.place_order('{"name":"Ada","line1":"1 Way","city":"London","postcode":"N1","country":"GB"}');
  begin
    perform count(*) from public.device_tokens; assert false, 'tokens must not be readable';
  exception when insufficient_privilege then null; end;
  begin
    perform public.claim_order_messages(); assert false, 'users must not claim messages';
  exception when insufficient_privilege then null; end;
  perform set_config('role', 'postgres', true);
  assert (select array_agg(channel) from public.order_messages) = array['email'], 'a new order queues its receipt only';

  select * into message from public.claim_order_messages();
  assert message.email = 'ada-messages@example.com' and message.total_cents = placed.total_cents, 'the receipt has the right person and total';
  assert message.items->0->>'quantity' = '2', 'and the items';
  assert not exists (select 1 from public.claim_order_messages()), 'a claimed message is not handed out twice';
  update public.order_messages set claimed_at = now() - interval '6 minutes';
  assert exists (select 1 from public.claim_order_messages()), 'a lapsed claim is handed out again';
  perform public.finish_order_message(placed.id, 'placed', 'email');
  update public.order_messages set claimed_at = now() - interval '6 minutes';
  assert not exists (select 1 from public.claim_order_messages()), 'a sent message never is';

  update public.orders set status = 'packed' where id = placed.id;
  assert (select array_agg(channel) from public.order_messages where status = 'packed') = array['push'], 'packed is a push, not an email';
  insert into public.notification_preferences (user_id, order_updates) values (ada, false);
  update public.orders set status = 'shipped' where id = placed.id;
  assert (select array_agg(channel) from public.order_messages where status = 'shipped') = array['email'], 'no push once turned off';
  raise notice 'ok: order messages';

  perform set_config('role', 'authenticated', true);
  perform set_config('request.jwt.claims', json_build_object('sub', bob, 'role', 'authenticated')::text, true);
  perform public.register_device(phone, true);
  perform set_config('role', 'postgres', true);
  assert (select user_id from public.device_tokens where token = phone) = bob, 'a phone belongs to who signed in last';
  perform set_config('role', 'authenticated', true);
  perform set_config('request.jwt.claims', json_build_object('sub', ada, 'role', 'authenticated')::text, true);
  perform public.unregister_device(phone);
  perform set_config('role', 'postgres', true);
  assert exists (select 1 from public.device_tokens where token = phone), 'nobody unregisters someone else''s phone';
  perform set_config('role', 'authenticated', true);
  perform set_config('request.jwt.claims', json_build_object('sub', bob, 'role', 'authenticated')::text, true);
  perform public.delete_user();
  perform set_config('role', 'postgres', true);
  assert not exists (select 1 from public.device_tokens where token = phone), 'deleting the account forgets the phone';
  raise notice 'ok: device tokens';

  delete from public.shop_events;
  perform set_config('role', 'anon', true);
  insert into public.shop_events (name, visit) values ('view_product', ada), ('view_product', ada);
  begin
    insert into public.shop_events (name, visit) values ('typed_something', ada); assert false, 'only known events';
  exception when check_violation then null; end;
  begin
    perform count(*) from public.shop_events; assert false, 'events must not be readable';
  exception when insufficient_privilege then null; end;
  perform set_config('role', 'postgres', true);
  assert (select viewed_a_product = 1 and ordered = 0 from public.shop_funnel), 'the funnel counts visits, not taps';
  raise notice 'ok: events';
end;
$$;
rollback;
