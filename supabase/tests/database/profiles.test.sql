-- Run with: supabase test db
begin;
create extension if not exists pgtap with schema extensions;
select plan(6);

insert into auth.users (id, email) values
  ('11111111-1111-1111-1111-111111111111', 'alice@example.com'),
  ('22222222-2222-2222-2222-222222222222', 'bob@example.com');

select is(
  (select count(*)::int from public.profiles
   where id in (
     '11111111-1111-1111-1111-111111111111',
     '22222222-2222-2222-2222-222222222222'
   )),
  2,
  'a profile is created for each new user'
);

-- From here on, act as Alice.
set local role authenticated;
set local "request.jwt.claims" to
  '{"sub": "11111111-1111-1111-1111-111111111111", "role": "authenticated"}';

select is(
  (select count(*)::int from public.profiles),
  1,
  'users only see their own profile'
);

update public.profiles set display_name = 'Alice'
where id = '11111111-1111-1111-1111-111111111111';

select is(
  (select display_name from public.profiles
   where id = '11111111-1111-1111-1111-111111111111'),
  'Alice',
  'users can update their own display name'
);

-- Silently matches no rows because of RLS.
update public.profiles set display_name = 'Hacked'
where id = '22222222-2222-2222-2222-222222222222';

select throws_ok(
  $$ update public.profiles set created_at = now()
     where id = '11111111-1111-1111-1111-111111111111' $$,
  '42501',
  null,
  'users can only change display_name'
);

select throws_ok(
  $$ insert into public.profiles (id)
     values ('33333333-3333-3333-3333-333333333333') $$,
  '42501',
  null,
  'users cannot create profiles'
);

-- Back to the superuser to check Bob's row from outside RLS.
reset role;
select is(
  (select display_name from public.profiles
   where id = '22222222-2222-2222-2222-222222222222'),
  null,
  'users cannot change other profiles'
);

select * from finish();
rollback;