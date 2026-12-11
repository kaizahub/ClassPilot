-- Enforce same class-subject enrolment on marks and preserve published report snapshots.
begin;
create or replace function public.validate_assessment_mark_enrolment() returns trigger
language plpgsql security definer set search_path=public as $$
declare target_class_subject uuid;
begin
 select a.class_subject_id into target_class_subject from public.assessments a
 where a.id=new.assessment_id and a.school_id=new.school_id;
 if target_class_subject is null then raise exception 'Assessment does not belong to this school'; end if;
 if not exists(select 1 from public.learner_subject_enrolments le
  where le.school_id=new.school_id and le.learner_id=new.learner_id
  and le.class_subject_id=target_class_subject and le.state='ACTIVE') then
  raise exception 'Learner is not enrolled in the assessed subject';
 end if;
 return new;
end $$;
drop trigger if exists validate_assessment_mark_enrolment on public.assessment_marks;
create trigger validate_assessment_mark_enrolment before insert or update on public.assessment_marks
 for each row execute function public.validate_assessment_mark_enrolment();

create or replace function public.protect_published_report_snapshot() returns trigger
language plpgsql security definer set search_path=public as $$
begin
 if old.published_at is not null and not public.is_platform_admin() then
  raise exception 'Published report snapshots are immutable';
 end if;
 if tg_op='DELETE' then return old; else return new; end if;
end $$;
drop trigger if exists protect_published_report_snapshot on public.report_snapshots;
create trigger protect_published_report_snapshot before update or delete on public.report_snapshots
 for each row execute function public.protect_published_report_snapshot();

-- A read-only result calculation. It returns a value only when all published
-- weighted components are marked and the configured contribution totals 100.
create or replace function public.calculate_subject_result(
 target_learner uuid, target_class_subject uuid, target_term uuid
) returns numeric language plpgsql stable security definer set search_path=public as $$
declare s uuid; total_weight numeric; earned numeric; required_count int; marked_count int;
begin
 select school_id into s from public.learners where id=target_learner;
 if s is null or not exists(select 1 from public.learner_subject_enrolments
  where learner_id=target_learner and class_subject_id=target_class_subject and school_id=s and state='ACTIVE') then
  raise exception 'Learner is not enrolled in this subject';
 end if;
 if not (public.has_permission(s,'reports.read') or public.has_permission(s,'marks.moderate')) then
  raise exception 'Not authorised to calculate this result';
 end if;
 select coalesce(sum(a.contribution_weight),0),count(*),count(m.id),
  coalesce(sum((m.score/a.maximum_score)*a.contribution_weight),0)
 into total_weight,required_count,marked_count,earned
 from public.assessments a left join public.assessment_marks m
  on m.assessment_id=a.id and m.learner_id=target_learner
 where a.school_id=s and a.class_subject_id=target_class_subject and a.term_id=target_term
 and a.state in ('CLOSED','APPROVED');
 if required_count=0 or total_weight<>100 or marked_count<>required_count then return null; end if;
 return round(earned,2);
end $$;
commit;
