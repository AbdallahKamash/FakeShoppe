-- 8.10 and 10.5 Product reviews. Everyone can read them. They are written only through
-- submit_review(), for something the caller bought and received, once per order line.
-- products.rating and rating_count are kept equal to what the reviews say.

create table public.product_reviews (
  id uuid primary key default gen_random_uuid(),
  product_id text not null references public.products (id) on delete cascade,
  -- Null for the demo reviews in the seed, and after the author deletes their account.
  user_id uuid references auth.users (id) on delete set null,
  order_id uuid,
  order_line int,
  author_name text not null check (char_length(author_name) between 1 and 60),
  rating int not null check (rating between 1 and 5),
  body text not null default '' check (char_length(body) <= 1000),
  created_at timestamptz not null default now(),
  foreign key (order_id, order_line) references public.order_items (order_id, line) on delete set null,
  unique (order_id, order_line)
);
create index product_reviews_product_id_created_at_idx on public.product_reviews (product_id, created_at desc);
create index product_reviews_user_id_idx on public.product_reviews (user_id);

alter table public.product_reviews enable row level security;
create policy "Anyone can read reviews" on public.product_reviews for select to anon, authenticated using (true);
revoke all on public.product_reviews from anon, authenticated;
-- Who wrote a review and in which order stays private; the author's name is public.
grant select (id, product_id, author_name, rating, body, created_at) on public.product_reviews to anon, authenticated;

create or replace function public.refresh_product_rating()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  changed text := coalesce(new.product_id, old.product_id);
begin
  update public.products p
  set rating = r.average, rating_count = r.count
  from (select round(avg(rating), 1) as average, count(*)::int as count
        from public.product_reviews where product_id = changed) r
  where p.id = changed;
  return null;
end;
$$;
revoke execute on function public.refresh_product_rating() from public, anon, authenticated;

create trigger product_reviews_refresh_rating
after insert or update of rating or delete on public.product_reviews
for each row execute function public.refresh_product_rating();

-- SECURITY DEFINER, deliberately: clients can't insert reviews themselves, so nobody can
-- review something they didn't receive or write under another name. Acts only for auth.uid().
create or replace function public.submit_review(order_id uuid, order_line int, rating int, body text default '')
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := auth.uid();
  bought record;
  author text;
  new_id uuid;
begin
  if uid is null then
    raise exception 'not_signed_in' using errcode = '28000';
  end if;
  if submit_review.rating is null or submit_review.rating not between 1 and 5
     or char_length(coalesce(submit_review.body, '')) > 1000 then
    raise exception 'invalid_review' using errcode = '22023';
  end if;

  select oi.product_id, o.status into bought
  from public.order_items oi
  join public.orders o on o.id = oi.order_id
  where oi.order_id = submit_review.order_id and oi.line = submit_review.order_line and o.user_id = uid;
  if bought.product_id is null then
    raise exception 'not_your_order' using errcode = '42501';
  end if;
  if bought.status <> 'delivered' then
    raise exception 'not_delivered' using errcode = '22023';
  end if;

  -- First name only: a review is public.
  select nullif(split_part(trim(p.name), ' ', 1), '') into author from public.profiles p where p.id = uid;

  insert into public.product_reviews (product_id, user_id, order_id, order_line, author_name, rating, body)
  values (bought.product_id, uid, submit_review.order_id, submit_review.order_line,
          left(coalesce(author, 'FakeShoppe customer'), 60), submit_review.rating, trim(coalesce(submit_review.body, '')))
  returning id into new_id;
  return new_id;
exception when unique_violation then
  raise exception 'already_reviewed' using errcode = '23505';
end;
$$;
revoke execute on function public.submit_review(uuid, int, int, text) from public, anon;
grant execute on function public.submit_review(uuid, int, int, text) to authenticated;

-- The app's "To review" list needs to know which lines are done, without opening the
-- private columns of everyone's reviews.
create or replace function public.my_reviewed_lines()
returns table (order_id uuid, order_line int)
language sql
stable
security definer
set search_path = ''
as $$
  select r.order_id, r.order_line from public.product_reviews r
  where r.user_id = auth.uid() and r.order_id is not null;
$$;
revoke execute on function public.my_reviewed_lines() from public, anon;
grant execute on function public.my_reviewed_lines() to authenticated;
