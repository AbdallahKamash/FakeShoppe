-- Phase 11: order emails (11.2) and push notifications (11.3). Each status change leaves a
-- row per channel here; the `send-order-messages` Edge Function claims and sends them, so
-- placing an order never waits for, or fails because of, a mail or push service.

create table public.device_tokens (
  token text primary key check (token ~ '^[0-9a-f]{64,200}$'),
  user_id uuid not null references auth.users (id) on delete cascade,
  is_sandbox boolean not null default false,
  updated_at timestamptz not null default now()
);
create index device_tokens_user_idx on public.device_tokens (user_id);
alter table public.device_tokens enable row level security;
-- No policies: clients go through the two functions below and can't list tokens.
revoke all on public.device_tokens from anon, authenticated;

-- SECURITY DEFINER, deliberately: a phone changes hands or accounts, and its token must then
-- leave the previous user, whose row the new one can't touch.
create function public.register_device(device_token text, sandbox boolean default false)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then raise exception 'not signed in' using errcode = '28000'; end if;
  insert into public.device_tokens (token, user_id, is_sandbox)
  values (lower(device_token), auth.uid(), sandbox)
  on conflict (token) do update set user_id = excluded.user_id, is_sandbox = excluded.is_sandbox, updated_at = now();
  -- Nobody carries more than ten phones; made-up tokens must not slow down the sender.
  delete from public.device_tokens where token in (
    select d.token from public.device_tokens d where d.user_id = auth.uid() order by d.updated_at desc, d.token offset 10);
end;
$$;
create function public.unregister_device(device_token text)
returns void
language sql
security definer
set search_path = ''
as $$
  delete from public.device_tokens where token = lower(device_token) and user_id = auth.uid();
$$;
revoke execute on function public.register_device(text, boolean), public.unregister_device(text) from public, anon;
grant execute on function public.register_device(text, boolean), public.unregister_device(text) to authenticated;

create table public.order_messages (
  order_id uuid not null references public.orders (id) on delete cascade,
  status public.order_status not null,
  channel text not null check (channel in ('email', 'push')),
  created_at timestamptz not null default now(),
  claimed_at timestamptz,
  sent_at timestamptz,
  attempts int not null default 0,
  -- One message per order, status and channel, however often anything is retried.
  primary key (order_id, status, channel)
);
create index order_messages_waiting_idx on public.order_messages (created_at) where sent_at is null;
alter table public.order_messages enable row level security;
revoke all on public.order_messages from anon, authenticated;

create function public.queue_order_messages()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.user_id is null then return null; end if;
  -- Emails for the receipt, the parcel leaving and its arrival; the rest would be noise.
  if new.status in ('placed', 'shipped', 'delivered', 'cancelled') then
    insert into public.order_messages (order_id, status, channel) values (new.id, new.status, 'email') on conflict do nothing;
  end if;
  if new.status <> 'placed'
     and coalesce((select p.order_updates from public.notification_preferences p where p.user_id = new.user_id), true)
     and exists (select 1 from public.device_tokens d where d.user_id = new.user_id) then
    insert into public.order_messages (order_id, status, channel) values (new.id, new.status, 'push') on conflict do nothing;
  end if;
  return null;
end;
$$;
revoke execute on function public.queue_order_messages() from public, anon, authenticated;
create trigger orders_queue_messages after insert or update of status on public.orders
for each row execute function public.queue_order_messages();

-- Hands out waiting messages with everything needed to send them. A claim lapses after five
-- minutes, so a sender that crashed doesn't lose any; five tries and it is given up. A channel
-- without keys yet isn't asked for, so its messages don't use up their tries.
create function public.claim_order_messages(channels text[] default '{email,push}', max_count int default 20)
returns table (order_id uuid, status public.order_status, channel text, email text, order_number text,
               total_cents int, shipping_cents int, discount_cents int, items jsonb, devices jsonb)
language sql
security definer
set search_path = ''
as $$
  with claimed as (
    update public.order_messages m set claimed_at = now(), attempts = m.attempts + 1
    where (m.order_id, m.status, m.channel) in (
      select w.order_id, w.status, w.channel from public.order_messages w
      where w.sent_at is null and w.channel = any (channels) and w.attempts < 5 and w.created_at > now() - interval '1 day'
        and (w.claimed_at is null or w.claimed_at < now() - interval '5 minutes')
      order by w.created_at limit max_count for update skip locked)
    returning m.*
  )
  select c.order_id, c.status, c.channel, u.email::text, o.number, o.total_cents, o.shipping_cents, o.discount_cents,
    (select coalesce(jsonb_agg(jsonb_build_object('name', i.name_snapshot, 'quantity', i.quantity, 'price_cents', i.price_cents) order by i.line), '[]')
       from public.order_items i where i.order_id = o.id),
    (select coalesce(jsonb_agg(jsonb_build_object('token', d.token, 'sandbox', d.is_sandbox)), '[]')
       from public.device_tokens d where d.user_id = o.user_id)
  from claimed c join public.orders o on o.id = c.order_id join auth.users u on u.id = o.user_id;
$$;
create function public.finish_order_message(done_order uuid, done_status public.order_status, done_channel text)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.order_messages set sent_at = now()
  where order_id = done_order and status = done_status and channel = done_channel;
$$;
create function public.forget_device(dead_token text)
returns void
language sql
security definer
set search_path = ''
as $$ delete from public.device_tokens where token = dead_token; $$;
revoke execute on function public.claim_order_messages(text[], int), public.finish_order_message(uuid, public.order_status, text), public.forget_device(text)
  from public, anon, authenticated;
grant execute on function public.claim_order_messages(text[], int), public.finish_order_message(uuid, public.order_status, text), public.forget_device(text)
  to service_role;

-- What is sent and forgotten doesn't need keeping. (Calling the Edge Function every minute is
-- set up by hand once mail and push keys exist: see supabase/README.md.)
select cron.schedule('clean-order-messages', '17 3 * * *', $$delete from public.order_messages where created_at < now() - interval '30 days'$$);
