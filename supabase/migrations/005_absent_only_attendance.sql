-- Absent-only attendance: a row means the student was ABSENT that day.
-- Run in Supabase SQL Editor

alter table public.attendance drop column if exists status;

alter table public.attendance
  add column if not exists created_at timestamptz not null default now();

-- Student dashboard RPC (absent-only)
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

  select coalesce(
    jsonb_agg(d order by d desc),
    '[]'::jsonb
  )
  into v_class_dates
  from (
    select distinct a.date as d
    from public.attendance a
    where a.class_id = v_student.class_id
  ) class_days;

  select coalesce(
    jsonb_agg(a.date order by a.date desc),
    '[]'::jsonb
  )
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
