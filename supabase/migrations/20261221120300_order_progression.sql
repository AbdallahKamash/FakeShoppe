-- 4.13 Demo orders move through their statuses on their own, so order tracking
-- has something to show: packed after 2 minutes, shipped after 5, out for
-- delivery after 10, delivered after 15. Runs every minute with pg_cron.
-- Not callable by clients.

create extension if not exists pg_cron;

create or replace function public.advance_demo_orders()
returns int
language plpgsql
set search_path = ''
as $$
declare
  moved int;
begin
  update public.orders o
  set status = next.status, status_changed_at = now()
  from (
    select id,
           case
             when now() - placed_at >= interval '15 minutes' then 'delivered'
             when now() - placed_at >= interval '10 minutes' then 'out_for_delivery'
             when now() - placed_at >= interval '5 minutes' then 'shipped'
             when now() - placed_at >= interval '2 minutes' then 'packed'
             else 'placed'
           end::public.order_status as status
    from public.orders
    where status not in ('delivered', 'cancelled')
  ) next
  where o.id = next.id and o.status <> next.status;
  get diagnostics moved = row_count;
  return moved;
end;
$$;

revoke execute on function public.advance_demo_orders() from public, anon, authenticated;

select cron.unschedule(jobid) from cron.job where jobname = 'advance-demo-orders';
select cron.schedule('advance-demo-orders', '* * * * *', 'select public.advance_demo_orders()');
