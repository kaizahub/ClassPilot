-- Protect learner-visible results and server-owned marking/publication metadata.
begin;
-- Learners only receive released report snapshots, not raw draft mark rows.
drop policy if exists reports_read on public.report_snapshots;
create policy reports_read on public.report_snapshots for select using(
 public.has_permission(school_id,'reports.read') or
 (published_at is not null and exists(select 1 from public.learners l
  where l.id=learner_id and l.school_id=report_snapshots.school_id and l.user_id=auth.uid()))
);
drop policy if exists reports_publish on public.report_snapshots;
drop policy if exists marks_read_scoped on public.assessment_marks;
create policy marks_read_scoped on public.assessment_marks for select using(
 public.has_permission(school_id,'marks.moderate') or public.has_permission(school_id,'reports.read')
 or exists(select 1 from public.assessments a where a.id=assessment_id and a.school_id=assessment_marks.school_id
  and public.is_assigned_teacher(a.school_id,a.class_subject_id))
);
-- Publishing is a trusted server workflow. Clients may not forge official snapshots.
-- Service-role operations bypass RLS and must create the corresponding audit event.

create or replace function public.protect_assessment_mark_fields() returns trigger
language plpgsql security definer set search_path=public as $$
begin
 if tg_op='INSERT' then
  if auth.uid() is not null then new.entered_by:=auth.uid(); end if;
  return new;
 end if;
 if auth.role()<>'service_role' and not public.is_platform_admin() then
  if new.school_id is distinct from old.school_id or new.assessment_id is distinct from old.assessment_id
   or new.learner_id is distinct from old.learner_id or new.entered_by is distinct from old.entered_by then
   raise exception 'Mark ownership and assessment scope cannot be changed';
  end if;
  if not public.has_permission(old.school_id,'marks.moderate') and
   (new.moderated_by is distinct from old.moderated_by or new.moderated_at is distinct from old.moderated_at) then
   raise exception 'Only an authorised moderator can change moderation metadata';
  end if;
 end if;
 return new;
end $$;
drop trigger if exists protect_assessment_mark_fields on public.assessment_marks;
create trigger protect_assessment_mark_fields before insert or update on public.assessment_marks
 for each row execute function public.protect_assessment_mark_fields();

create or replace function public.protect_submission_marking_fields() returns trigger
language plpgsql security definer set search_path=public as $$
begin
 if tg_op='INSERT' then
  if auth.uid() is not null and not public.has_permission(new.school_id,'submissions.mark') then
   new.total_score:=null; new.marker_id:=null; new.marked_at:=null; new.feedback:=null;
  end if;
  return new;
 end if;
 if auth.role()<>'service_role' and not public.is_platform_admin()
  and not public.has_permission(old.school_id,'submissions.mark') then
  if new.school_id is distinct from old.school_id or new.activity_id is distinct from old.activity_id
   or new.learner_id is distinct from old.learner_id or new.total_score is distinct from old.total_score
   or new.marker_id is distinct from old.marker_id or new.marked_at is distinct from old.marked_at
   or new.feedback is distinct from old.feedback then
   raise exception 'Learners cannot change marking metadata';
  end if;
  if new.state='MARKED' then raise exception 'Learners cannot mark their own submissions'; end if;
 end if;
 return new;
end $$;
drop trigger if exists protect_submission_marking_fields on public.activity_submissions;
create trigger protect_submission_marking_fields before insert or update on public.activity_submissions
 for each row execute function public.protect_submission_marking_fields();

create or replace function public.protect_submission_answer_fields() returns trigger
language plpgsql security definer set search_path=public as $$
begin
 if tg_op='INSERT' then
  if auth.uid() is not null and not public.has_permission(new.school_id,'submissions.mark') then
   new.awarded_score:=null; new.marker_feedback:=null; new.auto_marked:=false;
  end if;
  return new;
 end if;
 if auth.role()<>'service_role' and not public.is_platform_admin()
  and not public.has_permission(old.school_id,'submissions.mark') then
  if new.school_id is distinct from old.school_id or new.submission_id is distinct from old.submission_id
   or new.question_id is distinct from old.question_id or new.awarded_score is distinct from old.awarded_score
   or new.marker_feedback is distinct from old.marker_feedback or new.auto_marked is distinct from old.auto_marked then
   raise exception 'Learners cannot change marking fields or answer ownership';
  end if;
 end if;
 return new;
end $$;
drop trigger if exists protect_submission_answer_fields on public.submission_answers;
create trigger protect_submission_answer_fields before insert or update on public.submission_answers
 for each row execute function public.protect_submission_answer_fields();

-- Permit School Admins to update tenant branding/settings without permitting
-- tenant suspension, slug reassignment or platform-owned state changes.
create policy schools_school_admin_update on public.schools for update
 using(public.has_permission(id,'school.manage')) with check(public.has_permission(id,'school.manage'));
create or replace function public.protect_school_platform_fields() returns trigger
language plpgsql security definer set search_path=public as $$
begin
 if auth.role()<>'service_role' and not public.is_platform_admin() then
  if new.id is distinct from old.id or new.slug is distinct from old.slug
   or new.state is distinct from old.state then
   raise exception 'Only platform administration can change tenant identity or state';
  end if;
 end if;
 return new;
end $$;
drop trigger if exists protect_school_platform_fields on public.schools;
create trigger protect_school_platform_fields before update on public.schools
 for each row execute function public.protect_school_platform_fields();

create or replace function public.protect_permission_grants() returns trigger
language plpgsql security definer set search_path=public as $$
declare target_school uuid; permission_code_value text;
begin
 if tg_op='DELETE' then
  select school_id into target_school from public.school_memberships where id=old.membership_id;
  permission_code_value:=old.permission_code;
 else
  select school_id into target_school from public.school_memberships where id=new.membership_id;
  permission_code_value:=new.permission_code;
 end if;
 if exists(select 1 from public.permission_catalog where permission_catalog.code=permission_code_value and platform_only) then
  raise exception 'Platform-only permissions cannot be delegated to school members';
 end if;
 if tg_op='INSERT' and auth.uid() is not null then new.granted_by:=auth.uid(); return new; end if;
 if tg_op='DELETE' then return old; else return new; end if;
end $$;
drop trigger if exists protect_permission_grants on public.membership_permissions;
create trigger protect_permission_grants before insert or update or delete on public.membership_permissions
 for each row execute function public.protect_permission_grants();
commit;
