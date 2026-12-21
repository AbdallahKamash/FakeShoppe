-- 4.12 Placing an order happens on the server, in one transaction:
--   1. lock the caller's bag
--   2. price every line from the catalog (sale prices included); the client
--      never sends a price, so tampering with one changes nothing
--   3. check and take stock for lines with a size/color
--   4. apply the promo code, if it's real and active
--   5. add shipping ($5.99, free from $75 after discounts)
--   6. write the order and its lines, then empty the bag
-- Any problem raises an error with a stable code in the message, and nothing
-- is written.
--
-- SECURITY DEFINER, deliberately (the advisor flags it): clients have no insert
-- rights on orders, so they can't write an order with their own prices. This
-- function is the only way in. It acts only for auth.uid(), takes no user id or
-- prices as arguments, and uses an empty search_path with qualified names.

insert into public.promo_codes (code, percent_off) values ('WELCOME10', 10)
on conflict (code) do nothing;

create or replace function public.place_order(address jsonb, promo_code text default null)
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
  normalized_code text := nullif(upper(trim(promo_code)), '');
  new_order public.orders;
begin
  if uid is null then
    raise exception 'not_signed_in' using errcode = '28000';
  end if;

  if address is null
     or jsonb_typeof(address) <> 'object'
     or coalesce(trim(address ->> 'name'), '') = ''
     or coalesce(trim(address ->> 'line1'), '') = ''
     or coalesce(trim(address ->> 'city'), '') = ''
     or coalesce(trim(address ->> 'postcode'), '') = ''
     or coalesce(trim(address ->> 'country'), '') = '' then
    raise exception 'invalid_address' using errcode = '22023';
  end if;

  if not exists (select 1 from public.bag_items where user_id = uid) then
    raise exception 'empty_bag' using errcode = '22023';
  end if;

  if normalized_code is not null then
    select pc.percent_off into percent from public.promo_codes pc where pc.code = normalized_code and pc.active;
    if percent is null then
      raise exception 'invalid_promo_code' using errcode = '22023';
    end if;
  end if;

  insert into public.orders (user_id, subtotal_cents, shipping_cents, discount_cents, total_cents, promo_code, address)
  values (uid, 0, 0, 0, 0, normalized_code, address)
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
    order by b.updated_at, b.id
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
  shipping := case when subtotal - discount >= 7500 then 0 else 599 end;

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

revoke execute on function public.place_order(jsonb, text) from public, anon;
grant execute on function public.place_order(jsonb, text) to authenticated;
