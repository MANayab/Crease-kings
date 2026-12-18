# Phase 1 — Offline core gameplay

## Match format and rules

- Offline 1-vs-Computer match; no network calls or online dependencies.
- Each innings is up to **3 overs / 18 legal balls**. Wides and no-balls add one extra run and do not consume a legal ball.
- The default wicket limit is **2** for the compact three-over format. MatchConfig.wicket_limit can be set from 1 to 10.
- The first innings sets a chase target of first-innings score + 1.
- The chase ends as soon as the target is reached, or when the innings reaches 18 legal balls / the configured wicket limit.
- Equal scores after the chase produce **Match tied**. Otherwise the result states the winner and margin.
- Match rules are isolated in scripts/game/match_manager.gd; no scene or rendering dependencies.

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

## Stadium and mobile HUD

- The stadium scene owns an explicit WorldEnvironment, ambient fill light and directional sun for the Mobile renderer.
- GameplayCamera is current, uses a 0.1–150 m clip range and is aimed at the pitch from behind the bowler.
- The HUD uses a compact 10%-height top strip for score, overs and target/format, plus a bottom bowling-control strip with 64 px minimum touch heights.
- Timing feedback is centered below the top strip and fades after display.
- On Android, the HUD safe frame uses the display safe-area rectangle; other platforms retain a small inset.
- The optional FPS toggle is off by default and displays the engine frame rate when enabled.

## Simulation and tuning

- MATCH_OVERS := 3 is the sole overs-format constant in MatchManager.
- MatchConfig.wicket_limit controls wickets per innings (default 2, configurable up to 10).
- BallPhysics.FIXED_STEP is 1/60 second; gravity, bounce restitution, post-bounce speed loss and boundary radius are centralized in ball_physics.gd.
- BowlingController exports pace bounds and maps touch coordinates to pitch line/length.
- BattingController owns timing windows and shot power/lift tuning.
- AIOpponent uses a seeded RNG. Difficulty changes timing error, shot selection and bowling accuracy only; it does not alter match rules or force outcomes.

## CI validation

The Android workflow runs:
- tests/test_match_manager.gd for match rules and deterministic trajectory checks.
- tests/test_hud_layout.gd at 1280×720 (16:9), 1560×720 (19.5:9) and 1600×720 (20:9). It checks visible sibling controls for overlap and all visible control rectangles for viewport containment.
- Headless launch/match-scene validation, followed by debug APK and test- or production-signed AAB exports.

## Scope exclusions

No online play, backend, accounts, progression, monetization, analytics, or external gameplay dependencies are included.
