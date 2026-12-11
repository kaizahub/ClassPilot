# Implementation roadmap

## Foundation in this branch
- Responsive browser preview for school workflows.
- Tenant-oriented academic schema and configurable education structure.
- Individual learner subject enrolment and teacher-to-class-subject assignments.
- Assessment, marks, activities, submissions, answer-key and report-snapshot models.
- Initial RLS policies and follow-up security hardening migrations.
- Attendance data model and weighted result calculation function.

## Next milestones
1. **Backend integration:** Supabase client, Auth, session lifecycle, profile provisioning, school context and protected routes.
2. **Platform control plane:** Master Super Admin school provisioning, suspension, user governance and platform audit.
3. **School administration:** invitations, delegated permissions, membership lifecycle, curriculum setup and imports.
4. **Academic engine:** assessment authoring, assigned-teacher gradebook, validation, moderation, approval and grading scales.
5. **Competency learning:** activity builder, secure storage, learner submissions, server-side objective marking, rubrics, competency evidence and feedback.
6. **Reporting:** learner-subject aggregation, report templates, approval, immutable versioning, print/PDF and audit.
7. **Operations:** admissions, attendance, fees, timetable, library, transport, parent communications and notifications.
8. **Quality and release:** unit/integration/E2E tests, tenant-isolation tests, accessibility, performance, backups and monitoring.

## Release gates
A feature is not production-ready until its server workflow, RLS policies, validation, audit trail, failure states and automated tests are complete. A working UI control alone is not evidence of a secure backend capability.
