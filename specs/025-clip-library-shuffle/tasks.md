# Tasks — Spec 025

- [x] T001 Generate `assets/reels/reels.json` from `docs/reels/clips_tagged.json` with `tool/build_reels_json.py`; park 7 unplayable clips in `media/parked-reels/` (FR-001, FR-002)
- [x] T002 Add `ReelTopic`, `ReelEnergy` and `Reel.author/topic/energy` in `lib/data/models/` (FR-003)
- [x] T003 Add q12 and q13 to `lib/data/motivation_quiz.dart` and their preferences in `reel_preferences.dart` (FR-004)
- [x] T004 Topic and energy points, shuffled dose and pinned-once-a-day rule in `lib/services/reel_recommender.dart` (FR-005–FR-007)
- [x] T005 `hiddenReelIds` in `UserProfile`, `hideReel` / `unhideAllReels` in `ProfileNotifier`, "Không hợp" in `motivation_screen.dart`, hidden clips card in `settings_screen.dart` (FR-008)
- [x] T006 Tests: `test/reel_shuffle_test.dart`, "Không hợp" widget test, updated quiz and catalogue tests (SC-001–SC-003)
