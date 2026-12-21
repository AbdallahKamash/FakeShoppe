-- Phase 10 Account: what each user wants to be notified about (10.8), and their own
-- reviews for "Download my data" (10.13).

create table public.notification_preferences (
  user_id uuid primary key default auth.uid() references auth.users (id) on delete cascade,
  order_updates boolean not null default true,
  sale_alerts boolean not null default false,
  back_in_stock boolean not null default false,
  updated_at timestamptz not null default now()
);
alter table public.notification_preferences enable row level security;
create policy "Users manage their own notification preferences" on public.notification_preferences
  for all to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
revoke all on public.notification_preferences from anon, authenticated;
grant select, insert, update on public.notification_preferences to authenticated;

-- SECURITY DEFINER, deliberately: who wrote a review is a private column, so only this
-- function, limited to auth.uid(), can tell users which reviews are theirs.
create function public.my_reviews()
returns table (product_id text, rating int, body text, created_at timestamptz)
language sql
stable
security definer
set search_path = ''
as $$
  select r.product_id, r.rating::int, r.body, r.created_at
  from public.product_reviews r where r.user_id = auth.uid() order by r.created_at desc;
$$;
revoke execute on function public.my_reviews() from public, anon;
grant execute on function public.my_reviews() to authenticated;
