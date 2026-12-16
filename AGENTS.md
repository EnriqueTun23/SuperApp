# Repository Guidelines

## Project Structure & Module Organization
`super_mercado` is a Flutter shopping-list app for Android/iOS. `lib/main.dart` wires dependencies; `lib/core/theme/` contains shared styling.

Keep shopping functionality in `lib/features/shopping/`:
- `domain/`: entities, repository interfaces (`ports/`), and use cases.
- `application/`: `ShoppingController` and the `ShoppingScope` inherited notifier.
- `infrastructure/`: Drift/SQLite persistence and the in-memory repository.
- `presentation/`: `pages/` and reusable `atoms/`, `molecules/`, and `organisms/`.

Native projects/assets live in `android/` and `ios/`. Flutter unit/widget/database tests live in `test/`; the isolated SQLite user-flow test is in `integration_test/`, with a host driver in `test_driver/`. There is no shared asset bundle; `ios/RunnerTests/` contains a placeholder XCTest.

## Build, Test, and Development Commands
Use Flutter with Dart `^3.12.1` (`pubspec.yaml`). Run from the repository root:
- `flutter pub get`: install locked dependencies.
- `flutter run`: launch on a connected device or emulator.
- `flutter analyze`: check Dart code with the configured Flutter lints.
- `dart format lib test integration_test test_driver`: format source and tests.
- `dart run build_runner build`: regenerate Drift code after database changes.
- `flutter test`: run unit, widget and SQLite tests; use `flutter test --coverage` for coverage output.
- `flutter test integration_test/shopping_flow_test.dart -d <device-id>`: run the purchase flow on a supported Android/iOS target.
- `flutter build apk`: build an Android APK; `flutter build ios` requires macOS and Xcode.

## Coding Style & Naming Conventions
Use two-space indentation and `dart format`. Follow `flutter_lints` through `analysis_options.yaml`. Name files `lower_snake_case.dart`, types `UpperCamelCase`, and members `lowerCamelCase`; prefix private members with `_`. Keep business rules in domain/application code and persistence behind `ShoppingRepository`. Generate `app_database.g.dart`; do not edit it manually.

## Testing Guidelines
Use the existing `flutter_test` dependency. Add tests under `test/`, mirroring `lib/` paths, with filenames ending `_test.dart`. Prioritize shopping totals, purchase state, controller behavior, and database migrations. No coverage threshold is configured.

Keep purchase finalization atomic, historical product snapshots independent of the catalog, and reads free of seeding/deletion side effects. Test schema migrations from all supported earlier versions. Integration tests must use temporary databases, never the user's shopping database.

## Commit & Pull Request Guidelines
History uses `feat:` and `fix:` subjects, often in Spanish, alongside version commits. Prefer these prefixes with descriptive subjects. PRs should explain changes, link issues, record validation, and include UI screenshots. Schema changes require updating `schemaVersion`, an upgrade migration, and regenerated Drift output.

## Local Skills & Coordination
Read the relevant `SKILL.md` before implementation and state which skill applies. Select by task:
- [flutter-apply-architecture-best-practices](.agents/skills/flutter-apply-architecture-best-practices/SKILL.md): feature architecture and refactoring.
- [flutter-build-responsive-layout](.agents/skills/flutter-build-responsive-layout/SKILL.md): layouts adapting to space.
- [flutter-fix-layout-issues](.agents/skills/flutter-fix-layout-issues/SKILL.md): overflow and constraint errors.
- [flutter-add-widget-test](.agents/skills/flutter-add-widget-test/SKILL.md): rendering and interactions.
- [flutter-add-integration-test](.agents/skills/flutter-add-integration-test/SKILL.md): user flows and integration setup.

Combine applicable skills: diagnose/refactor, implement, then validate. Adapt examples to this repository's feature structure and `ShoppingController`/`ShoppingScope`. Check dependencies and tool availability before setup; report checks performed and blockers. User instructions take precedence over skill guidance.
