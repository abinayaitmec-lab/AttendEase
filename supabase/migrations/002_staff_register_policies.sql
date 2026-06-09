-- Run in Supabase SQL Editor if schema.sql was already applied without insert policies

create policy "Staff insert own profile"
  on public.staff_profiles for insert
  with check (auth.uid() = id);

create policy "Authenticated staff create class on register"
  on public.classes for insert
  to authenticated
  with check (true);
