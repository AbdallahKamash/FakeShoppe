-- 12.14 Security review. Constraints and triggers rather than new copies of place_order(), so
-- they hold whichever version of it runs.

-- A bag line's size and colour must belong to its product: a cheap product with an expensive
-- one's variant was charged the cheap price and took the other's stock.
alter table public.product_variants add constraint product_variants_product_id_id_key unique (product_id, id);
delete from public.bag_items b
where b.variant_id is not null
  and not exists (select 1 from public.product_variants v where v.id = b.variant_id and v.product_id = b.product_id);
alter table public.bag_items add constraint bag_items_variant_of_product
  foreign key (product_id, variant_id) references public.product_variants (product_id, id) on delete cascade;

-- Without a variant there is no stock to check, so a sold-out product could still be ordered.
create function public.require_variant()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.variant_id is null and exists (select 1 from public.product_variants v where v.product_id = new.product_id) then
    raise exception 'out_of_stock: %', new.product_id using errcode = '22023';
  end if;
  return new;
end;
$$;
revoke execute on function public.require_variant() from public, anon, authenticated;
create trigger order_items_require_variant before insert on public.order_items
for each row execute function public.require_variant();

-- Orders are free, so nothing else stops one account from emptying the shop. Also keeps what
-- a client sends along with an order to a sensible size.
create function public.limit_orders()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select count(*) from public.orders o where o.user_id = new.user_id and o.placed_at > now() - interval '1 hour') >= 10 then
    raise exception 'too_many_orders' using errcode = '22023';
  end if;
  if octet_length(new.address::text) > 2000 then
    raise exception 'invalid_address' using errcode = '22023';
  end if;
  return new;
end;
$$;
revoke execute on function public.limit_orders() from public, anon, authenticated;
create trigger orders_limit before insert on public.orders
for each row execute function public.limit_orders();

-- One photo each, not a folder of any size that deleting the account wouldn't clear.
drop policy "Users add their own avatar" on storage.objects;
drop policy "Users replace their own avatar" on storage.objects;
create policy "Users add their own avatar" on storage.objects for insert to authenticated
  with check (bucket_id = 'avatars' and name = (select auth.uid())::text || '/avatar.jpg');
create policy "Users replace their own avatar" on storage.objects for update to authenticated
  using (bucket_id = 'avatars' and name = (select auth.uid())::text || '/avatar.jpg')
  with check (bucket_id = 'avatars' and name = (select auth.uid())::text || '/avatar.jpg');

-- The app allows 50. Not checked for rows that already exist.
alter table public.profiles add constraint profiles_name_length check (char_length(name) <= 100) not valid;
