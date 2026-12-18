# Phase 0 — Project and Android CI

## Scope

This phase creates the Godot project shell and Android export pipeline only. The launch scene is intentionally a minimal placeholder; it does not claim to be a playable cricket match. Offline match logic is Phase 1.

## Fixed toolchain

- Godot 4.5 stable series; CI pins **4.5.1-stable** and downloads its matching export templates.
- Mobile renderer, landscape, 1280×720 logical viewport.
- Android arm64-v8a only.
- Android minimum SDK 24; target SDK 35.
- JDK 17 and Gradle-based Android export.
- No runtime network requests or online dependencies in this phase.

Re-check Google Play's target API requirement and available Android SDK packages immediately before the first store submission: https://developer.android.com/google/play/requirements/target-sdk

## GitHub Actions

Workflow: `.github/workflows/android_release.yml`

- Runs on `workflow_dispatch` and tags matching `v*`.
- Exports `CricketLeague-debug.apk` and `CricketLeague-release.aab`.
- A manual Actions run with all three real signing secrets uses the configured upload keystore and uploads artifact **`CricketLeague-Android`**.
- A manual Actions run with one or more signing secrets missing creates a temporary throwaway keystore inside the runner, signs the AAB with it, and uploads artifact **`CricketLeague-Android-TEST`**. The workflow prints: **“TEST-SIGNED BUILD - not valid for Play Store upload.”**
- The temporary keystore and its random password exist only for that job. The password is masked in logs and is passed to Godot through `GITHUB_ENV`; it is not committed or retained as a repository secret.
- A `v*` tag run requires all three real signing secrets. If any are missing, the run fails with an explicit error before exporting. Test-signed builds are never attached to GitHub Releases.
- Only a production-signed tag run attaches the APK and AAB to the GitHub Release.

A test-signed AAB is useful to verify that the AAB export pipeline completes. It is not a Play Console upload candidate and must not be distributed as a production update.

## Signing modes and required GitHub Actions secrets

**No manual signing setup is needed to run the workflow manually and download a test APK.** The debug APK is built using a temporary debug key, and the AAB uses a temporary test upload key when real secrets are absent.

Before the **first Play Console upload**, create and securely back up the permanent upload keystore, then add these repository secrets under **Settings → Secrets and variables → Actions**:

| Secret | Value |
|---|---|
| `ANDROID_GP_KEYSTORE_BASE64` | Base64 text of the permanent upload keystore file |
| `ANDROID_GP_KEYSTORE_PASSWORD` | Keystore/key password |
| `ANDROID_GP_KEYALIAS_NAME` | Exact key alias |

Generate the permanent upload keystore on a trusted machine. Use a unique password and keep the keystore and password in a secure password manager. Godot's Android exporter expects the key password and keystore password to match.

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

Copy the contents of the `.b64` file into `ANDROID_GP_KEYSTORE_BASE64`. Set the password and alias in the other two secrets. Do not commit the keystore, the encoded file, or passwords. Do not paste secret values into chat or workflow logs. Back up the permanent keystore securely; losing it can prevent signing future updates with the same upload key.

## Local editor setup

1. Install Godot **4.5.1-stable** and its matching export templates.
2. Open this repository as a Godot project.
3. Open **Project → Install Android Build Template…** and install the template for this exact Godot version. This creates the ignored `android/build/` directory required for Gradle/AAB export.
4. Open **Editor → Editor Settings → Export → Android**. Set the Java SDK path to a JDK 17 installation and the Android SDK path to the installed SDK directory.
5. Open **Project → Export…**. Confirm both presets exist and that Gradle Build is enabled. CI creates temporary signing keys automatically; local release export requires you to configure a release keystore in the editor.
6. Confirm package ID `com.manayab.cricketleague` is available to your Play Console account before the first store upload. Package IDs cannot be changed after publishing.

## Phone/editor smoke test (5 checks)

1. Open the project in Godot 4.5.1; confirm there are no project parse/import errors.
2. Press F6/F5 or Run Project; confirm the landscape launch screen displays “Cricket League”.
3. Run the project on an Android phone; confirm it launches and remains in landscape.
4. Enable airplane mode, force-stop, and relaunch; confirm the placeholder scene still opens without a network connection.
5. Run the Android APK export and install it; confirm it launches. Separately verify the AAB export in CI before considering the pipeline accepted. A test-signed AAB verifies export only; it is not suitable for Play Console upload.

## Common pipeline failures

1. **“No export template found” / “Export template not found”** — the editor and export-template versions do not match. Keep `GODOT_VERSION` and the installed template directory version identical; clear the Godot template cache and rerun.
2. **Android SDK/Gradle cannot find platform or build tools** — verify `platforms;android-35`, `build-tools;35.0.0`, platform-tools and JDK 17 are installed, and that the generated editor settings point to the actual SDK/JDK directories.
3. **“Keystore was tampered with, or password was incorrect” / alias not found** — for a production-signed run, re-encode the original permanent keystore as one-line base64, update the three GitHub secrets, and ensure the alias matches exactly and the key password equals the keystore password. Never print a secret to debug it. A test-signed run generates a fresh temporary key automatically.
4. **A `v*` tag run reports missing signing secrets** — expected until all three permanent upload-key secrets are configured. Do not bypass this guard or attach a test-signed AAB to a release.

## Offline-play network audit

The Phase 0 project contains no HTTPRequest nodes, multiplayer peer, backend client, analytics SDK, or network calls. Both Android export presets explicitly set `permissions/internet=false`. Phase 1 offline mode therefore has no network dependency; if Phase 3 later needs Internet permission, add it deliberately and keep offline match execution independent of connectivity.

## Version and scope notes

- CI pins Godot **4.5.1-stable**, the editor and export-template download use the same release.
- CI installs Android platform 35, Build Tools 35.0.0 and NDK 28.1.13356709; both export presets target SDK 35.
- Confirm the current Google Play target API policy and supported SDK packages immediately before submission. The initial package ID is a project assumption, not a verified Play Console reservation.
