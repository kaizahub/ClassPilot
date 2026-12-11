-- RLS smoke tests against the local PostgreSQL/Supabase-auth shim.
select set_config('request.jwt.claim.role','service_role',false);
insert into auth.users(id) values
 ('10000000-0000-0000-0000-000000000001'),
 ('10000000-0000-0000-0000-000000000002'),
 ('10000000-0000-0000-0000-000000000003'),
 ('10000000-0000-0000-0000-000000000004'),
 ('10000000-0000-0000-0000-000000000005');
insert into public.schools(id,name,slug) values
 ('00000000-0000-0000-0000-000000000001','School One','school-one'),
 ('00000000-0000-0000-0000-000000000002','School Two','school-two');
insert into public.user_profiles(user_id,display_name,platform_role,active_school_id) values
 ('10000000-0000-0000-0000-000000000001','Admin','MEMBER','00000000-0000-0000-0000-000000000001'),
 ('10000000-0000-0000-0000-000000000002','Teacher','MEMBER','00000000-0000-0000-0000-000000000001'),
 ('10000000-0000-0000-0000-000000000003','Learner One','MEMBER','00000000-0000-0000-0000-000000000001'),
 ('10000000-0000-0000-0000-000000000004','Learner Two','MEMBER','00000000-0000-0000-0000-000000000001'),
 ('10000000-0000-0000-0000-000000000005','Outsider','MEMBER','00000000-0000-0000-0000-000000000002');
insert into public.school_memberships(id,school_id,user_id,role) values
 ('20000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000001','SCHOOL_ADMIN'),
 ('20000000-0000-0000-0000-000000000002','00000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000002','TEACHER'),
 ('20000000-0000-0000-0000-000000000003','00000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000003','LEARNER'),
 ('20000000-0000-0000-0000-000000000004','00000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-000000000004','LEARNER'),
 ('20000000-0000-0000-0000-000000000005','00000000-0000-0000-0000-000000000002','10000000-0000-0000-0000-000000000005','LEARNER');
insert into public.membership_permissions(school_id,membership_id,permission_code,granted_by) values
 ('00000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-000000000002','marks.enter','10000000-0000-0000-0000-000000000001'),
 ('00000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-000000000002','submissions.mark','10000000-0000-0000-0000-000000000001');
insert into public.academic_years(id,school_id,name,starts_on,ends_on,is_current) values
 ('30000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000001','2026','2026-01-01','2026-12-31',true);
insert into public.academic_terms(id,school_id,academic_year_id,name,starts_on,ends_on) values
 ('30000000-0000-0000-0000-000000000002','00000000-0000-0000-0000-000000000001','30000000-0000-0000-0000-000000000001','Term III','2026-09-01','2026-12-31');
insert into public.education_levels(id,school_id,name) values
 ('40000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000001','Secondary');
insert into public.grade_levels(id,school_id,education_level_id,name) values
 ('40000000-0000-0000-0000-000000000002','00000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-000000000001','Senior Four');
insert into public.class_groups(id,school_id,grade_level_id,name,academic_year_id) values
 ('50000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-000000000002','S.4 East','30000000-0000-0000-0000-000000000001'),
 ('50000000-0000-0000-0000-000000000002','00000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-000000000002','S.4 West','30000000-0000-0000-0000-000000000001');
insert into public.subjects(id,school_id,code,name) values
 ('60000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000001','CHEM','Chemistry');
insert into public.class_subjects(id,school_id,class_group_id,subject_id) values
 ('70000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000001','50000000-0000-0000-0000-000000000001','60000000-0000-0000-0000-000000000001'),
 ('70000000-0000-0000-0000-000000000002','00000000-0000-0000-0000-000000000001','50000000-0000-0000-0000-000000000002','60000000-0000-0000-0000-000000000001');
insert into public.learners(id,school_id,learner_number,user_id,given_name,family_name) values
 ('80000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000001','L001','10000000-0000-0000-0000-000000000003','Amina','One'),
 ('80000000-0000-0000-0000-000000000002','00000000-0000-0000-0000-000000000001','L002','10000000-0000-0000-0000-000000000004','Brian','Two');
insert into public.class_enrolments(school_id,learner_id,class_group_id,academic_year_id) values
 ('00000000-0000-0000-0000-000000000001','80000000-0000-0000-0000-000000000001','50000000-0000-0000-0000-000000000001','30000000-0000-0000-0000-000000000001'),
 ('00000000-0000-0000-0000-000000000001','80000000-0000-0000-0000-000000000002','50000000-0000-0000-0000-000000000002','30000000-0000-0000-0000-000000000001');
insert into public.learner_subject_enrolments(school_id,learner_id,class_subject_id) values
 ('00000000-0000-0000-0000-000000000001','80000000-0000-0000-0000-000000000001','70000000-0000-0000-0000-000000000001'),
 ('00000000-0000-0000-0000-000000000001','80000000-0000-0000-0000-000000000002','70000000-0000-0000-0000-000000000002');
insert into public.teacher_assignments(school_id,membership_id,class_subject_id) values
 ('00000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-000000000002','70000000-0000-0000-0000-000000000001');
insert into public.assessments(id,school_id,class_subject_id,term_id,title,maximum_score,contribution_weight,state,created_by) values
 ('90000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000001','70000000-0000-0000-0000-000000000001','30000000-0000-0000-0000-000000000002','Final test',100,100,'APPROVED','10000000-0000-0000-0000-000000000001');
insert into public.assessment_marks(school_id,assessment_id,learner_id,score,entered_by) values
 ('00000000-0000-0000-0000-000000000001','90000000-0000-0000-0000-000000000001','80000000-0000-0000-0000-000000000001',77,'10000000-0000-0000-0000-000000000001');
insert into public.report_snapshots(school_id,learner_id,term_id,payload,published_by,published_at) values
 ('00000000-0000-0000-0000-000000000001','80000000-0000-0000-0000-000000000001','30000000-0000-0000-0000-000000000002','{"learner":"Amina","result":77}','10000000-0000-0000-0000-000000000001',now());
insert into public.learning_activities(id,school_id,class_subject_id,title,instructions,kind,state,created_by) values
 ('91000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000001','70000000-0000-0000-0000-000000000001','Water quality quiz','Answer the questions','QUIZ','PUBLISHED','10000000-0000-0000-0000-000000000001');
insert into public.activity_questions(id,school_id,activity_id,position,prompt,kind,points,options) values
 ('91000000-0000-0000-0000-000000000002','00000000-0000-0000-0000-000000000001','91000000-0000-0000-0000-000000000001',1,'Which value is neutral?','SINGLE_CHOICE',1,'["pH 1","pH 7","pH 14"]');
insert into public.activity_answer_keys(school_id,question_id,answer_key) values
 ('00000000-0000-0000-0000-000000000001','91000000-0000-0000-0000-000000000002','{"correct":"pH 7"}');

grant usage on schema public, auth to authenticated;
grant select,insert,update,delete on all tables in schema public to authenticated;
grant usage,select on all sequences in schema public to authenticated;

set role authenticated;
select set_config('request.jwt.claim.role','authenticated',false);
select set_config('request.jwt.claim.sub','10000000-0000-0000-0000-000000000002',false);
do $$ declare n int; begin
 select count(*) into n from public.learners where school_id='00000000-0000-0000-0000-000000000001';
 if n<>1 then raise exception 'Teacher roster scope failed: expected 1 learner, found %',n; end if;
 select count(*) into n from public.schools where id='00000000-0000-0000-0000-000000000002';
 if n<>0 then raise exception 'Cross-tenant school isolation failed'; end if;
end $$;

select set_config('request.jwt.claim.sub','10000000-0000-0000-0000-000000000003',false);
do $$ declare n int; begin
 select count(*) into n from public.learners;
 if n<>1 then raise exception 'Learner self-record scope failed: expected 1 learner, found %',n; end if;
 select count(*) into n from public.assessment_marks;
 if n<>0 then raise exception 'Learners must not read raw unpublished mark rows'; end if;
 select count(*) into n from public.report_snapshots;
 if n<>1 then raise exception 'Learner must see own published report snapshot'; end if;
 select count(*) into n from public.activity_questions;
 if n<>1 then raise exception 'Learner must see questions for enrolled published activity'; end if;
 select count(*) into n from public.activity_answer_keys;
 if n<>0 then raise exception 'Learner must never read activity answer keys'; end if;
end $$;
reset role;
