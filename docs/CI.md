# Continuous integration

GitHub Actions workflow: [`.github/workflows/ci.yml`](../.github/workflows/ci.yml).

## Triggers

- **Push** and **pull_request** targeting the `development` branch
- **Push** of version tags matching `v*` (for example `v1.0.0`)
- **workflow_dispatch** (manual run from the Actions tab)

## Jobs

### `flutter` (Ubuntu)

1. Java 17 (Temurin)
2. Flutter **3.50.1** stable (cached)
3. `flutter pub get`
4. `flutter analyze` (must report zero issues)
5. `flutter test` (unit and widget tests under `test/`; **not** `integration_test/`)
6. `flutter build apk --release` with `--dart-define=AGORA_APP_ID=…`

The release APK is uploaded as artifact **`dev_hub-apk`** (`app-release.apk`).

`google-services.json` and `lib/firebase_options.dart` are committed; CI does not decode secrets for them.

### `functions` (Ubuntu)

1. Python **3.13**
2. `pip install -r functions/requirements-dev.txt`
3. `pytest functions/tests`

### `release` (tags `v*` only)

Runs after `flutter` and `functions` succeed, downloads **`dev_hub-apk`**, and attaches the APK to a GitHub Release via `softprops/action-gh-release`.

## Secrets

| Secret | Required | Purpose |
|--------|----------|---------|
| `AGORA_APP_ID` | Optional | Passed to the release APK build; empty string is fine for CI compile |
| `ANDROID_KEYSTORE_BASE64` | Optional | Not used today — release builds sign with **debug** keys (see `android/app/build.gradle.kts`) |
| `ANDROID_KEYSTORE_PASSWORD` | Optional | For future release keystore wiring |
| `ANDROID_KEY_ALIAS` | Optional | For future release keystore wiring |
| `ANDROID_KEY_PASSWORD` | Optional | For future release keystore wiring |

`GITHUB_TOKEN` is provided automatically for the release job.

## Cut a release

```bash
git tag v1.0.0
git push origin v1.0.0
```

When the workflow finishes, download the APK from the GitHub Release or from the **`dev_hub-apk`** artifact on the tag’s workflow run.

## Integration tests (local / device)

Integration tests live under `integration_test/` and use fakes — they do not call production Firebase, GitHub OAuth, or Agora.

Run **one file** on a connected device or desktop target:

```bash
flutter test integration_test/task_status_workflow_test.dart -d <deviceId>
flutter test integration_test/workspace_hub_progress_test.dart -d <deviceId>
flutter test integration_test/team_chat_pr_card_test.dart -d <deviceId>
flutter test integration_test/notification_tap_routing_test.dart -d <deviceId>
flutter test integration_test/call_start_test.dart -d <deviceId>
flutter test integration_test/navigation_test.dart -d <deviceId>
```

List devices: `flutter devices`.

On Linux desktop targets you need a working Flutter desktop toolchain (CMake, Ninja, compilers). The `integration_test` package does not run on the `chrome` device target.

Static check without a device:

```bash
dart analyze integration_test
```