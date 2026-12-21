-- The demo's flash sale restarts for another 24 hours whenever it runs out, so
-- the shop's countdown always has a real end time to count down to. Checked
-- every 5 minutes by pg_cron. Not callable by clients.

create or replace function public.renew_flash_sale()
returns void
language sql
set search_path = ''
as $$
  update public.promotions
  set starts_at = now(), ends_at = now() + interval '24 hours'
  where slug = 'flash-sale' and ends_at <= now();
$$;

revoke execute on function public.renew_flash_sale() from public, anon, authenticated;

select cron.unschedule(jobid) from cron.job where jobname = 'renew-flash-sale';
select cron.schedule('renew-flash-sale', '*/5 * * * *', 'select public.renew_flash_sale()');
