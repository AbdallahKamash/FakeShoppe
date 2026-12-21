-- Checks for the catalog and merchandising migrations (4.7–4.9) and the seed.
--   docker exec -i supabase_db_FakeShoppe psql -U postgres -v ON_ERROR_STOP=1 -qtA < supabase/tests/catalog_test.sql
begin;

create function pg_temp.check(ok boolean, what text) returns void language plpgsql as $$
begin
  if ok is not true then raise exception 'FAIL: %', what; end if;
  raise notice 'ok: %', what;
end $$;

create function pg_temp.fails_as(role_name text, statement text) returns boolean language plpgsql as $$
begin
  execute format('set local role %I', role_name);
  execute statement;
  reset role;
  return false;
exception when others then
  reset role;
  return true;
end $$;

select pg_temp.check((select count(*) = 95 from public.products), 'the seed loads 95 products');
select pg_temp.check((select count(*) = 0 from public.products p
                      where not exists (select 1 from public.product_variants v where v.product_id = p.id)),
                     'every product has at least one variant');
select pg_temp.check((select count(*) = 4 from public.collections), 'four collections');
select pg_temp.check((select count(*) = 12 from public.product_prices where sale_price_cents is not null),
                     'twelve products are on sale');
select pg_temp.check((select sale_price_cents = round(price_cents * 0.8) from public.product_prices
                      where sale_price_cents is not null limit 1), 'the sale price is 20% off');
select pg_temp.check((select sale_ends_at > now() from public.product_prices
                      where sale_price_cents is not null limit 1), 'the flash sale has a real end time');

set local role anon;
select pg_temp.check((select count(*) = 95 from public.products), 'anon can read the catalog');
select pg_temp.check((select count(*) > 0 from public.product_prices), 'anon can read prices');
reset role;

select pg_temp.check(pg_temp.fails_as('anon', $$insert into public.products (id, slug, name, category_slug, price_cents) values ('x', 'x', 'x', 'shirts', 1)$$),
                     'anon cannot add products');
select pg_temp.check(pg_temp.fails_as('authenticated', $$update public.products set price_cents = 1$$),
                     'signed-in users cannot change prices');
select pg_temp.check(pg_temp.fails_as('authenticated', $$update public.product_variants set stock = 999$$),
                     'signed-in users cannot change stock');
select pg_temp.check(pg_temp.fails_as('authenticated', $$update public.promotions set discount_percent = 90$$),
                     'signed-in users cannot change promotions');

select pg_temp.check((select count(*) > 0 from public.products where name % 'hodie'),
                     'trigram search finds "hoodie" from a typo');

update public.promotions set starts_at = now() - interval '2 days', ends_at = now() - interval '1 day' where slug = 'flash-sale';
select public.renew_flash_sale();
select pg_temp.check((select ends_at > now() + interval '23 hours' from public.promotions where slug = 'flash-sale'),
                     'an ended flash sale restarts for 24 hours');
select pg_temp.check((select count(*) = 1 from cron.job where jobname = 'renew-flash-sale'), 'the renewal job is scheduled');

select pg_temp.check((select public from storage.buckets where id = 'catalog'), 'the catalog bucket is public to read');
select set_config('request.jwt.claims', '{"sub":"11111111-1111-1111-1111-111111111111","role":"authenticated"}', true);
set local role authenticated;
do $$ begin
  insert into storage.objects (bucket_id, name) values ('catalog', 'products/item1/1.webp');
  raise exception 'FAIL: a signed-in user could upload to the catalog bucket';
exception when insufficient_privilege or check_violation then
  raise notice 'ok: users cannot upload to the catalog bucket';
end $$;
reset role;

rollback;
