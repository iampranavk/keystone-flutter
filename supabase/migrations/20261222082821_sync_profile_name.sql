-- Apple shares the user's name only after the account exists: the app saves
-- it to user metadata right after the first sign-in. Copy it into the
-- profile when it arrives, unless the user has already set a name.
create function public.handle_user_metadata_update()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  new_name text := left(
    coalesce(
      new.raw_user_meta_data ->> 'full_name',
      new.raw_user_meta_data ->> 'name'
    ),
    50
  );
begin
  if new_name is not null and new_name <> '' then
    update public.profiles
    set display_name = new_name
    where id = new.id and display_name is null;
  end if;
  return new;
end;
$$;

create trigger on_auth_user_metadata_updated
  after update of raw_user_meta_data on auth.users
  for each row
  when (old.raw_user_meta_data is distinct from new.raw_user_meta_data)
  execute function public.handle_user_metadata_update();