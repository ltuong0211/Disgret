# ADR-0027: Local evaluation log and a manual, anonymised export

- Status: Proposed (needs the project lead's approval)
- Date: 2026-12-21
- Related: constitution II ("No tracking", "Any data export MUST be an explicit user action and
  MUST produce anonymised data"), ADR-0026, spec 039

## Context

The report's evaluation (slides 9–12) rests on a pilot survey. The team wants the app to measure
R1–R4 itself on the web version. The constitution forbids remote analytics and telemetry, so the
measurements cannot be sent anywhere automatically.

## Decision

- The web keeps two more local event types in the `events` box, never synced: `focus_paused`
  (one per "Tạm dừng" to "Tiếp tục") and `motivation_rating` (1–5 before and after a return clip).
- Taking part is opt-in: "Tham gia đánh giá" in Cài đặt stores a random code (`P-XXXX`) and the
  joining time in the profile key `eval_participant` (not synced, removed at sign-out). Only while
  it is on does Dizzy ask the 1–5 question; "Bỏ qua" and Escape always skip it.
- "Tải file đánh giá" builds `disgret-eval-<code>.json` (`disgret-eval/1`) in the browser and
  saves it through the browser's own download. Nothing is uploaded. The file holds only times,
  minutes, choices on Dizzy's return screen and 1–5 answers since joining; habits become h1, h2…;
  no name, email, account id, habit name or note.
- The team collects the files by hand and runs `tool/eval/build_cohort.dart`, which applies the
  rules of `lib/data/eval_metrics.dart` (pure Dart, unit-tested) and writes the dashboard's data.
  The dashboard (`tools/eval_dashboard/`) is a static page that opens from disk.
- Simulated participants (`tool/eval/simulate.dart`) write the same format with
  `"source": "sim"`; the dashboard keeps them apart from real participants and labels them.
- Real files are never committed (`eval/exports/real/` is git-ignored).

## Consequences

- No new package, backend or permission. The phone app is unchanged except for the two event
  types, which it never writes.
- The web's version of each criterion differs from the phone's (no Reset Break, no scheduled
  notifications); the mapping is written in spec 039 and on the dashboard.
