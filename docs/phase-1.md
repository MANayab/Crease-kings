# Phase 1 — Offline core gameplay

## Match format and rules

- Offline 1-vs-Computer match; no network calls or online dependencies.
- Each innings is up to **3 overs / 18 legal balls**. Wides and no-balls add one extra run and do not consume a legal ball.
- The default wicket limit is **2** for the compact three-over format. `MatchConfig.wicket_limit` can be set from 1 to 10.
- The first innings sets a chase target of first-innings score + 1.
- The chase ends as soon as the target is reached, or when the innings reaches 18 legal balls / the configured wicket limit.
- Equal scores after the chase produce **Match tied**. Otherwise the result states the winner and margin.
- Match rules are isolated in `scripts/game/match_manager.gd`; no scene or rendering dependencies.

## Controls

### Bowling
- Tap or drag on the pitch area to set line and length.
- Press the large **BOWL** button to deliver.
- Pace, spin and swing profiles are supported. The computer uses the same bowling profile interface.

### Batting
- Tap to defend.
- Swipe forward to drive, swipe up to loft, or swipe sideways to cut.
- Time the gesture as the ball reaches the batter. Feedback reports **Early**, **Good**, **Perfect**, or **Late**.
- The computer uses the same batting controller and physics resolution as the human player.

### Menu
- Choose Easy, Medium or Hard.
- **Play vs Computer** starts an offline match.
- **Play Online** is disabled and labelled Coming soon.

## Simulation and tuning

- `MATCH_OVERS := 3` is the sole overs-format constant in `MatchManager`.
- `MatchConfig.wicket_limit` controls wickets per innings (default 2, configurable up to 10).
- `BallPhysics.FIXED_STEP` is 1/60 second; gravity, bounce restitution, post-bounce speed loss and boundary radius are centralized in `ball_physics.gd`.
- `BowlingController` exports pace bounds and maps touch coordinates to pitch line/length.
- `BattingController` owns timing windows and shot power/lift tuning.
- `AIOpponent` uses a seeded RNG. Difficulty changes timing error, shot selection and bowling accuracy only; it does not alter match rules or force outcomes.

## CI validation

The Android workflow runs `tests/test_match_manager.gd` headlessly before APK/AAB export. The same workflow exports the debug APK and test- or production-signed AAB according to the Phase 0 signing rules.

## Scope exclusions

No online play, backend, accounts, progression, monetization, analytics, or external gameplay dependencies are included.
