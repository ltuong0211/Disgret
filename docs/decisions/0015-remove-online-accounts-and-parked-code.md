# ADR-0015: Remove online accounts, Firebase and parked code

- Status: Accepted (project lead, chat 2026-12-09)
- Date: 2026-12-09
- Supersedes: ADR-0013 (online accounts), the "keep parked code" rule of ADR-0004
- Related: ADR-0001 (local-only data is true again), spec 027

## Context
Online accounts (spec 016) added Firebase Auth and Firestore, sign-in screens, a sync engine and a
journal on every repository write. The project lead decided the app should be local-only again and
asked to remove everything that is no longer used. ADR-0004 kept parked features (achievements,
16-week heat map, 66-day journey, the old Home habit card) as hidden code; none has a way back into
the UI.

## Decision
- Delete Firebase (`firebase_core`, `firebase_auth`, `cloud_firestore`), the account screens, the
  auth, remote-store and sync services, `SyncJournal`, `SyncMerge`, `firestore.rules`,
  `firebase.env.example.json`, the INTERNET permission in the main manifest and spec 016.
- Delete the parked code listed above and its tests, the unused Baloo 2 font, and the badge,
  achievement-level and celebrated-level logic.
- The Hive boxes `account` and `sync_meta` join `HiveBoxes.retired`: never opened or read, their
  names never reused, deleted only by "Xoá toàn bộ dữ liệu".
- Stored data of the other boxes is unchanged and still readable.

## Consequences
- No backend, no network calls, no sign-in: data lives on the phone only (constitution Principle II
  stays satisfied; its sections on accounts no longer apply).
- A student who used an account keeps the local data; the online copy is not touched or deleted by
  the app.
- Restoring any removed feature needs a new spec; the code stays in git history before the commit
  that closed spec 027.
