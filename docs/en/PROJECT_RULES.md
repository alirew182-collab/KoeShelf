# KoeShelf: project rules

[Русский](../../CLAUDE.md) · **English**

A translation of `CLAUDE.md`, the file with rules for developing the project.

Reading, anime, narrations, rooms and a studio. Android and Windows, no shared server, a budget of 0.
Russian by default; English is a full mode: every caption goes through `tr()` and `assets/i18n/en.json`.

The full brief is in `SPEC.md`, the current place and next step in `WORK_STATUS.md`. Start with them, then read only the files the task needs. The structure of the code is in
`ARCHITECTURE.md`, tasks in `TASKS.md`, the environment in `ENVIRONMENT.md`.

## Stack
Flutter, Riverpod, go_router, Drift/SQLite, Dio, media_kit, YouTube IFrame API.
Material widgets are imported from `package:material_ui/material_ui.dart`.

## Commands
- Environment in Git Bash: `. ~/develop/env.sh` (Flutter and the JDK are not in the system PATH).
- After `flutter pub get`: `powershell -File scripts/link_plugins.ps1`.
- After editing tables: `dart run build_runner build`.
- Checks: `flutter analyze --no-pub`, `ft` (a wrapper around `flutter test`), formatting with `dart format lib test`.
- Do not run two `flutter test` at once: they lock `sqlite3.dll`.
- A live check of services: `KOESHELF_LIVE=1 ft test/live`.
- Build the APK without `--no-pub`: `powershell -File scripts/package_android.ps1`, Windows with `scripts/package_windows.ps1`. For publishing, add `-Public`: the build gets no keys.
- Mihon sources live: a test site and extension in `scripts/dev/test_extension`, the check is `test/live/extensions_test.dart`.

## Limits
- With YouTube, do not extract streams or sound, do not bypass quotas and do not rotate keys.
- Download only for permitted direct files. Do not invent links or statistics.
- Keys, signatures and `key.properties` do not go into Git or into the app.
- Do not delete the user's files without explicit confirmation. Publishing only with permission.
- Do not turn tests off; mark test data with the Russian word «Тест».

## Working rules (SPEC, sections 1–3)
- Fix, improve and simplify every function; marks go in `AUDIT.md`, decisions in `DECISIONS.md`.
- Ask only about paid things, publishing, irreversible deletion, secrets and a change of platform.
- Do not write "works" without a check. No stubs or buttons that do nothing: hide what is unfinished.
- A dead end: three different approaches, then `BLOCKED` in `ISSUES.md` and a return to it after every stage.
- Ordinary mode has no technical words, rare things are under "More". A frequent action takes 1–3 steps.
- An error explains what happened, why and what to do next. Permissions are asked at the moment of use.
- After a stage: a build, tests, a local commit, `WORK_STATUS.md`. Do not push to someone else's repository.
- Documents are kept in two languages: `docs/X.md` and `docs/en/X.md` change together.

## Saving context
Search first, then read the lines you need. Do not read `build/`, `.dart_tool/`, `*.g.dart`.
Full command output goes to a file, only errors into the context. Update `PROJECT_STATE.md` after a stage.
