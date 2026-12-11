# ClassPilot — School Management & Academic Intelligence System

A responsive, offline-first **front-end demonstration** of a multi-school academic management platform. The demo is plain HTML, CSS and JavaScript (ES modules), with a Supabase/PostgreSQL multi-tenant starter migration.

## Run the demo

1. Extract the ZIP.
2. Open the `SchoolOS` folder in VS Code.
3. Start a local static server (recommended): VS Code Live Server, or run `python -m http.server 8000` from this folder.
4. Visit `http://localhost:8000`.

Because this uses JavaScript modules, opening `index.html` directly with `file://` may be blocked by browser module security. Use a local server. No npm installation or internet connection is needed after the files are present; Google Fonts are optional and fall back to system fonts.

## Demo capabilities

- Responsive school workspace and teacher-oriented academic navigation.
- Dashboard, classes, learner registry, staff assignments, assessments, mark entry, grading scheme, report-card preview and analytics.
- Score entry validates numeric values against each assessment maximum; zero is a valid score and blank is not silently treated as zero.
- Subject-teacher assignment model in the demo; learners are filtered by their individually selected subject enrolments.
- Optional subjects and per-learner elective selection, useful for A-Level combinations such as PCM/ICT and PCB/Geography.
- Weighted assessment structure and CSV export.
- Report-card preview consolidates subjects selected by each learner. It is explicitly marked as a demo and not an official result.
- Local browser persistence for demonstration only.
- Workspace switcher illustrates the tenant concept. It is **not** a security boundary and the demo data is not a production tenant-isolation implementation.

## Important production boundary

This ZIP is a substantial UI prototype and database starting point, not a finished production school ERP. The browser-only demo has no real login, server, SMS, payments, authoritative audit service or secure multi-tenant backend. Do not enter real learner data or publish it as a live school system. The migration is a starting point and requires review/testing, additional constraints and server-side workflows before production.

## Architecture

- `index.html` — application shell.
- `assets/css/app.css` — responsive design system.
- `assets/js/data.js` — illustrative demo data.
- `assets/js/app.js` — demo navigation, gradebook, subject options, report preview and local persistence.
- `supabase/migrations/202612110001_initial_schoolos.sql` — PostgreSQL schema, tenant-scoped RLS and assignment-scoped mark-entry policies.
- `docs/PRODUCT_SPEC.md` — product scope and academic rules.
- `docs/SECURITY_AND_DEPLOYMENT.md` — production architecture and hardening checklist.
- `docs/QUICK_START.md` — school setup and user workflows.

## Academic result calculation

Each assessment belongs to one class-subject and term. Its score is entered against its own maximum and its configured contribution weight. For an enrolled learner-subject, the normalised contribution is:

`(score / maximum_score) × contribution_weight`

The final subject percentage is the sum of earned weighted contributions, divided by the sum of the weights for the required components. A subject result is not final if required components are missing or if the grading plan weights do not total 100%. A production implementation must define how excused absences, exemptions, resits, moderation and late submissions are handled. Report cards must be generated only from approved marks and stored as immutable snapshots when published.

## Benchmarking notes

The product direction is informed by public product information for PowerSchool PowerTeacher Pro and Teacher Access Center, Alma's academic records/course request and competency features, openSIS gradebook/report-card modules, and the supplied Zeraki Analytics page shell. This is capability benchmarking, not a claim of feature parity or an endorsement of any vendor.
