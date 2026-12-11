-- Avoid recursive RLS evaluation while exposing assigned class rosters to teachers.
begin;
create or replace function public.can_teacher_read_learner(target_school uuid, target_learner uuid) returns boolean
language sql stable security definer set search_path=public as $$
 select exists(
  select 1 from public.class_enrolments ce
  join public.class_subjects cs on cs.class_group_id=ce.class_group_id and cs.school_id=ce.school_id
  join public.teacher_assignments ta on ta.class_subject_id=cs.id and ta.school_id=cs.school_id
  join public.school_memberships m on m.id=ta.membership_id and m.school_id=ta.school_id
  where ce.learner_id=target_learner and ce.school_id=target_school
   and m.user_id=auth.uid() and m.state='ACTIVE'
   and ta.starts_on<=current_date and (ta.ends_on is null or ta.ends_on>=current_date)
 );
$$;
drop policy if exists learners_read_scoped on public.learners;
create policy learners_read_scoped on public.learners for select using(
 public.has_permission(school_id,'learners.read') or public.has_permission(school_id,'learners.write')
 or user_id=auth.uid() or public.can_teacher_read_learner(school_id,id)
);
commit;
