-- Student login & dashboard (roll number only, no Supabase Auth)
-- Run in Supabase SQL Editor

create or replace function public.get_student_dashboard(p_roll_number text)
returns jsonb
language plpgsql
security definer
set search_path = public
stable
as $$
declare
  v_student record;
  v_attendance jsonb;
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
    jsonb_agg(
      jsonb_build_object(
        'date', a.date,
        'status', a.status
      )
      order by a.date desc
    ),
    '[]'::jsonb
  )
  into v_attendance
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
    'attendance', v_attendance
  );
end;
$$;

revoke all on function public.get_student_dashboard(text) from public;
grant execute on function public.get_student_dashboard(text) to anon, authenticated;
