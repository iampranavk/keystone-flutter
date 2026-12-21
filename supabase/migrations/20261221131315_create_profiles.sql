-- Public profile data for each user. One row per auth user, created by a
-- trigger on sign-up and deleted with the user.
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text check (char_length(display_name) <= 50),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table public.profiles is 'Public profile data, one row per user.';

-- Row level security: users can only read and update their own row.
-- There are no insert or delete policies: rows are created by the trigger
-- below and removed when the auth user is deleted.
alter table public.profiles enable row level security;

create policy "Users can view their own profile"
  on public.profiles for select
  to authenticated
  using ((select auth.uid()) = id);

create policy "Users can update their own profile"
  on public.profiles for update
  to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

-- Only display_name may be changed by users; id and timestamps are managed
-- by the database.
revoke update on public.profiles from authenticated;
grant update (display_name) on public.profiles to authenticated;

-- Create a profile for every new user. Picks up a name from sign-up
-- metadata when there is one (e.g. Apple or Google sign-in).
create function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (
    new.id,
    left(
      coalesce(
        new.raw_user_meta_data ->> 'full_name',
        new.raw_user_meta_data ->> 'name'
      ),
      50
    )
  );
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Keep updated_at current.
create function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger profiles_set_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

-- Users who signed up before this migration get a profile too.
insert into public.profiles (id)
select id from auth.users
on conflict (id) do nothing;