from pathlib import Path

root = Path("supabase/migrations")
files = sorted(root.glob("*.sql"))
expected = [f"2026121100{i:02d}_" for i in range(3, 14)]
names = [p.name for p in files]
for prefix in expected:
    assert any(name.startswith(prefix) for name in names), f"Missing migration prefix {prefix}"
base = next(p.read_text(encoding="utf-8") for p in files if p.name.startswith("202612110003_"))
assert "create table public.school_memberships" in base
assert "create table public.learner_subject_enrolments" in base
assert "create table public.teacher_assignments" in base
assert "create table public.assessment_marks" in base
assert "create table public.learning_activities" in base
questions = base.split("create table public.activity_questions",1)[1].split(");",1)[0]
assert "answer_key" not in questions, "Correct answers must not be stored in learner-visible question rows"
all_sql = "\n".join(p.read_text(encoding="utf-8") for p in files)
for required in ["create table public.activity_answer_keys", "create table public.report_snapshots",
                 "create table public.attendance_records", "create or replace function public.calculate_subject_result",
                 "create policy marks_read_scoped", "create policy reports_read", "create or replace function public.can_mark_activity", "create policy learners_read_scoped", "create or replace function public.can_teacher_read_learner"]:
    assert required in all_sql, f"Missing schema contract: {required}"
print("ClassPilot schema contract checks passed.")
