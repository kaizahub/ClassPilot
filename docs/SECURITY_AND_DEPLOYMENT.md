# Security and deployment requirements

## Current status
The root application is a local browser preview with local-storage persistence. It has no real authentication or server-authoritative permission checks. SQL migrations are a starting schema and policy foundation. Do not deploy this preview for real learner records.

## Required architecture
- Supabase Auth for identity and trusted server-side provisioning.
- PostgreSQL RLS on every tenant-owned table.
- Server-validated school context; never trust a client-supplied school ID as authority.
- Server-side workflows for provisioning, delegation, mark moderation, auto-marking and report publication.
- Private storage buckets with tenant-aware policies and validated file uploads.
- Audit events for privileged changes, marks, approvals, report publishing and delegation.
- Service-role secrets only in trusted server environments, never public JavaScript.

## Permission principles
1. Master Super Admin is platform-scoped and cannot be edited, deleted, suspended or demoted by school administrators.
2. School Admin authority is limited to its tenant.
3. Delegated administrators receive explicit permissions, not implicit global access.
4. Teachers are constrained by active class-subject assignments.
5. Learners access only their own records, enrolled subjects, published activities, submissions and released reports.
6. Report publishing is separate from mark entry and printing.
7. Correct answers and private marking keys are not available to learner-facing queries.
8. Published report snapshots are immutable; corrections create a controlled new version.

## Migration review
Apply migrations only to a disposable database first. Verify PostgreSQL/Supabase compatibility and run the full sequence in order. Review permissive-policy OR behaviour, test allowed and denied access, and verify security-definer functions have fixed search paths and minimal execute grants. Add integration tests for cross-tenant access, role escalation, assignment boundaries, subject enrolment, answer-key leakage and report immutability.

## Before live use
- Complete signup, invitations, recovery and trusted school provisioning.
- Implement protected server workflows for privileged actions.
- Add upload validation, malware scanning, size limits and private storage.
- Configure backups, recovery, monitoring, rate limits and incident response.
- Define retention, consent, safeguarding and privacy processes for minors.
- Test accessibility, low-bandwidth performance and mobile workflows.
- Configure HTTPS, email delivery, support and independent security review.

## Never
- Put service-role keys in public HTML or JavaScript.
- Treat localStorage, hidden buttons or a selected role as authorisation.
- Apply unreviewed migrations to a live school database.
- Publish demonstration marks as official results.
