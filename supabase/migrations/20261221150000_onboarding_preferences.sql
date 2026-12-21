-- 5.14 Save what onboarding asks: the categories someone likes (they put
-- "Picked for you" in order) and whether they want order notifications.
--   * both belong to the user, so they join the columns clients may update
--   * favourite categories must be real categories, at most 20, no blanks

alter table public.profiles
  add column if not exists favorite_categories text[] not null default '{}',
  add column if not exists notifications_opt_in boolean not null default false;

alter table public.profiles
  drop constraint if exists profiles_favorite_categories_size,
  add constraint profiles_favorite_categories_size
    check (cardinality(favorite_categories) <= 20);

-- A check constraint can't look at another table, so a trigger keeps the list to
-- categories that exist (and drops duplicates).
create or replace function public.clean_favorite_categories()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if exists (
    select 1 from unnest(new.favorite_categories) as picked(name)
    where not exists (select 1 from public.categories c where c.name = picked.name)
  ) then
    raise exception 'unknown category in favorite_categories' using errcode = '23514';
  end if;
  new.favorite_categories := array(
    select name
    from unnest(new.favorite_categories) with ordinality as picked(name, position)
    group by name
    order by min(position)
  );
  return new;
end;
$$;

drop trigger if exists profiles_clean_favorite_categories on public.profiles;
create trigger profiles_clean_favorite_categories
  before insert or update of favorite_categories on public.profiles
  for each row execute function public.clean_favorite_categories();

grant update (favorite_categories, notifications_opt_in) on public.profiles to authenticated;
