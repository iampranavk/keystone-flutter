-- Run with: supabase test db
begin;
create extension if not exists pgtap with schema extensions;
select plan(3);

insert into auth.users (id, email) values
  ('44444444-4444-4444-4444-444444444444', 'carol@example.com'),
  ('55555555-5555-5555-5555-555555555555', 'dave@example.com');

-- Carol signs in with Apple; the app then saves her name to metadata.
update auth.users
set raw_user_meta_data = '{"full_name": "Carol Apple"}'
where id = '44444444-4444-4444-4444-444444444444';

select is(
  (select display_name from public.profiles
   where id = '44444444-4444-4444-4444-444444444444'),
  'Carol Apple',
  'a name saved to metadata fills an empty profile name'
);

-- Dave already chose a name; later metadata must not overwrite it.
update public.profiles set display_name = 'Dave'
where id = '55555555-5555-5555-5555-555555555555';
update auth.users
set raw_user_meta_data = '{"full_name": "David Apple"}'
where id = '55555555-5555-5555-5555-555555555555';

select is(
  (select display_name from public.profiles
   where id = '55555555-5555-5555-5555-555555555555'),
  'Dave',
  'a name the user chose is never overwritten'
);

-- Metadata without a name changes nothing.
update auth.users
set raw_user_meta_data = '{"provider": "apple"}'
where id = '55555555-5555-5555-5555-555555555555';

select is(
  (select display_name from public.profiles
   where id = '55555555-5555-5555-5555-555555555555'),
  'Dave',
  'metadata without a name leaves the profile alone'
);

select * from finish();
rollback;