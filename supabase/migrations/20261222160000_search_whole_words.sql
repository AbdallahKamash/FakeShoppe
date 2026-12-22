-- Search matched letters anywhere, so "tee" found the Steel Watch and "ring" anything for spring.
-- Now words match from their start, as in the app's own search, and in any order.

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
    select t.text,
           -- The text as a regular expression, at the start of a word.
           '(^|[^[:alnum:]])' || regexp_replace(t.text, '([^[:alnum:][:space:]])', '\\\1', 'g') as pattern,
           -- The same for each of its words.
           array(select '(^|[^[:alnum:]])' || regexp_replace(w, '([^[:alnum:]])', '\\\1', 'g')
                 from regexp_split_to_table(t.text, '\s+') w where w <> '') as words
    from (select left(trim(coalesce(query, '')), 100) as text) t
  ),
  matches as (
    select p.id, p.created_at, p.rating,
           coalesce(pp.sale_price_cents, pp.price_cents) as price,
           cp.sort as collection_sort,
           case
             when i.text = '' then 0
             when starts_with(lower(p.name), lower(i.text)) then 0
             when p.name ~* i.pattern then 1
             when c.name ~* i.pattern then 2
             when p.description ~* i.pattern then 3
             -- The same words in another order: "shirt linen" is the Linen Shirt.
             when concat_ws(' ', p.name, c.name, p.description) ~* all (i.words) then 4
             when extensions.word_similarity(i.text, p.name) > 0.45 then 5 -- a near miss, such as "snekers"
           end as rank
    from public.products p
    cross join input i
    join public.categories c on c.slug = p.category_slug
    join public.product_prices pp on pp.product_id = p.id
    left join public.collection_products cp on cp.product_id = p.id and cp.collection_slug = collection
    where (category_names is null or c.name = any (category_names))
      and (collection is null or cp.product_id is not null)
      and (not on_sale or pp.sale_price_cents is not null)
      and (max_price is null or coalesce(pp.sale_price_cents, pp.price_cents) <= max_price)
      and ((sizes is null and colors is null and not in_stock)
           or exists (select 1 from public.product_variants v
                      where v.product_id = p.id
                        and (sizes is null or v.size = any (sizes))
                        and (colors is null or v.color = any (colors))
                        and (not in_stock or v.stock > 0)))
  ),
  best as (select min(rank) as rank from matches)
  select m.id, count(*) over ()
  from matches m cross join best
  -- Near misses only when nothing really matches.
  where m.rank < 5 or (m.rank = 5 and best.rank = 5)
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
