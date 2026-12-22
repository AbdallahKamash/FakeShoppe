-- 11.11 How far visits get: product → bag → checkout → order. Anonymous by design: no user,
-- no device, no product, nothing typed; a visit is a random id the app forgets when it closes. The app
-- can only add events; nobody can read them through the API. Kept 90 days.

create table public.shop_events (
  id bigint generated always as identity primary key,
  name text not null check (name in ('view_product', 'add_to_bag', 'start_checkout', 'place_order')),
  visit uuid not null,
  day date not null default current_date
);
create index shop_events_day_idx on public.shop_events (day, id);
alter table public.shop_events enable row level security;
create policy "Anyone adds events dated today" on public.shop_events for insert to anon, authenticated
  with check (day = current_date);
revoke all on public.shop_events from anon, authenticated;
grant insert (name, visit) on public.shop_events to anon, authenticated;

-- Anyone can add events, so a flood is possible; past 20,000 a day they are quietly dropped.
create function public.limit_shop_events()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select max(id) - min(id) from public.shop_events where day = current_date) >= 20000 then return null; end if;
  return new;
end;
$$;
revoke execute on function public.limit_shop_events() from public, anon, authenticated;
create trigger shop_events_limit before insert on public.shop_events
for each row execute function public.limit_shop_events();

-- For the owner, in the dashboard: select * from shop_funnel;
create view public.shop_funnel with (security_invoker = true) as
select day,
  count(distinct visit) filter (where name = 'view_product') as viewed_a_product,
  count(distinct visit) filter (where name = 'add_to_bag') as added_to_bag,
  count(distinct visit) filter (where name = 'start_checkout') as started_checkout,
  count(distinct visit) filter (where name = 'place_order') as ordered
from public.shop_events group by day order by day desc;
revoke all on public.shop_funnel from anon, authenticated;

select cron.schedule('forget-shop-events', '23 3 * * *', $$delete from public.shop_events where day < current_date - 90$$);
