# Cricket League

A Godot 4.5 mobile cricket game targeting Android.

## Current milestone

**Phase 0 — project and Android CI skeleton.** The current launch scene is a minimal startup placeholder, not a playable cricket match. Offline gameplay is the next phase.

See [Phase 0 setup, signing and smoke tests](docs/phase-0.md).

## Android outputs

- `CricketLeague-debug.apk` — device testing
- `CricketLeague-release.aab` — Google Play upload

GitHub Actions runs manually or on `v*` tags. The release pipeline requires the three Android upload-signing repository secrets documented in Phase 0.
