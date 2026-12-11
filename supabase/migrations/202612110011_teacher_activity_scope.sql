-- Enforce teacher assignment scope when viewing or marking learner submissions.
begin;
create or replace function public.can_mark_activity(target_school uuid, target_activity uuid) returns boolean
language sql stable security definer set search_path=public as $$
 select public.is_platform_admin() or (public.has_permission(target_school,'submissions.mark') and exists(
  select 1 from public.school_memberships m
  join public.learning_activities a on a.id=target_activity and a.school_id=target_school
  where m.school_id=target_school and m.user_id=auth.uid() and m.state='ACTIVE'
   and (
    m.role in ('SCHOOL_ADMIN','EXAM_OFFICER','CUSTOM')
    or (m.role='TEACHER' and public.is_assigned_teacher(target_school,a.class_subject_id))
   )
  ));
$$;
drop policy if exists submissions_staff_read on public.activity_submissions;
create policy submissions_staff_read on public.activity_submissions for select using(
 public.can_mark_activity(school_id,activity_id)
 or learner_id in(select id from public.learners where user_id=auth.uid() and school_id=activity_submissions.school_id)
);
drop policy if exists submissions_mark on public.activity_submissions;
create policy submissions_mark on public.activity_submissions for update
 using(public.can_mark_activity(school_id,activity_id))
 with check(public.can_mark_activity(school_id,activity_id));
drop policy if exists answers_read on public.submission_answers;
create policy answers_read on public.submission_answers for select using(
 exists(select 1 from public.activity_submissions s where s.id=submission_id
  and public.can_mark_activity(s.school_id,s.activity_id))
 or exists(select 1 from public.activity_submissions s join public.learners l on l.id=s.learner_id
  where s.id=submission_id and l.user_id=auth.uid() and s.school_id=submission_answers.school_id)
);
drop policy if exists answers_mark on public.submission_answers;
create policy answers_mark on public.submission_answers for all using(
 exists(select 1 from public.activity_submissions s where s.id=submission_id
  and public.can_mark_activity(s.school_id,s.activity_id))
) with check(
 exists(select 1 from public.activity_submissions s where s.id=submission_id
  and public.can_mark_activity(s.school_id,s.activity_id))
);
drop policy if exists answer_keys_staff_read on public.activity_answer_keys;
create policy answer_keys_staff_read on public.activity_answer_keys for select using(
 public.has_permission(school_id,'activities.manage') or exists(
  select 1 from public.activity_questions q join public.learning_activities a on a.id=q.activity_id
  where q.id=question_id and q.school_id=activity_answer_keys.school_id
  and public.can_mark_activity(a.school_id,a.id)
 )
);
commit;
