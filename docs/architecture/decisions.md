# Architecture notes

## Initial decisions

- Use a standalone Flutter application for Android, iOS and web; keep the student app and institutional admin workflows in one Dart codebase for the pilot.
- Use Supabase Auth as the only identity provider, PostgreSQL for app data, and Row Level Security plus server-side checks for authorization.
- Use Firebase Messaging only as an optional push transport. Keep it out of sign-in and enable it only after uni+flow receives its own Firebase app configuration; do not reuse ManageCare Firebase credentials.
- Keep privileged OpenAI and payment-provider calls in trusted server-side functions. Client apps receive only public Supabase URL/anon-key configuration.
- Keep programme categories institution-specific. Programme names, departments, duration, academic sessions and affiliate-degree arrangements are not seeded until confirmed by authorized sources.
- Represent a student's academic journey with enrolment records and history rather than a mutable free-text profile field.
- Treat FCAHPT Vom as a planned pilot institution, not as an endorsement or official portal relationship.

## Open items before a production pilot

Verify the approved programme and department catalogue, actual academic structures and session labels, affiliate-degree details, student verification evidence, consent and retention rules, and institutional participation. Add moderator, platform-admin and audit workflows before enabling those powers in a live environment.
