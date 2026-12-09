# Spec 027 — Remove online accounts, Firebase and unused code

**Status**: Implemented (feature/025-app-redesign) · Decision: [ADR-0015](../../docs/decisions/0015-remove-online-accounts-and-parked-code.md)

## Requirements

- **FR-001** The app has no Firebase, sign-in, sync or network call. The main Android manifest has
  no INTERNET permission (debug and profile manifests keep it for development tools).
- **FR-002** Boxes `account` and `sync_meta` are retired; all other stored data stays readable.
- **FR-003** Code with no way into the UI is deleted with its tests: Thành tích, 16-week heat
  map, 66-day journey, the old Home habit card, achievement levels, the Baloo 2 font.
- **FR-004** Docs match: README, AGENTS.md, data-model, design-system, ADRs 0001, 0004, 0013.

## Success criteria

- **SC-001** `grep -ri firebase lib pubspec.yaml android/app` finds nothing.
- **SC-002** `dart format`, `flutter analyze`, `flutter test` and a debug APK build all pass.
