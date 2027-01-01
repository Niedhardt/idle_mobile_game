# CLAUDE.md

This repository holds the code for an idle mobile game inspired by Idle Obelisk
Miner.

- **Engine:** Flutter with Flame
- **Platforms:** Android, iOS and web. Web is mainly for testing.
- **Goal:** a released game

- **Never push to `main` or `master`. Always work in a branch.**
- The shared rules, `PLANNING.md`, `TODO.md` and `QUESTIONS.md` live in
  `../idle_mobile_dev`. Do not create copies of them here.

Shared rules: @../idle_mobile_dev/CLAUDE.md

## Specific to this repository

| Task | Command |
| --- | --- |
| Install dependencies | `flutter pub get` |
| Run in the browser | `flutter run -d chrome` |
| Static analysis | `flutter analyze` |
| Tests | `flutter test` |
| Format | `dart format lib test` |

- `lib/main.dart` only starts the app. Game code goes in `lib/game/`, with
  `IdleGame` in `idle_game.dart` as the root.
- Run the formatter, analysis and tests before committing.
- The app ID uses the placeholder `com.example`. It must be replaced before the
  first app store upload.
