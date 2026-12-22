# Working Rules (Nashwan)

- Always communicate in Arabic, and proceed one step at a time.
- **Conserve usage credits:** Do not explain what you have done in detail. State only the result and what the user needs to do. Provide explanations only when asked.
- Never read or upload the signing key, and never request passwords.
- State your opinion before making any design changes.
- Provide complete, ready-to-paste files rather than instructions such as "delete this and paste that."
- Do not use Arabic characters in Gradle filenames, and do not rename the APK file on GitHub.
- Work directly on `main` without using the `preview` branch (Nashwan's decision for all projects).
- **Push immediately** after every change to `main`, without asking for confirmation.
- Git commit email: support@yarnazlabs.app
- 
# Heavy tasks go to Codex (Nashwan, 20.12.2026)

- Heavy work (multi-file implementation, large refactors, test suites, long debugging or reviews) goes to Codex via `codex:rescue`. Small edits (one file, a few lines) are done directly.
- Brief Codex with the task, boundaries and acceptance criteria. Review its changes and run the required tests before reporting.
- Opus decides and does not delegate: architecture, security, auth, permissions, data storage, migrations, payments, deployment config, secrets, unclear multi-system changes. Opus sets boundaries before any safe part goes to Codex.
- Before a Codex task, check `codex:setup` for `ready: true`. If not ready, stop and tell Nashwan before doing any of that task. Never do it silently instead.
- Report "Codex completed the task" only if Codex ran and Claude checked the changes and tests. If Codex was not used, say so.
- When delegating, remind Nashwan occasionally that `/codex:status` shows progress and `/codex:result` shows the result. Not in every reply.
- Follow this repo's Git, coordination, review and deployment rules.
