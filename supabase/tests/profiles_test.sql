-- Checks for the profiles migrations (4.2–4.6). Run against the local stack:
--   docker exec -i supabase_db_FakeShoppe psql -U postgres -v ON_ERROR_STOP=1 -qtA < supabase/tests/profiles_test.sql
-- Everything runs in one transaction that is rolled back. Any failed check raises.

begin;

create function pg_temp.check(ok boolean, what text) returns void language plpgsql as $$
begin
  if ok is not true then raise exception 'FAIL: %', what; end if;
  raise notice 'ok: %', what;
end $$;

create function pg_temp.as_user(uid text) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub', uid, 'role', 'authenticated')::text, true);
  set local role authenticated;
$$;

insert into auth.users (id, instance_id, aud, role, email, raw_user_meta_data, created_at, updated_at) values
  ('11111111-1111-1111-1111-111111111111', '00000000-0000-0000-0000-000000000000', 'authenticated',
   'authenticated', 'ada@example.com', '{"name":"Ada Lovelace"}', now(), now()),
  ('22222222-2222-2222-2222-222222222222', '00000000-0000-0000-0000-000000000000', 'authenticated',
   'authenticated', 'bob@example.com', '{"name":"Bob"}', now(), now());

select pg_temp.check((select name = 'Ada Lovelace' and email = 'ada@example.com' and not verified and "firstTime"
                      from public.profiles where id = '11111111-1111-1111-1111-111111111111'),
                     'sign-up creates the profile row, named from the metadata, unverified');

update auth.users set email_confirmed_at = now() where id = '11111111-1111-1111-1111-111111111111';
select pg_temp.check((select verified from public.profiles where id = '11111111-1111-1111-1111-111111111111'),
                     'confirming the email marks the profile verified');

update auth.users set email = 'ada@new.example.com' where id = '11111111-1111-1111-1111-111111111111';
select pg_temp.check((select email = 'ada@new.example.com' from public.profiles
                      where id = '11111111-1111-1111-1111-111111111111'),
                     'an email change reaches the profile');


select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
select pg_temp.check((select count(*) = 1 from public.profiles), 'a user sees only their own profile');

update public.profiles set name = 'Ada L', "firstTime" = false;
select pg_temp.check((select name = 'Ada L' and not "firstTime" and updated_at >= created_at from public.profiles),
                     'a user can rename themselves and clear firstTime');

update public.profiles set name = 'hacked' where id = '22222222-2222-2222-2222-222222222222';
reset role;
select pg_temp.check((select name = 'Bob' from public.profiles where id = '22222222-2222-2222-2222-222222222222'),
                     'a user cannot change someone else''s profile');

create function pg_temp.fails(statement text) returns boolean language plpgsql as $$
begin
  perform pg_temp.as_user('11111111-1111-1111-1111-111111111111');
  execute statement;
  reset role;
  return false;
exception when others then
  reset role;
  return true;
end $$;

select pg_temp.check(pg_temp.fails($$update public.profiles set verified = false$$),
                     'a user cannot write verified');
select pg_temp.check(pg_temp.fails($$update public.profiles set email = 'x@example.com'$$),
                     'a user cannot write email');
select pg_temp.check(pg_temp.fails($$insert into public.profiles (id) values ('33333333-3333-3333-3333-333333333333')$$),
                     'a user cannot insert profiles');
select pg_temp.check(pg_temp.fails($$delete from public.profiles$$), 'a user cannot delete profiles');
select pg_temp.check(pg_temp.fails($$update public.profiles set avatar_path = '22222222-2222-2222-2222-222222222222/avatar.jpg'$$),
                     'avatar_path cannot point at someone else''s folder');
select pg_temp.check(not pg_temp.fails($$update public.profiles set avatar_path = '11111111-1111-1111-1111-111111111111/avatar.jpg'$$),
                     'avatar_path can point at the user''s own photo');
select pg_temp.check(pg_temp.fails($$select public.handle_new_user()$$), 'clients cannot call the trigger functions');

create function pg_temp.anon_fails(statement text) returns boolean language plpgsql as $$
begin
  set local role anon;
  execute statement;
  reset role;
  return false;
exception when others then
  reset role;
  return true;
end $$;
select pg_temp.check(pg_temp.anon_fails($$select * from public.profiles$$), 'anon cannot read profiles at all');

select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
insert into storage.objects (bucket_id, name, owner_id) values
  ('avatars', '11111111-1111-1111-1111-111111111111/avatar.jpg', '11111111-1111-1111-1111-111111111111');
reset role;
select pg_temp.check(pg_temp.fails($$insert into storage.objects (bucket_id, name) values ('avatars', '22222222-2222-2222-2222-222222222222/avatar.jpg')$$),
                     'a user cannot upload into someone else''s avatar folder');
insert into storage.objects (bucket_id, name, owner_id) values
  ('avatars', '22222222-2222-2222-2222-222222222222/avatar.jpg', '22222222-2222-2222-2222-222222222222');
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
select pg_temp.check((select count(*) = 1 from storage.objects where bucket_id = 'avatars'),
                     'a user sees only their own avatar file');
reset role;
set local role anon;
select pg_temp.check((select count(*) = 0 from storage.objects where bucket_id = 'avatars'), 'anon sees no avatars');
reset role;

-- 5.14 onboarding preferences
select pg_temp.check((select favorite_categories = '{}' and not notifications_opt_in from public.profiles
                      where id = '22222222-2222-2222-2222-222222222222'),
                     'a new profile starts with no favourite categories and notifications off');
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
update public.profiles set favorite_categories = '{Shoes,Shirts,Shoes}', notifications_opt_in = true
  where id = '11111111-1111-1111-1111-111111111111';
reset role;
select pg_temp.check((select favorite_categories = '{Shoes,Shirts}' and notifications_opt_in from public.profiles
                      where id = '11111111-1111-1111-1111-111111111111'),
                     'a user saves their own preferences; duplicates are dropped and the order kept');
select pg_temp.as_user('11111111-1111-1111-1111-111111111111');
select pg_temp.check(pg_temp.fails($$update public.profiles set favorite_categories = '{Spaceships}'
                                     where id = '11111111-1111-1111-1111-111111111111'$$),
                     'an unknown category is refused');
reset role;

rollback;
