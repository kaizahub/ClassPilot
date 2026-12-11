# ClassPilot — School Operating System

ClassPilot is being developed as a configurable, multi-tenant school management and academic intelligence platform. The current branch contains an interactive browser preview and the first Supabase/PostgreSQL schema foundation.

## Open the preview

Open `index.html` in a browser. The current preview is a single-file HTML/CSS/JavaScript application and requires no build step. It stores demonstration records in the browser's local storage.

**Important:** this is not yet a production school information system. The preview has no real authentication, server-side authorisation, secure tenant isolation, live database, SMS, payments, file storage or production report publishing. Do not enter real learner data or treat the local preview as a live school system.

## Current preview modules

- School overview and activity summaries
- Learner registry, classes/streams and staff records
- Assessment setup and local mark entry
- Gradebook, CSV exports and printable report summary
- Competency-oriented learning activity studio with multiple activity formats
- Attendance register preview
- Administration and delegated-permission design
- School identity and academic configuration preview

The preview supports adding, editing and deleting illustrative records in the current browser. It is intentionally labelled as a preview: the role and permission descriptions are not security controls.

## Database foundation

Supabase/PostgreSQL migrations are in `supabase/migrations/`:

1. `202612110003_classpilot_platform_foundation.sql` — multi-tenant schools, profiles, memberships, permissions, configurable education levels, grade levels, classes, subjects, optional learner subject enrolment, teacher assignments, assessments, marks, activities, questions, submissions, report snapshots and audit events.
2. `202612110004_security_hardening.sql` — protects platform-role and school-admin assignment boundaries; separates correct answers from learner-visible question data.
3. `202612110005_tenant_read_controls.sql` — replaces broad tenant reads on sensitive academic data with scoped policies and adds attendance records.
4. `202612110006_results_integrity.sql` — validates subject enrolment on mark writes, protects published report snapshots and provides a weighted result calculation function.
5. `202612110007_permission_and_activity_scope.sql` — prevents delegation of platform-only permissions and restricts learner activity access to enrolled subjects.
6. `202612110008_trusted_provisioning_guards.sql` — protects platform-owner memberships and permits trusted server-side provisioning.
7. `202612110009_result_and_submission_protection.sql` — restricts unpublished results and protects marking metadata.
8. `202612110010_marking_insert_guards.sql` — prevents learner self-marking and unauthorised moderation metadata on inserts.
9. `202612110011_teacher_activity_scope.sql` — restricts learner submission marking and private answer access to authorised staff and assigned teachers.
10. `202612110012_teacher_roster_visibility.sql` — allows teachers read-only access to learners in their assigned classes.
11. `202612110013_teacher_roster_rls_helper.sql` — avoids recursive RLS evaluation in assigned-roster access.

Review the migrations as a complete sequence before applying them. The schema is a foundation, not a complete deployment package. The CI workflow checks HTML/inline JavaScript, academic calculation rules, schema contracts, applies every migration to PostgreSQL 16, and runs tenant-isolation/privacy smoke tests. Authentication provisioning, storage policies, secure server-side workflows, notification delivery, billing, backup/restore, monitoring and integration tests remain to be implemented.

## Core academic rules

- A teacher's mark-entry scope is limited to assigned class-subjects.
- A learner's report includes only subjects in the learner's active subject enrolments.
- Optional subjects are modelled separately from compulsory subjects.
- An assessment stores its own maximum score, contribution weight, class-subject and term.
- A result is returned only when the closed/approved components total 100% and every component has a mark.
- Correct answers must not be exposed in learner-readable question records.
- Published report snapshots are intended to be immutable.

## Development

Use a local static server if you prefer:

```bash
python -m http.server 8000
```

Then visit `http://localhost:8000`.

For database work, use a disposable Supabase project first. Never commit `.env`, service-role keys, database passwords or real learner information.

## Product direction

See [Product specification](docs/PRODUCT_SPEC.md), [Security and deployment](docs/SECURITY_AND_DEPLOYMENT.md), and [Implementation roadmap](docs/IMPLEMENTATION_ROADMAP.md).
