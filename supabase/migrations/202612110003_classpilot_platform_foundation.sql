-- ClassPilot foundation: tenant isolation, configurable academics, assessment and competency learning.
-- Apply only to a fresh Supabase project after reviewing SECURITY_AND_DEPLOYMENT.md.
begin;
create extension if not exists pgcrypto;
create type public.platform_role as enum ('MASTER_SUPER_ADMIN','MEMBER');
create type public.membership_role as enum ('SCHOOL_ADMIN','TEACHER','LEARNER','PARENT','FINANCE_OFFICER','EXAM_OFFICER','LIBRARIAN','CUSTOM');
create type public.record_state as enum ('ACTIVE','INACTIVE','SUSPENDED','ARCHIVED');
create type public.assessment_state as enum ('DRAFT','PUBLISHED','CLOSED','MARKING','APPROVED');
create type public.submission_state as enum ('DRAFT','SUBMITTED','LATE','RETURNED','MARKED');
create type public.question_kind as enum ('SINGLE_CHOICE','MULTIPLE_CHOICE','TRUE_FALSE','SHORT_ANSWER','STRUCTURED','ESSAY','FILE_UPLOAD','PRACTICAL','PROJECT','PORTFOLIO');
create type public.activity_kind as enum ('QUIZ','ASSIGNMENT','PRACTICAL','PROJECT','ACTIVITY_OF_INTEGRATION','PORTFOLIO','PERFORMANCE_TASK');

create table public.schools (
 id uuid primary key default gen_random_uuid(),
 name text not null check(length(trim(name)) between 2 and 180),
 slug text not null unique check(slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
 country_code char(2) not null default 'UG',
 timezone text not null default 'Africa/Kampala',
 logo_url text,
 brand_settings jsonb not null default '{}'::jsonb,
 configuration jsonb not null default '{}'::jsonb,
 state public.record_state not null default 'ACTIVE',
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create table public.user_profiles (
 user_id uuid primary key references auth.users(id) on delete cascade,
 display_name text not null default '',
 phone text,
 platform_role public.platform_role not null default 'MEMBER',
 active_school_id uuid references public.schools(id) on delete set null,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create table public.school_memberships (
 id uuid primary key default gen_random_uuid(),
 school_id uuid not null references public.schools(id) on delete cascade,
 user_id uuid not null references auth.users(id) on delete cascade,
 role public.membership_role not null,
 state public.record_state not null default 'ACTIVE',
 joined_at timestamptz not null default now(),
 unique(school_id,user_id), unique(id,school_id)
);
create table public.permission_catalog (
 code text primary key,
 description text not null,
 platform_only boolean not null default false
);
insert into public.permission_catalog(code,description,platform_only) values
 ('school.manage','Manage school profile and academic configuration',false),
 ('users.manage','Invite and manage school members',false),
 ('permissions.delegate','Delegate permitted school permissions',false),
 ('learners.read','View learner records',false),('learners.write','Create and update learner records',false),
 ('classes.manage','Manage classes, streams and enrolments',false),
 ('subjects.manage','Manage subjects and curriculum options',false),
 ('assignments.manage','Assign teachers to class-subjects',false),
 ('assessments.manage','Create and publish assessments',false),
 ('marks.enter','Enter marks for assigned class-subjects',false),
 ('marks.moderate','Moderate and approve marks',false),
 ('reports.read','View report cards and transcripts',false),
 ('reports.publish','Publish official result snapshots',false),
 ('reports.print','Print and export report cards',false),
 ('activities.manage','Create and publish learning activities',false),
 ('submissions.mark','Mark learner submissions',false),
 ('attendance.manage','Record and manage attendance',false),
 ('audit.read','Review school audit events',false),
 ('platform.schools.manage','Provision and configure any school',true),
 ('platform.users.manage','Manage platform identities and memberships',true),
 ('platform.audit.read','Review platform-wide audit events',true)
on conflict do nothing;
create table public.membership_permissions (
 id uuid primary key default gen_random_uuid(),
 school_id uuid not null references public.schools(id) on delete cascade,
 membership_id uuid not null,
 permission_code text not null references public.permission_catalog(code),
 granted_by uuid not null references auth.users(id),
 expires_at timestamptz,
 created_at timestamptz not null default now(),
 foreign key(membership_id,school_id) references public.school_memberships(id,school_id) on delete cascade,
 unique(membership_id,permission_code)
);
create table public.academic_years (
 id uuid primary key default gen_random_uuid(), school_id uuid not null references public.schools(id) on delete cascade,
 name text not null, starts_on date not null, ends_on date not null, is_current boolean not null default false,
 check(ends_on>starts_on), unique(school_id,name), unique(id,school_id)
);
create unique index one_current_year_per_school on public.academic_years(school_id) where is_current;
create table public.academic_terms (
 id uuid primary key default gen_random_uuid(), school_id uuid not null references public.schools(id) on delete cascade,
 academic_year_id uuid not null, name text not null, starts_on date not null, ends_on date not null,
 check(ends_on>starts_on), foreign key(academic_year_id,school_id) references public.academic_years(id,school_id) on delete cascade,
 unique(id,school_id), unique(academic_year_id,name)
);
create table public.education_levels (
 id uuid primary key default gen_random_uuid(), school_id uuid not null references public.schools(id) on delete cascade,
 name text not null, sort_order int not null default 0, configuration jsonb not null default '{}'::jsonb,
 unique(id,school_id), unique(school_id,name)
);
create table public.grade_levels (
 id uuid primary key default gen_random_uuid(), school_id uuid not null references public.schools(id) on delete cascade,
 education_level_id uuid not null, name text not null, sort_order int not null default 0,
 foreign key(education_level_id,school_id) references public.education_levels(id,school_id) on delete cascade,
 unique(id,school_id), unique(education_level_id,name)
);
create table public.class_groups (
 id uuid primary key default gen_random_uuid(), school_id uuid not null references public.schools(id) on delete cascade,
 grade_level_id uuid not null, name text not null, academic_year_id uuid not null,
 stream_code text, capacity int check(capacity is null or capacity>0), state public.record_state not null default 'ACTIVE',
 foreign key(grade_level_id,school_id) references public.grade_levels(id,school_id),
 foreign key(academic_year_id,school_id) references public.academic_years(id,school_id),
 unique(id,school_id), unique(academic_year_id,name,stream_code)
);
create table public.subjects (
 id uuid primary key default gen_random_uuid(), school_id uuid not null references public.schools(id) on delete cascade,
 code text, name text not null, education_level_id uuid, is_optional boolean not null default false,
 configuration jsonb not null default '{}'::jsonb,
 foreign key(education_level_id,school_id) references public.education_levels(id,school_id),
 unique(id,school_id), unique(school_id,code)
);
create table public.class_subjects (
 id uuid primary key default gen_random_uuid(), school_id uuid not null references public.schools(id) on delete cascade,
 class_group_id uuid not null, subject_id uuid not null, is_compulsory boolean not null default true,
 contribution_plan jsonb not null default '{"components":[]}'::jsonb,
 foreign key(class_group_id,school_id) references public.class_groups(id,school_id) on delete cascade,
 foreign key(subject_id,school_id) references public.subjects(id,school_id),
 unique(id,school_id), unique(class_group_id,subject_id)
);
create table public.learners (
 id uuid primary key default gen_random_uuid(), school_id uuid not null references public.schools(id) on delete cascade,
 learner_number text not null, user_id uuid references auth.users(id) on delete set null,
 given_name text not null, family_name text not null, date_of_birth date, gender text,
 state public.record_state not null default 'ACTIVE', profile jsonb not null default '{}'::jsonb,
 created_at timestamptz not null default now(), unique(id,school_id), unique(school_id,learner_number)
);
create table public.class_enrolments (
 id uuid primary key default gen_random_uuid(), school_id uuid not null references public.schools(id) on delete cascade,
 learner_id uuid not null, class_group_id uuid not null, academic_year_id uuid not null,
 enrolled_at date not null default current_date, ended_at date,
 foreign key(learner_id,school_id) references public.learners(id,school_id),
 foreign key(class_group_id,school_id) references public.class_groups(id,school_id),
 foreign key(academic_year_id,school_id) references public.academic_years(id,school_id),
 check(ended_at is null or ended_at>=enrolled_at), unique(learner_id,academic_year_id)
);
create table public.learner_subject_enrolments (
 id uuid primary key default gen_random_uuid(), school_id uuid not null references public.schools(id) on delete cascade,
 learner_id uuid not null, class_subject_id uuid not null, state public.record_state not null default 'ACTIVE',
 foreign key(learner_id,school_id) references public.learners(id,school_id),
 foreign key(class_subject_id,school_id) references public.class_subjects(id,school_id),
 unique(learner_id,class_subject_id)
);
create table public.teacher_assignments (
 id uuid primary key default gen_random_uuid(), school_id uuid not null references public.schools(id) on delete cascade,
 membership_id uuid not null references public.school_memberships(id) on delete cascade,
 class_subject_id uuid not null, starts_on date not null default current_date, ends_on date,
 foreign key(class_subject_id,school_id) references public.class_subjects(id,school_id),
 check(ends_on is null or ends_on>=starts_on), unique(membership_id,class_subject_id,starts_on)
);
create table public.assessments (
 id uuid primary key default gen_random_uuid(), school_id uuid not null references public.schools(id) on delete cascade,
 class_subject_id uuid not null, term_id uuid not null, title text not null, kind public.activity_kind not null default 'QUIZ',
 maximum_score numeric(8,2) not null check(maximum_score>0), contribution_weight numeric(7,3) not null check(contribution_weight>=0 and contribution_weight<=100),
 state public.assessment_state not null default 'DRAFT', due_at timestamptz, created_by uuid not null references auth.users(id),
 published_at timestamptz, created_at timestamptz not null default now(),
 foreign key(class_subject_id,school_id) references public.class_subjects(id,school_id),
 foreign key(term_id,school_id) references public.academic_terms(id,school_id),
 unique(id,school_id)
);
create table public.assessment_marks (
 id uuid primary key default gen_random_uuid(), school_id uuid not null references public.schools(id) on delete cascade,
 assessment_id uuid not null, learner_id uuid not null, score numeric(8,2) check(score>=0),
 feedback text, entered_by uuid not null references auth.users(id), moderated_by uuid references auth.users(id),
 moderated_at timestamptz, updated_at timestamptz not null default now(),
 foreign key(assessment_id,school_id) references public.assessments(id,school_id),
 foreign key(learner_id,school_id) references public.learners(id,school_id),
 unique(assessment_id,learner_id)
);
create table public.learning_activities (
 id uuid primary key default gen_random_uuid(), school_id uuid not null references public.schools(id) on delete cascade,
 class_subject_id uuid not null, title text not null, instructions text not null default '',
 kind public.activity_kind not null, opens_at timestamptz, due_at timestamptz,
 state public.assessment_state not null default 'DRAFT', rubric jsonb not null default '[]'::jsonb,
 created_by uuid not null references auth.users(id), created_at timestamptz not null default now(),
 foreign key(class_subject_id,school_id) references public.class_subjects(id,school_id), unique(id,school_id)
);
create table public.activity_questions (
 id uuid primary key default gen_random_uuid(), school_id uuid not null references public.schools(id) on delete cascade,
 activity_id uuid not null, position int not null, prompt text not null, kind public.question_kind not null,
 points numeric(8,2) not null default 0 check(points>=0), options jsonb not null default '[]'::jsonb,
 rubric jsonb not null default '{}'::jsonb,
 foreign key(activity_id,school_id) references public.learning_activities(id,school_id) on delete cascade,
 unique(id,school_id), unique(activity_id,position)
);
create table public.activity_submissions (
 id uuid primary key default gen_random_uuid(), school_id uuid not null references public.schools(id) on delete cascade,
 activity_id uuid not null, learner_id uuid not null, state public.submission_state not null default 'DRAFT',
 submitted_at timestamptz, total_score numeric(8,2), marker_id uuid references auth.users(id), marked_at timestamptz,
 feedback text, created_at timestamptz not null default now(),
 foreign key(activity_id,school_id) references public.learning_activities(id,school_id),
 foreign key(learner_id,school_id) references public.learners(id,school_id),
 unique(id,school_id), unique(activity_id,learner_id)
);
create table public.submission_answers (
 id uuid primary key default gen_random_uuid(), school_id uuid not null references public.schools(id) on delete cascade,
 submission_id uuid not null, question_id uuid not null, answer jsonb not null default '{}'::jsonb,
 awarded_score numeric(8,2), marker_feedback text, auto_marked boolean not null default false,
 foreign key(submission_id,school_id) references public.activity_submissions(id,school_id) on delete cascade,
 foreign key(question_id,school_id) references public.activity_questions(id,school_id), unique(submission_id,question_id)
);
create table public.report_snapshots (
 id uuid primary key default gen_random_uuid(), school_id uuid not null references public.schools(id) on delete cascade,
 learner_id uuid not null, term_id uuid not null, version int not null default 1,
 payload jsonb not null, published_by uuid references auth.users(id), published_at timestamptz,
 created_at timestamptz not null default now(),
 foreign key(learner_id,school_id) references public.learners(id,school_id),
 foreign key(term_id,school_id) references public.academic_terms(id,school_id), unique(learner_id,term_id,version)
);
create table public.audit_events (
 id bigint generated always as identity primary key, school_id uuid references public.schools(id) on delete set null,
 actor_id uuid references auth.users(id) on delete set null, action text not null, entity_type text not null,
 entity_id text, details jsonb not null default '{}'::jsonb, created_at timestamptz not null default now()
);
create index learners_school_name_idx on public.learners(school_id,family_name,given_name);
create index enrolments_school_class_idx on public.class_enrolments(school_id,class_group_id);
create index marks_assessment_idx on public.assessment_marks(school_id,assessment_id);
create index assignments_member_idx on public.teacher_assignments(school_id,membership_id);
create index audit_school_created_idx on public.audit_events(school_id,created_at desc);

create or replace function public.is_platform_admin() returns boolean language sql stable security definer set search_path=public as $$
 select exists(select 1 from public.user_profiles p where p.user_id=auth.uid() and p.platform_role='MASTER_SUPER_ADMIN');
$$;
create or replace function public.current_school_id() returns uuid language sql stable security definer set search_path=public as $$
 select p.active_school_id from public.user_profiles p join public.school_memberships m on m.user_id=p.user_id and m.school_id=p.active_school_id and m.state='ACTIVE'
 where p.user_id=auth.uid() limit 1;
$$;
create or replace function public.has_school_role(target_school uuid, allowed public.membership_role[]) returns boolean
language sql stable security definer set search_path=public as $$
 select public.is_platform_admin() or exists(select 1 from public.school_memberships m where m.school_id=target_school and m.user_id=auth.uid() and m.state='ACTIVE' and m.role=any(allowed));
$$;
create or replace function public.has_permission(target_school uuid, permission text) returns boolean
language sql stable security definer set search_path=public as $$
 select public.is_platform_admin() or exists(
  select 1 from public.school_memberships m
  left join public.membership_permissions mp on mp.membership_id=m.id and mp.permission_code=permission and (mp.expires_at is null or mp.expires_at>now())
  where m.school_id=target_school and m.user_id=auth.uid() and m.state='ACTIVE'
  and (m.role='SCHOOL_ADMIN' or mp.id is not null)
 );
$$;
create or replace function public.is_assigned_teacher(target_school uuid, target_class_subject uuid) returns boolean
language sql stable security definer set search_path=public as $$
 select exists(select 1 from public.school_memberships m join public.teacher_assignments ta on ta.membership_id=m.id
 where m.school_id=target_school and m.user_id=auth.uid() and m.state='ACTIVE' and m.role='TEACHER'
 and ta.class_subject_id=target_class_subject and ta.starts_on<=current_date and (ta.ends_on is null or ta.ends_on>=current_date));
$$;

alter table public.schools enable row level security;
alter table public.user_profiles enable row level security;
alter table public.school_memberships enable row level security;
alter table public.membership_permissions enable row level security;
do $$ declare t text; begin
 foreach t in array array['academic_years','academic_terms','education_levels','grade_levels','class_groups','subjects','class_subjects','learners','class_enrolments','learner_subject_enrolments','teacher_assignments','assessments','assessment_marks','learning_activities','activity_questions','activity_submissions','submission_answers','report_snapshots','audit_events'] loop
  execute format('alter table public.%I enable row level security',t);
 end loop;
end $$;
create policy schools_read_member on public.schools for select using (public.is_platform_admin() or id=public.current_school_id());
create policy schools_platform_all on public.schools for all using (public.is_platform_admin()) with check(public.is_platform_admin());
create policy profiles_self_read on public.user_profiles for select using(user_id=auth.uid() or public.is_platform_admin());
create policy profiles_self_update on public.user_profiles for update using(user_id=auth.uid()) with check(user_id=auth.uid());
create policy memberships_school_read on public.school_memberships for select using(school_id=public.current_school_id() or public.is_platform_admin());
create policy memberships_admin_manage on public.school_memberships for all using(public.has_permission(school_id,'users.manage')) with check(public.has_permission(school_id,'users.manage'));
create policy permissions_read on public.membership_permissions for select using(school_id=public.current_school_id() or public.is_platform_admin());
create policy permissions_delegate on public.membership_permissions for all using(public.has_permission((select school_id from public.school_memberships where id=membership_id),'permissions.delegate')) with check(public.has_permission((select school_id from public.school_memberships where id=membership_id),'permissions.delegate'));

do $$ declare t text; begin
 foreach t in array array['academic_years','academic_terms','education_levels','grade_levels','class_groups','subjects','class_subjects','learners','class_enrolments','learner_subject_enrolments','teacher_assignments','assessments','assessment_marks','learning_activities','activity_questions','activity_submissions','submission_answers','report_snapshots','audit_events'] loop
  execute format('create policy tenant_select on public.%I for select using (school_id=public.current_school_id() or public.is_platform_admin())',t);
 end loop;
end $$;
create policy academic_years_manage on public.academic_years for all using(public.has_permission(school_id,'school.manage')) with check(public.has_permission(school_id,'school.manage'));
create policy terms_manage on public.academic_terms for all using(public.has_permission(school_id,'school.manage')) with check(public.has_permission(school_id,'school.manage'));
create policy levels_manage on public.education_levels for all using(public.has_permission(school_id,'school.manage')) with check(public.has_permission(school_id,'school.manage'));
create policy grades_manage on public.grade_levels for all using(public.has_permission(school_id,'school.manage')) with check(public.has_permission(school_id,'school.manage'));
create policy classes_manage on public.class_groups for all using(public.has_permission(school_id,'classes.manage')) with check(public.has_permission(school_id,'classes.manage'));
create policy subjects_manage on public.subjects for all using(public.has_permission(school_id,'subjects.manage')) with check(public.has_permission(school_id,'subjects.manage'));
create policy class_subjects_manage on public.class_subjects for all using(public.has_permission(school_id,'subjects.manage')) with check(public.has_permission(school_id,'subjects.manage'));
create policy learners_manage on public.learners for all using(public.has_permission(school_id,'learners.write')) with check(public.has_permission(school_id,'learners.write'));
create policy enrolments_manage on public.class_enrolments for all using(public.has_permission(school_id,'learners.write')) with check(public.has_permission(school_id,'learners.write'));
create policy learner_options_manage on public.learner_subject_enrolments for all using(public.has_permission(school_id,'learners.write')) with check(public.has_permission(school_id,'learners.write'));
create policy teacher_assignments_manage on public.teacher_assignments for all using(public.has_permission(school_id,'assignments.manage')) with check(public.has_permission(school_id,'assignments.manage'));
create policy assessments_read_manage on public.assessments for all using(public.has_permission(school_id,'assessments.manage') or public.is_assigned_teacher(school_id,class_subject_id)) with check(public.has_permission(school_id,'assessments.manage') or public.is_assigned_teacher(school_id,class_subject_id));
create policy marks_teacher_scope on public.assessment_marks for all using(public.has_permission(school_id,'marks.moderate') or (public.has_permission(school_id,'marks.enter') and exists(select 1 from public.assessments a where a.id=assessment_id and public.is_assigned_teacher(school_id,a.class_subject_id)))) with check(public.has_permission(school_id,'marks.moderate') or (public.has_permission(school_id,'marks.enter') and exists(select 1 from public.assessments a where a.id=assessment_id and public.is_assigned_teacher(school_id,a.class_subject_id))));
create policy activities_manage on public.learning_activities for all using(public.has_permission(school_id,'activities.manage') or public.is_assigned_teacher(school_id,class_subject_id)) with check(public.has_permission(school_id,'activities.manage') or public.is_assigned_teacher(school_id,class_subject_id));
create policy questions_manage on public.activity_questions for all using(public.has_permission(school_id,'activities.manage') or exists(select 1 from public.learning_activities a where a.id=activity_id and public.is_assigned_teacher(school_id,a.class_subject_id))) with check(public.has_permission(school_id,'activities.manage') or exists(select 1 from public.learning_activities a where a.id=activity_id and public.is_assigned_teacher(school_id,a.class_subject_id)));
create policy submissions_staff_read on public.activity_submissions for select using(public.has_permission(school_id,'submissions.mark') or learner_id in (select id from public.learners where user_id=auth.uid() and school_id=activity_submissions.school_id));
create policy submissions_learner_insert on public.activity_submissions for insert with check(learner_id in (select id from public.learners where user_id=auth.uid() and school_id=activity_submissions.school_id));
create policy submissions_learner_update on public.activity_submissions for update using(learner_id in (select id from public.learners where user_id=auth.uid() and school_id=activity_submissions.school_id) and state in ('DRAFT','RETURNED')) with check(learner_id in (select id from public.learners where user_id=auth.uid() and school_id=activity_submissions.school_id));
create policy submissions_mark on public.activity_submissions for update using(public.has_permission(school_id,'submissions.mark')) with check(public.has_permission(school_id,'submissions.mark'));
create policy answers_read on public.submission_answers for select using(public.has_permission(school_id,'submissions.mark') or exists(select 1 from public.activity_submissions s join public.learners l on l.id=s.learner_id where s.id=submission_id and l.user_id=auth.uid()));
create policy answers_learner_write on public.submission_answers for all using(exists(select 1 from public.activity_submissions s join public.learners l on l.id=s.learner_id where s.id=submission_id and l.user_id=auth.uid() and s.state in ('DRAFT','RETURNED'))) with check(exists(select 1 from public.activity_submissions s join public.learners l on l.id=s.learner_id where s.id=submission_id and l.user_id=auth.uid() and s.state in ('DRAFT','RETURNED')));
create policy answers_mark on public.submission_answers for all using(public.has_permission(school_id,'submissions.mark')) with check(public.has_permission(school_id,'submissions.mark'));
create policy reports_read on public.report_snapshots for select using(public.has_permission(school_id,'reports.read') or learner_id in(select id from public.learners where user_id=auth.uid()));
create policy reports_publish on public.report_snapshots for insert with check(public.has_permission(school_id,'reports.publish'));
create policy audit_read on public.audit_events for select using(public.has_permission(school_id,'audit.read') or public.is_platform_admin());
create policy audit_insert on public.audit_events for insert with check(actor_id=auth.uid() or public.is_platform_admin());

commit;
