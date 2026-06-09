-- Run this entire script in Supabase → SQL Editor → Run
-- Fixes: "new row violates row-level security policy for table classes"

-- 1) Allow authenticated users to create a class during staff registration
drop policy if exists "Authenticated staff create class on register" on public.classes;
create policy "Authenticated staff create class on register"
  on public.classes
  as permissive
  for insert
  to authenticated
  with check (true);

-- 2) Allow staff to create their own profile row
drop policy if exists "Staff insert own profile" on public.staff_profiles;
create policy "Staff insert own profile"
  on public.staff_profiles
  as permissive
  for insert
  to authenticated
  with check (auth.uid() = id);

-- 3) One class name per advisor (case-insensitive)
create unique index if not exists classes_name_lower_unique
  on public.classes (lower(trim(name)));

create or replace function public.is_class_name_taken(class_name text)
returns boolean
language sql
security definer
set search_path = public
stable
as $$
  select exists (
    select 1 from public.classes c
    where lower(trim(c.name)) = lower(trim(class_name))
  );
$$;

revoke all on function public.is_class_name_taken(text) from public;
grant execute on function public.is_class_name_taken(text) to anon, authenticated;

create or replace function public.create_class_for_registration(class_name text)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  new_id uuid;
  normalized text := lower(trim(class_name));
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;

  if exists (
    select 1 from public.classes c where lower(trim(c.name)) = normalized
  ) then
    raise exception 'Class already exists. This class already has an advisor.'
      using errcode = 'P0001';
  end if;

  insert into public.classes (name) values (trim(class_name))
  returning id into new_id;
  return new_id;
end;
$$;

revoke all on function public.create_class_for_registration(text) from public;
grant execute on function public.create_class_for_registration(text) to authenticated;
