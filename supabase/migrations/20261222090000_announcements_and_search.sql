-- 7.10 Messages for the Shop's promo card, and 8.2 product search on the server.

create table public.announcements (
  slug text primary key check (slug ~ '^[a-z0-9-]+$'),
  title text not null,
  message text not null default '',
  action_title text not null default 'Shop now',
  link text,
  sort int not null default 0
);
alter table public.announcements enable row level security;
create policy "Anyone can read announcements" on public.announcements for select to anon, authenticated using (true);
revoke all on public.announcements from anon, authenticated;
grant select on public.announcements to anon, authenticated;

-- One page of products matching a search and filters, best match first, with the
-- total so the app can show "24 of 61". Size, colour and stock must hold for the
-- same variant. Runs with the caller's rights (the catalog is readable by everyone).
-- LIKE wildcards in the text are escaped, so "%" searches for a percent sign.
create or replace function public.search_products(
  query text default '',
  category_names text[] default null,
  collection text default null,
  on_sale boolean default false,
  in_stock boolean default false,
  max_price int default null,
  sizes text[] default null,
  colors text[] default null,
  sort_by text default 'relevance',
  page_limit int default 24,
  page_offset int default 0
)
returns table (product_id text, total bigint)
language sql
stable
security invoker
set search_path = ''
as $$
  with input as (
    select replace(replace(replace(trim(coalesce(query, '')), '\', '\\'), '%', '\%'), '_', '\_') as pattern,
           trim(coalesce(query, '')) as text
  ),
  matches as (
    select p.id, p.created_at, p.rating,
           coalesce(pp.sale_price_cents, pp.price_cents) as price,
           cp.sort as collection_sort,
           case
             when i.text = '' then 0
             when p.name ilike i.pattern || '%' then 0
             when p.name ilike '%' || i.pattern || '%' then 1
             when c.name ilike '%' || i.pattern || '%' then 2
             when p.description ilike '%' || i.pattern || '%' then 3
             else 4 -- a near miss, such as "snekers"
           end as rank
    from public.products p
    cross join input i
    join public.categories c on c.slug = p.category_slug
    join public.product_prices pp on pp.product_id = p.id
    left join public.collection_products cp on cp.product_id = p.id and cp.collection_slug = collection
    where (i.text = ''
           or p.name ilike '%' || i.pattern || '%'
           or c.name ilike '%' || i.pattern || '%'
           or p.description ilike '%' || i.pattern || '%'
           or extensions.word_similarity(i.text, p.name) > 0.45)
      and (category_names is null or c.name = any (category_names))
      and (collection is null or cp.product_id is not null)
      and (not on_sale or pp.sale_price_cents is not null)
      and (max_price is null or coalesce(pp.sale_price_cents, pp.price_cents) <= max_price)
      and ((sizes is null and colors is null and not in_stock)
           or exists (select 1 from public.product_variants v
                      where v.product_id = p.id
                        and (sizes is null or v.size = any (sizes))
                        and (colors is null or v.color = any (colors))
                        and (not in_stock or v.stock > 0)))
  )
  select m.id, count(*) over ()
  from matches m
  order by
    case when sort_by = 'price_low' then m.price end asc,
    case when sort_by = 'price_high' then m.price end desc,
    case when sort_by = 'rating' then m.rating end desc,
    case when sort_by = 'relevance' then m.rank end asc,
    case when sort_by = 'relevance' then m.collection_sort end asc,
    m.created_at desc, m.id
  limit least(greatest(page_limit, 1), 100)
  offset greatest(page_offset, 0);
$$;

revoke execute on function public.search_products(text, text[], text, boolean, boolean, int, text[], text[], text, int, int) from public;
grant execute on function public.search_products(text, text[], text, boolean, boolean, int, text[], text[], text, int, int) to anon, authenticated;
