-- Run in Supabase SQL Editor after schema.sql

-- Add low_attendance_notified flag to students
alter table public.students
  add column if not exists low_attendance_notified boolean not null default false;

-- Attendance alerts table: one row per alert event
create table if not exists public.attendance_alerts (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.students (id) on delete cascade,
  percentage numeric(5,2) not null,
  created_at timestamptz not null default now()
);

create index if not exists idx_attendance_alerts_student
  on public.attendance_alerts (student_id);

alter table public.attendance_alerts enable row level security;

create policy "Staff manage alerts in own class"
  on public.attendance_alerts for all
  using (
    student_id in (
      select s.id from public.students s
      join public.staff_profiles sp on sp.class_id = s.class_id
      where sp.id = auth.uid()
    )
  );
