-- Security hardening for the initial ClassPilot foundation migration.
begin;
-- Never expose correct answers in rows that learners can read.
alter table public.activity_questions drop column if exists answer_key;
create table public.activity_answer_keys (
 id uuid primary key default gen_random_uuid(),
 school_id uuid not null references public.schools(id) on delete cascade,
 question_id uuid not null,
 answer_key jsonb not null,
 created_at timestamptz not null default now(),
 foreign key(question_id,school_id) references public.activity_questions(id,school_id) on delete cascade,
 unique(question_id)
);
alter table public.activity_answer_keys enable row level security;
create policy answer_keys_staff_read on public.activity_answer_keys for select
 using(public.has_permission(school_id,'submissions.mark') or exists(
  select 1 from public.activity_questions q join public.learning_activities a on a.id=q.activity_id
  where q.id=question_id and q.school_id=activity_answer_keys.school_id
  and public.is_assigned_teacher(a.school_id,a.class_subject_id)
 ));
create policy answer_keys_staff_manage on public.activity_answer_keys for all
 using(public.has_permission(school_id,'activities.manage') or exists(
  select 1 from public.activity_questions q join public.learning_activities a on a.id=q.activity_id
  where q.id=question_id and q.school_id=activity_answer_keys.school_id
  and public.is_assigned_teacher(a.school_id,a.class_subject_id)
 ))
 with check(public.has_permission(school_id,'activities.manage') or exists(
  select 1 from public.activity_questions q join public.learning_activities a on a.id=q.activity_id
  where q.id=question_id and q.school_id=activity_answer_keys.school_id
  and public.is_assigned_teacher(a.school_id,a.class_subject_id)
 ));
-- Learners can only read questions belonging to published activities. Staff may
-- read drafts within their assigned class-subject.
drop policy if exists tenant_select on public.activity_questions;
create policy questions_visible_to_learners_and_staff on public.activity_questions for select using(
 exists(select 1 from public.learning_activities a where a.id=activity_id and a.school_id=activity_questions.school_id
  and a.school_id=public.current_school_id() and a.state='PUBLISHED'
  and exists(select 1 from public.learners l where l.user_id=auth.uid() and l.school_id=a.school_id))
 or public.has_permission(school_id,'activities.manage')
 or exists(select 1 from public.learning_activities a where a.id=activity_id and public.is_assigned_teacher(a.school_id,a.class_subject_id))
);
-- A signed-in user must never self-assign platform privileges.
create or replace function public.protect_profile_privileges() returns trigger
language plpgsql security definer set search_path=public as $$
begin
 if auth.uid() is not null and not public.is_platform_admin() then
  if new.platform_role is distinct from old.platform_role then
   raise exception 'Only a platform administrator can change platform roles';
  end if;
  if new.user_id is distinct from old.user_id then
   raise exception 'Profile ownership cannot be changed';
  end if;
 end if;
 return new;
end $$;
drop trigger if exists protect_profile_privileges on public.user_profiles;
create trigger protect_profile_privileges before update on public.user_profiles
 for each row execute function public.protect_profile_privileges();
-- School administrators may manage ordinary memberships, but may not create
-- another School Admin or alter the platform owner. Platform provisioning only
-- should create or change SCHOOL_ADMIN memberships.
create or replace function public.protect_school_admin_memberships() returns trigger
language plpgsql security definer set search_path=public as $$
declare old_role public.membership_role; new_role public.membership_role; target_school uuid; target_user uuid;
begin
 if tg_op='DELETE' then old_role:=old.role; target_school:=old.school_id; target_user:=old.user_id;
 else new_role:=new.role; target_school:=new.school_id; target_user:=new.user_id;
 end if;
 if not public.is_platform_admin() then
  if tg_op='DELETE' and old_role='SCHOOL_ADMIN' then raise exception 'Only platform administration can remove a School Admin'; end if;
  if tg_op<>'DELETE' and new_role='SCHOOL_ADMIN' then raise exception 'Only platform administration can assign School Admin'; end if;
  if tg_op='UPDATE' and (new.user_id is distinct from old.user_id or new.school_id is distinct from old.school_id) then
   raise exception 'Membership ownership and tenant cannot be changed';
  end if;
 end if;
 return case when tg_op='DELETE' then old else new end;
end $$;
drop trigger if exists protect_school_admin_memberships on public.school_memberships;
create trigger protect_school_admin_memberships before insert or update or delete on public.school_memberships
 for each row execute function public.protect_school_admin_memberships();
commit;
