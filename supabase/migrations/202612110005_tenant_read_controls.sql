-- Tenant-aware read policies for sensitive academic records and attendance.
begin;
-- Remove the broad same-school SELECT policy from sensitive records. Tenant
-- membership alone is not permission to read every learner's private data.
drop policy if exists tenant_select on public.learners;
drop policy if exists tenant_select on public.class_enrolments;
drop policy if exists tenant_select on public.learner_subject_enrolments;
drop policy if exists tenant_select on public.teacher_assignments;
drop policy if exists tenant_select on public.assessments;
drop policy if exists tenant_select on public.assessment_marks;
drop policy if exists tenant_select on public.learning_activities;
drop policy if exists tenant_select on public.activity_submissions;
drop policy if exists tenant_select on public.submission_answers;
drop policy if exists tenant_select on public.report_snapshots;
drop policy if exists tenant_select on public.audit_events;

create policy learners_read_scoped on public.learners for select using(
 public.has_permission(school_id,'learners.read') or public.has_permission(school_id,'learners.write')
 or user_id=auth.uid()
);
create policy enrolments_read_scoped on public.class_enrolments for select using(
 public.has_permission(school_id,'learners.read') or public.has_permission(school_id,'learners.write')
 or exists(select 1 from public.learners l where l.id=learner_id and l.school_id=school_id and l.user_id=auth.uid())
 or exists(select 1 from public.teacher_assignments ta join public.school_memberships m on m.id=ta.membership_id
  join public.class_subjects cs on cs.id=ta.class_subject_id
  where m.user_id=auth.uid() and m.school_id=class_enrolments.school_id and cs.class_group_id=class_enrolments.class_group_id
  and ta.starts_on<=current_date and (ta.ends_on is null or ta.ends_on>=current_date))
);
create policy learner_subjects_read_scoped on public.learner_subject_enrolments for select using(
 public.has_permission(school_id,'learners.read') or public.has_permission(school_id,'learners.write')
 or exists(select 1 from public.learners l where l.id=learner_id and l.school_id=learner_subject_enrolments.school_id and l.user_id=auth.uid())
 or public.is_assigned_teacher(school_id,class_subject_id)
);
create policy teacher_assignments_read_scoped on public.teacher_assignments for select using(
 public.has_permission(school_id,'assignments.manage') or exists(
  select 1 from public.school_memberships m where m.id=membership_id and m.user_id=auth.uid() and m.state='ACTIVE')
);
drop policy if exists assessments_read_manage on public.assessments;
create policy assessments_read_scoped on public.assessments for select using(
 public.has_permission(school_id,'assessments.manage') or public.is_assigned_teacher(school_id,class_subject_id)
 or (state in ('PUBLISHED','CLOSED','MARKING','APPROVED') and exists(
  select 1 from public.learner_subject_enrolments le join public.learners l on l.id=le.learner_id
  where le.class_subject_id=assessments.class_subject_id and le.school_id=assessments.school_id
  and l.user_id=auth.uid() and le.state='ACTIVE'))
);
create policy assessments_write_scoped on public.assessments for insert with check(
 public.has_permission(school_id,'assessments.manage') or public.is_assigned_teacher(school_id,class_subject_id)
);
create policy assessments_update_scoped on public.assessments for update using(
 public.has_permission(school_id,'assessments.manage') or public.is_assigned_teacher(school_id,class_subject_id)
) with check(public.has_permission(school_id,'assessments.manage') or public.is_assigned_teacher(school_id,class_subject_id));
create policy assessments_delete_scoped on public.assessments for delete using(public.has_permission(school_id,'assessments.manage'));

drop policy if exists marks_teacher_scope on public.assessment_marks;
create policy marks_read_scoped on public.assessment_marks for select using(
 public.has_permission(school_id,'marks.moderate') or public.has_permission(school_id,'reports.read')
 or exists(select 1 from public.learners l where l.id=learner_id and l.school_id=assessment_marks.school_id and l.user_id=auth.uid())
 or exists(select 1 from public.assessments a where a.id=assessment_id and public.is_assigned_teacher(school_id,a.class_subject_id))
);
create policy marks_insert_scoped on public.assessment_marks for insert with check(
 public.has_permission(school_id,'marks.moderate') or
 (public.has_permission(school_id,'marks.enter') and exists(select 1 from public.assessments a
  where a.id=assessment_id and a.school_id=assessment_marks.school_id and public.is_assigned_teacher(school_id,a.class_subject_id)))
);
create policy marks_update_scoped on public.assessment_marks for update using(
 public.has_permission(school_id,'marks.moderate') or
 (public.has_permission(school_id,'marks.enter') and exists(select 1 from public.assessments a
  where a.id=assessment_id and a.school_id=assessment_marks.school_id and public.is_assigned_teacher(school_id,a.class_subject_id)))
) with check(
 public.has_permission(school_id,'marks.moderate') or
 (public.has_permission(school_id,'marks.enter') and exists(select 1 from public.assessments a
  where a.id=assessment_id and a.school_id=assessment_marks.school_id and public.is_assigned_teacher(school_id,a.class_subject_id)))
);
create policy marks_delete_scoped on public.assessment_marks for delete using(public.has_permission(school_id,'marks.moderate'));

drop policy if exists activities_manage on public.learning_activities;
create policy activities_read_scoped on public.learning_activities for select using(
 public.has_permission(school_id,'activities.manage') or public.is_assigned_teacher(school_id,class_subject_id)
 or (state='PUBLISHED' and exists(select 1 from public.learner_subject_enrolments le join public.learners l on l.id=le.learner_id
  where le.class_subject_id=learning_activities.class_subject_id and le.school_id=learning_activities.school_id
  and l.user_id=auth.uid() and le.state='ACTIVE'))
);
create policy activities_insert_scoped on public.learning_activities for insert with check(
 public.has_permission(school_id,'activities.manage') or public.is_assigned_teacher(school_id,class_subject_id));
create policy activities_update_scoped on public.learning_activities for update using(
 public.has_permission(school_id,'activities.manage') or public.is_assigned_teacher(school_id,class_subject_id))
 with check(public.has_permission(school_id,'activities.manage') or public.is_assigned_teacher(school_id,class_subject_id));
create policy activities_delete_scoped on public.learning_activities for delete using(public.has_permission(school_id,'activities.manage'));

-- Tighten learner submissions to published activities in their enrolled subject.
drop policy if exists submissions_learner_insert on public.activity_submissions;
drop policy if exists submissions_learner_update on public.activity_submissions;
create policy submissions_learner_insert on public.activity_submissions for insert with check(
 exists(select 1 from public.learners l join public.learner_subject_enrolments le
  on le.learner_id=l.id and le.school_id=l.school_id
  join public.learning_activities a on a.class_subject_id=le.class_subject_id and a.school_id=le.school_id
  where l.id=learner_id and l.user_id=auth.uid() and l.school_id=activity_submissions.school_id
  and a.id=activity_id and a.state='PUBLISHED' and le.state='ACTIVE')
);
create policy submissions_learner_update on public.activity_submissions for update using(
 exists(select 1 from public.learners l where l.id=learner_id and l.user_id=auth.uid() and l.school_id=activity_submissions.school_id)
 and state in ('DRAFT','RETURNED')
) with check(
 exists(select 1 from public.learners l where l.id=learner_id and l.user_id=auth.uid() and l.school_id=activity_submissions.school_id)
 and state in ('DRAFT','SUBMITTED','LATE','RETURNED')
);
-- Keep answer rows private to the submitting learner and authorised markers.
drop policy if exists answers_learner_write on public.submission_answers;
create policy answers_learner_write on public.submission_answers for all using(
 exists(select 1 from public.activity_submissions s join public.learners l on l.id=s.learner_id
  where s.id=submission_id and s.school_id=submission_answers.school_id and l.user_id=auth.uid()
  and s.state in ('DRAFT','RETURNED'))
) with check(
 exists(select 1 from public.activity_submissions s join public.learners l on l.id=s.learner_id
  where s.id=submission_id and s.school_id=submission_answers.school_id and l.user_id=auth.uid()
  and s.state in ('DRAFT','RETURNED'))
);
-- The generic tenant SELECT policy was removed above; these existing specific
-- policies now govern reports and audit events without cross-learner disclosure.

-- Attendance is a first-class record, unique per learner and school-day.
create table public.attendance_records (
 id uuid primary key default gen_random_uuid(), school_id uuid not null references public.schools(id) on delete cascade,
 learner_id uuid not null, class_group_id uuid not null, attendance_date date not null,
 status text not null check(status in ('PRESENT','ABSENT','LATE','EXCUSED')),
 notes text, recorded_by uuid not null references auth.users(id), recorded_at timestamptz not null default now(),
 foreign key(learner_id,school_id) references public.learners(id,school_id),
 foreign key(class_group_id,school_id) references public.class_groups(id,school_id),
 unique(learner_id,attendance_date)
);
alter table public.attendance_records enable row level security;
create policy attendance_read_scoped on public.attendance_records for select using(
 public.has_permission(school_id,'attendance.manage') or
 exists(select 1 from public.learners l where l.id=learner_id and l.user_id=auth.uid()) or
 exists(select 1 from public.teacher_assignments ta join public.school_memberships m on m.id=ta.membership_id
  join public.class_subjects cs on cs.id=ta.class_subject_id where m.user_id=auth.uid() and m.school_id=attendance_records.school_id
  and cs.class_group_id=attendance_records.class_group_id)
);
create policy attendance_write_scoped on public.attendance_records for all using(
 public.has_permission(school_id,'attendance.manage')
) with check(public.has_permission(school_id,'attendance.manage'));
-- Correct trigger return semantics for profile and membership protection.
create or replace function public.protect_school_admin_memberships() returns trigger
language plpgsql security definer set search_path=public as $$
begin
 if not public.is_platform_admin() then
  if tg_op='DELETE' then
   if old.role='SCHOOL_ADMIN' then raise exception 'Only platform administration can remove a School Admin'; end if;
   return old;
  elsif tg_op='INSERT' then
   if new.role='SCHOOL_ADMIN' then raise exception 'Only platform administration can assign School Admin'; end if;
   return new;
  else
   if new.role='SCHOOL_ADMIN' then raise exception 'Only platform administration can assign School Admin'; end if;
   if new.user_id is distinct from old.user_id or new.school_id is distinct from old.school_id then
    raise exception 'Membership ownership and tenant cannot be changed';
   end if;
   return new;
  end if;
 end if;
 if tg_op='DELETE' then return old; else return new; end if;
end $$;
commit;
