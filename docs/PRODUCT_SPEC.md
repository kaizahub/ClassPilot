# Product specification

## Objective
ClassPilot is a configurable school operating system for primary, secondary, vocational, college and university providers. One installation may host multiple schools and campuses. Each school configures its own academic structure, curriculum, terms, grading, branding and permission delegation.

## Personas and authority
- **Master Super Admin:** platform-wide school provisioning, platform identity governance, platform configuration and audit. School administrators cannot manage this account.
- **School Admin:** authority within one school, with explicit platform guardrails.
- **Delegated administrator:** receives only explicitly granted permissions, optionally with expiry.
- **Teacher:** accesses assigned class-subjects, authorised rosters, assessments and marking workflows only.
- **Examinations officer:** assessment schedules, moderation, result approval and permitted report operations.
- **Learner:** own enrolments, published activities, submissions and released results.
- **Parent/guardian:** future scoped access to linked learner information.

## Configurable academics
Education levels and grade levels are school-defined. Class groups belong to grade levels and academic years. Subjects are configurable; class-subject offerings distinguish compulsory from optional. Individual learner subject enrolments support electives and subject combinations.

## Assessment and results
Assessments belong to a class-subject and term, with a maximum score, contribution weight and lifecycle state. Teachers enter marks only for assigned class-subjects. Marks must be non-negative, not exceed the maximum, and belong to a learner actively enrolled in the assessed subject. Zero is valid; missing is not silently converted to zero.

A final result is withheld if approved/closed components do not total 100% or any required component is unmarked. Exemptions, resits, moderation, late marks, rounding and sign-off must be configured before publication. Official report cards are immutable snapshots with controlled versioning.

## Competency-based learning
Activity formats include quizzes, true/false, short answers, structured responses, essays, file uploads, practicals, projects, activities of integration, performance tasks and portfolios. Objective items may be auto-marked server-side after submission; open-ended work requires teacher marking against a rubric. Correct answer keys must never be exposed in learner-readable records.

A complete release includes authoring, attachments, learner submission, late-work rules, rubric marking, feedback, competency evidence, resubmission and progress reporting. The present browser preview demonstrates the activity catalogue only; it is not a secure online submission service.

## Other planned operations
Admissions and transfers; attendance; timetable; staff and leave; fees and receipts; library; transport; inventory; communications; parent portal; analytics; document management; audit; integrations and backups.

## Current boundary
The root `index.html` is an interactive local demonstration using browser storage. It is not connected to the SQL schema and is not secure for real learner records. Migrations establish a foundation, not a complete backend or production application.
