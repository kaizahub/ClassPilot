-- Close insert-time self-marking and self-moderation edge cases.
begin;
create or replace function public.protect_assessment_mark_fields() returns trigger
language plpgsql security definer set search_path=public as $$
begin
 if tg_op='INSERT' then
  if auth.uid() is not null then
   new.entered_by:=auth.uid();
   if not public.has_permission(new.school_id,'marks.moderate') then
    new.moderated_by:=null; new.moderated_at:=null;
   end if;
  end if;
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
create or replace function public.protect_submission_marking_fields() returns trigger
language plpgsql security definer set search_path=public as $$
begin
 if tg_op='INSERT' then
  if auth.uid() is not null and not public.has_permission(new.school_id,'submissions.mark') then
   if new.state='MARKED' then raise exception 'Learners cannot create marked submissions'; end if;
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
commit;
