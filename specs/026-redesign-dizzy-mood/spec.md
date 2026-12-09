# Spec 026 — New palette, Dizzy and the morning mood

**Status**: Implemented (feature/025-app-redesign) · **Scenarios**: S1 (hard to start), S3 (keeping it up)

Brings three parts of the Claude Design canvas into the app.

## User stories

1. **US1 (P1)** The app uses the canvas palette in light and dark mode: warm stone background,
   slate ink for primary buttons, green for "done", one clean sans font.
2. **US2 (P1)** The app's mascot is Dizzy, the lantern fish, with five faces (calm, alert, cheer,
   sad, sleep) that follow the existing mascot moods.
3. **US3 (P1)** On Hôm nay a card asks "Sáng nay bạn thấy thế nào?" (Rất tệ … Rất tốt) once a day.
   The answer can be changed the same day. On a Rất tệ / Tệ day the motivation step picks gentler
   clips.

## Functional requirements

- **FR-001** `AppColors` light/dark values and the colour schemes follow the canvas tokens;
  headings use Nunito at weight 800 (Plus Jakarta Sans is not bundled; the app never fetches fonts).
- **FR-002** `MascotView` with the default species draws `assets/mascot/dizzy/<face>.svg`. The
  sea friends of Góc của Gret keep their drawings; Dizzy does not wear outfits.
- **FR-003** User-facing text says "Dizzy" where it said "Gret". Code names, Hive keys and the
  native intervention screen are unchanged.
- **FR-004** The mood is stored per day in the profile box (`daily_mood`, last 60 days), local
  only. On a low mood (value ≤ 2) the recommender drops clips flagged sad or loud and gives intense
  clips −4 points.

## Success criteria

- **SC-001** On a Tệ morning, no sad/loud clip and under 10 % intense clips (test
  `daily_mood_test.dart`).
- **SC-002** A good or missing answer leaves the dose unchanged.

## Out of scope

Rebuilding every screen layout from the 142 canvas artboards; Dizzy outfits; mood statistics.
