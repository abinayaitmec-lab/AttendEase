-- AttendEase schema — run in Supabase SQL Editor

create table if not exists public.classes (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.staff_profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  name text not null,
  email text not null,
  department text,
  college text,
  class_id uuid not null unique references public.classes (id) on delete restrict
);

create table if not exists public.students (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  roll_number text not null,
  class_id uuid not null references public.classes (id) on delete cascade,
  low_attendance_notified boolean not null default false,
  unique (class_id, roll_number)
);

-- Absent-only: a row means the student was ABSENT that day (no row = present).
create table if not exists public.attendance (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.students (id) on delete cascade,
  class_id uuid not null references public.classes (id) on delete cascade,
  date date not null,
  marked_by uuid not null references public.staff_profiles (id) on delete restrict,
  created_at timestamptz not null default now(),
  unique (student_id, date)
);

-- Attendance alerts: generated when a student drops below 75%
create table if not exists public.attendance_alerts (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.students (id) on delete cascade,
  percentage numeric(5,2) not null,
  created_at timestamptz not null default now()
);

create index if not exists idx_attendance_alerts_student
  on public.attendance_alerts (student_id);

create unique index if not exists classes_name_lower_unique
  on public.classes (lower(trim(name)));

create index if not exists idx_students_class_id on public.students (class_id);
create index if not exists idx_attendance_class_date on public.attendance (class_id, date);
create index if not exists idx_attendance_student_id on public.attendance (student_id);

alter table public.classes enable row level security;
alter table public.staff_profiles enable row level security;
alter table public.students enable row level security;
alter table public.attendance enable row level security;
alter table public.attendance_alerts enable row level security;

-- RLS policies (basic staff scoping) — refine as auth flows are built
create policy "Staff read own profile"
  on public.staff_profiles for select
  using (auth.uid() = id);

create policy "Staff update own profile"
  on public.staff_profiles for update
  using (auth.uid() = id);

create policy "Staff insert own profile"
  on public.staff_profiles for insert
  to authenticated
  with check (auth.uid() = id);

create policy "Authenticated staff create class on register"
  on public.classes for insert
  to authenticated
  with check (true);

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
  insert into public.classes (name) values (trim(class_name)) returning id into new_id;
  return new_id;
end;
$$;

revoke all on function public.create_class_for_registration(text) from public;
grant execute on function public.create_class_for_registration(text) to authenticated;

create policy "Staff read own class"
  on public.classes for select
  using (
    id in (
      select class_id from public.staff_profiles where id = auth.uid()
    )
  );

create policy "Staff manage students in own class"
  on public.students for all
  using (
    class_id in (
      select class_id from public.staff_profiles where id = auth.uid()
    )
  );

create policy "Staff manage attendance in own class"
  on public.attendance for all
  using (
    class_id in (
      select class_id from public.staff_profiles where id = auth.uid()
    )
  );

create policy "Staff manage alerts in own class"
  on public.attendance_alerts for all
  using (
    student_id in (
      select s.id from public.students s
      join public.staff_profiles sp on sp.class_id = s.class_id
      where sp.id = auth.uid()
    )
  );

create or replace function public.get_student_dashboard(p_roll_number text)
returns jsonb
language plpgsql
security definer
set search_path = public
stable
as $$
declare
  v_student record;
  v_class_dates jsonb;
  v_absent_dates jsonb;
begin
  select s.id, s.name, s.roll_number, s.class_id, c.name as class_name
  into v_student
  from public.students s
  join public.classes c on c.id = s.class_id
  where lower(trim(s.roll_number)) = lower(trim(p_roll_number))
  limit 1;

  if not found then
    return null;
  end if;

  select coalesce(jsonb_agg(d order by d desc), '[]'::jsonb)
  into v_class_dates
  from (
    select distinct a.date as d
    from public.attendance a
    where a.class_id = v_student.class_id
  ) class_days;

  select coalesce(jsonb_agg(a.date order by a.date desc), '[]'::jsonb)
  into v_absent_dates
  from public.attendance a
  where a.student_id = v_student.id;

  return jsonb_build_object(
    'student', jsonb_build_object(
      'id', v_student.id,
      'name', v_student.name,
      'roll_number', v_student.roll_number,
      'class_id', v_student.class_id,
      'class_name', v_student.class_name
    ),
    'class_dates', v_class_dates,
    'absent_dates', v_absent_dates
  );
end;
$$;

revoke all on function public.get_student_dashboard(text) from public;
grant execute on function public.get_student_dashboard(text) to anon, authenticated;
