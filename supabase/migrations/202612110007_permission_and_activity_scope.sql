-- Final policy tightening: prevent platform-permission delegation and restrict
-- learner-facing activity/question visibility to the learner's own enrolments.
begin;
create or replace function public.has_permission(target_school uuid, permission text) returns boolean
language sql stable security definer set search_path=public as $$
 select public.is_platform_admin() or exists(
  select 1 from public.school_memberships m
  left join public.membership_permissions mp on mp.membership_id=m.id
   and mp.permission_code=permission and (mp.expires_at is null or mp.expires_at>now())
  join public.permission_catalog pc on pc.code=permission and pc.platform_only=false
  where m.school_id=target_school and m.user_id=auth.uid() and m.state='ACTIVE'
  and (m.role='SCHOOL_ADMIN' or mp.id is not null)
 );
$$;
-- School users must never create client-authored audit records. Trusted server
-- functions using the service role write audit events after validating actions.
drop policy if exists audit_insert on public.audit_events;
-- Ensure learner visibility is based on an active subject enrolment.
drop policy if exists questions_visible_to_learners_and_staff on public.activity_questions;
create policy questions_visible_to_learners_and_staff on public.activity_questions for select using(
 exists(select 1 from public.learning_activities a
  join public.learner_subject_enrolments le on le.class_subject_id=a.class_subject_id
   and le.school_id=a.school_id and le.state='ACTIVE'
  join public.learners l on l.id=le.learner_id and l.school_id=le.school_id
  where a.id=activity_id and a.school_id=activity_questions.school_id
   and a.school_id=public.current_school_id() and a.state='PUBLISHED' and l.user_id=auth.uid())
 or public.has_permission(school_id,'activities.manage')
 or exists(select 1 from public.learning_activities a where a.id=activity_id
  and a.school_id=activity_questions.school_id and public.is_assigned_teacher(a.school_id,a.class_subject_id))
);
-- Make sure the enrolment correlation always references the outer tenant.
drop policy if exists enrolments_read_scoped on public.class_enrolments;
create policy enrolments_read_scoped on public.class_enrolments for select using(
 public.has_permission(school_id,'learners.read') or public.has_permission(school_id,'learners.write')
 or exists(select 1 from public.learners l where l.id=learner_id
  and l.school_id=class_enrolments.school_id and l.user_id=auth.uid())
 or exists(select 1 from public.teacher_assignments ta
  join public.school_memberships m on m.id=ta.membership_id
  join public.class_subjects cs on cs.id=ta.class_subject_id
  where m.user_id=auth.uid() and m.school_id=class_enrolments.school_id
   and cs.class_group_id=class_enrolments.class_group_id
   and ta.starts_on<=current_date and (ta.ends_on is null or ta.ends_on>=current_date))
);
commit;
