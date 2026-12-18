# Phase 0 — Project and Android CI

## Scope

This phase creates the Godot project shell and Android export pipeline only. The launch scene is intentionally a minimal placeholder; it does not claim to be a playable cricket match. Offline match logic is Phase 1.

## Fixed toolchain

- Godot 4.5 stable series; CI pins the latest verified 4.5 patch, **4.5.2-stable**.
- Mobile renderer, landscape, 1280×720 logical viewport.
- Android arm64-v8a only.
- Android minimum SDK 24; target SDK 36.
- JDK 17 and Gradle-based Android export.
- No runtime network requests or online dependencies in this phase.

Google Play's published requirement effective 31 August 2026 is API 36 or higher for new apps and updates. Re-check the Play policy before each store submission: https://developer.android.com/google/play/requirements/target-sdk

## GitHub Actions

Workflow: `.github/workflows/android_release.yml`

- Runs on `workflow_dispatch` and tags matching `v*`.
- Exports `CricketLeague-debug.apk` and `CricketLeague-release.aab`.
- Uploads both as workflow artifacts.
- On a tag, attaches both files to that GitHub Release.
- Release signing secrets are required for every run because the workflow always produces the signed AAB. The workflow supplies signing paths and credentials through Godot’s documented `GODOT_ANDROID_KEYSTORE_*` environment variables; it does not write secrets into the committed preset.

## Required GitHub Actions secrets

Create these repository secrets under **Settings → Secrets and variables → Actions**:

| Secret | Value |
|---|---|
| `ANDROID_GP_KEYSTORE_BASE64` | Base64 text of the upload keystore file |
| `ANDROID_GP_KEYSTORE_PASSWORD` | Keystore/key password |
| `ANDROID_GP_KEYALIAS_NAME` | Exact key alias |

Generate an upload keystore locally. Use a unique password and keep the file and password in a secure password manager. Godot's Android exporter currently expects the key password and keystore password to match.

```bash
keytool -genkeypair -v \
  -keystore cricket-league-upload.keystore \
  -alias cricket-league-upload \
  -keyalg RSA -keysize 2048 -validity 10000
```

Encode it on Linux/Termux (GNU coreutils):

```bash
base64 -w 0 cricket-league-upload.keystore > cricket-league-upload.keystore.b64
```

On macOS:

```bash
base64 -i cricket-league-upload.keystore | tr -d '\\n' > cricket-league-upload.keystore.b64
```

Copy the contents of the `.b64` file into `ANDROID_GP_KEYSTORE_BASE64`. Set the password and alias in the other two secrets. Do not commit the keystore, the encoded file, or passwords. Do not paste secret values into chat or workflow logs.

## Local editor setup

1. Install Godot **4.5.2-stable** and its matching export templates.
2. Open this repository as a Godot project.
3. Open **Project → Install Android Build Template…** and install the template for this exact Godot version. This creates the ignored `android/build/` directory required for Gradle/AAB export.
4. Open **Editor → Editor Settings → Export → Android**. Set the Java SDK path to a JDK 17 installation and the Android SDK path to the installed SDK directory.
5. Open **Project → Export…**. Confirm both presets exist and that Gradle Build is enabled. For local APK export, set the debug keystore path if your editor does not already have one. For local AAB export, set the release keystore path, alias, and password; keep signing files outside the repository.
6. Confirm package ID `com.manayab.cricketleague` is available to your Play Console account before the first store upload. Package IDs cannot be changed after publishing.

## Phone/editor smoke test (5 checks)

1. Open the project in Godot 4.5.2; confirm there are no project parse/import errors.
2. Press F6/F5 or Run Project; confirm the landscape launch screen displays “Cricket League”.
3. Run the project on an Android phone; confirm it launches and remains in landscape.
4. Enable airplane mode, force-stop, and relaunch; confirm the placeholder scene still opens without a network connection.
5. Run the Android APK export and install it; confirm it launches. Separately verify the AAB export in CI before considering the pipeline accepted.

## Common pipeline failures

1. **“No export template found” / “Export template not found”** — the editor and export-template versions do not match. Keep `GODOT_VERSION` and the installed template directory version identical; clear the Godot template cache and rerun.
2. **Android SDK/Gradle cannot find platform or build tools** — verify `platforms;android-36`, `build-tools;36.0.0`, platform-tools and JDK 17 are installed, and that the generated editor settings point to the actual SDK/JDK directories.
3. **“Keystore was tampered with, or password was incorrect” / alias not found** — re-encode the original keystore as one-line base64, update the three GitHub secrets, and ensure the alias matches exactly and the key password equals the keystore password. Never print the secret to debug it.

## Offline-play network audit

The Phase 0 project contains no HTTPRequest nodes, multiplayer peer, backend client, analytics SDK, or network calls. Both Android export presets explicitly set `permissions/internet=false`. Phase 1 offline mode therefore has no network dependency; if Phase 3 later needs Internet permission, add it deliberately and keep offline match execution independent of connectivity.

## Version and scope notes

- `4.5.2-stable` is a patch release in the requested Godot 4.5 stable series; CI intentionally pins it rather than floating to another minor series.
- Target SDK 36 follows the published Google Play policy effective 31 August 2026. Confirm the policy and available SDK packages immediately before submission.
- The initial package ID is a project assumption, not a verified Play Console reservation.
