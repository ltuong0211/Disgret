# Spec 039: Evaluation metrics on the web version

Scenarios: S1, S2, S3. Criteria: R1, R2.1, R2.2, R3.1, R3.2, R4.1, R4.2 (report slides 9–12).
Decision record: [ADR-0027](../../docs/decisions/0027-local-evaluation-log-and-manual-export.md).

## What it does

1. A student opts in from Cài đặt › "Tham gia đánh giá DisGret" and gets a random code.
2. While opted in, Dizzy's return screen asks "Lúc này bạn muốn học cỡ nào?" (1–5) before the
   clip and "Còn bây giờ thì sao?" after it. Both can be skipped.
3. Every pause of a Focus session is logged locally with its length.
4. "Tải file đánh giá (.json)" downloads the anonymised file; the student sends it to the team.
5. The team runs `build_cohort.dart` and opens the dashboard.

## How each criterion is measured on the web

| Code | Web signal | One participant counts when | Cohort target |
|---|---|---|---|
| R1 | Dizzy's return screen (away > 20 s) | "Quay lại học" on ≥ 50% of screens (≥ 2 screens) | ≥ 30% of participants |
| R2.1 | 1–5 before and after a return clip | — (mean per participant, then mean of means) | rise ≥ 0.5 |
| R2.2 | start time of habits with a fixed time, on days with a session | a session starts −5…+10 min around ≥ 50% of slots (≥ 3 slots) | ≥ 40% |
| R3.1 | absences from the Focus tab with Dizzy shown | back within 5 min in ≥ 50% (≥ 2 absences) | ≥ 40% |
| R3.2 | pauses ("Tạm dừng") | ≥ 70% resumed within 5 min (≥ 2 pauses) | ≥ 60% |
| R4.1 | saved sessions | ≥ 60% ran the planned time, 5 s slack (≥ 3 sessions) | ≥ 50% |
| R4.2 | focus minutes | joined ≥ 14 days ago and last 7 days ≥ first 7 days | ≥ 60% |

Participants with too little data for a criterion are left out of that criterion only.

## Files

- Rules: `lib/data/eval_metrics.dart` (tests: `test/eval_metrics_test.dart`).
- File builder: `lib/services/eval_export_builder.dart` (tests: `test/eval_export_builder_test.dart`).
- Web UI: `lib/web/eval/` (card, question, download); events in `lib/data/models/event.dart`;
  pause log in `lib/providers/focus_session_provider.dart` (tests in `test/web/web_away_test.dart`).
- Tools: `tool/eval/simulate.dart`, `tool/eval/build_cohort.dart`, `tools/eval_dashboard/`.

## Run it

```bash
dart run tool/eval/simulate.dart --users 37 --seed 2026     # optional dry run
dart run tool/eval/build_cohort.dart eval/exports            # real files go in eval/exports/real/
cd tools/eval_dashboard && python3 -m http.server 8766       # then open http://127.0.0.1:8766
```

The dashboard also opens straight from disk (double-click `index.html`) in most browsers.
