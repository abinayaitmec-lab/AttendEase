-- Run in Supabase SQL Editor
-- One class name = one advisor only (case-insensitive: IT-A and it-a are the same)

-- If this fails, delete duplicate rows in classes first (e.g. keep only one IT-A / it-a)
create unique index if not exists classes_name_lower_unique
  on public.classes (lower(trim(name)));

-- Check before register (works without login)
create or replace function public.is_class_name_taken(class_name text)
returns boolean
language sql
security definer
set search_path = public
stable
as $$
  select exists (
    select 1
    from public.classes c
    where lower(trim(c.name)) = lower(trim(class_name))
  );
$$;

revoke all on function public.is_class_name_taken(text) from public;
grant execute on function public.is_class_name_taken(text) to anon, authenticated;

-- Create class only if name is free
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

  if normalized = '' then
    raise exception 'Class name is required';
  end if;

  if exists (
    select 1 from public.classes c
    where lower(trim(c.name)) = normalized
  ) then
    raise exception 'Class already exists. This class already has an advisor.'
      using errcode = 'P0001';
  end if;

  insert into public.classes (name)
  values (trim(class_name))
  returning id into new_id;

  return new_id;
end;
$$;

revoke all on function public.create_class_for_registration(text) from public;
grant execute on function public.create_class_for_registration(text) to authenticated;
