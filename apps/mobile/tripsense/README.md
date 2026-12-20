# TripSense Mobile

Flutter app for **travelers (role USER) only**. Admin, moderator and partner
accounts are managed on the web; they are signed out with a "use the website"
message. Shared rules and workflows are in the [engineering guides](../../../docs/index.md).

## Architecture

Feature-first, three layers per feature (`presentation -> domain <- data`):

```text
lib/
  app/        bootstrap, router (+ auth guard), theme, route paths
  core/       config, network (dio + cookie jar + auth interceptor), errors, shared UI
  features/   auth, profile, shell, startup, ... (data / domain / presentation)
  l10n/       ARB files (vi default, en) + generated localizations
```

- State: Riverpod `Notifier`s. Models are plain immutable Dart classes (no codegen).
- All backend traffic goes through the API Gateway; never use service ports.
- Auth: access token lives in RAM only; the HttpOnly refresh cookie is stored in
  Keychain/Keystore (`SecureCookieStorage`). Refresh is single-flight.
- Errors are normalised to `AppFailure` and shown through localized messages;
  raw server text is never displayed (zero-leak policy).

## Environment

Default Gateway URL (Android emulator -> host): `http://10.0.2.2:18080`.

```shell
# iOS simulator / desktop / physical device on the same network
flutter run --dart-define=TRIPSENSE_API_BASE_URL=http://localhost:18080
```

### Deployed server (no local backend)

The production API is already running behind Nginx, so the app can use it
directly. Nothing needs to be started on your machine:

```shell
flutter run --flavor dev \
  --dart-define=TRIPSENSE_API_BASE_URL=https://tripsense.duckdns.org \
  --dart-define-from-file=dart_defines.local.json
```

This is real data: writes (posts, bookings, chat) are saved for everyone.
Only a backend change that is not released yet needs a local backend.

### Map key

The map uses MapVina tiles (same as the web). The key is injected at build time
and must never be committed:

```shell
cp dart_defines.example.json dart_defines.local.json   # then put the real key in it (gitignored)
flutter run --dart-define-from-file=dart_defines.local.json
```

Without a key the map falls back to open raster tiles.

## Development

```shell
flutter pub get
flutter gen-l10n      # after editing lib/l10n/*.arb
flutter analyze
flutter test
```

Add UI strings to **both** `app_en.arb` and `app_vi.arb`; never hard-code text.

## Codemagic (CI builds)

`codemagic.yaml` at the repository root defines two workflows. The repo is a monorepo, so each
script moves into `apps/mobile/tripsense` first. Both run `flutter analyze` and `flutter test`
before building, and builds are started by hand (Start new build).

| Workflow | Output | Needs |
| --- | --- | --- |
| `android-release` | signed `app-prod-release.apk` and `.aab` | an Android keystore in Codemagic |
| `ios-release` | signed `.ipa` (TestFlight / App Store) | an Apple Developer account and an App Store Connect API key |

### One-time setup in Codemagic

1. Add the repository and choose **Use codemagic.yaml** (the file must be on the branch you build).
2. **Variable group** `tripsense_mobile` (App > Environment variables):
   - `MAPVINA_API_KEY` - the map key, marked **Secure**. Without it the map falls back to open tiles.
   - `TRIPSENSE_API_BASE_URL` - optional, overrides `https://tripsense.duckdns.org`.
   - `GOOGLE_SERVICES_JSON` / `GOOGLE_SERVICE_INFO_PLIST` - optional, base64 of the Firebase files
     (analytics only; the app builds and runs without them).
3. **Android signing**: Team settings > Code signing identities > Android keystores > upload the
   release keystore (file, keystore password, key alias, key password) and name it
   `tripsense_release_keystore`.
4. **iOS** (only for `ios-release`), signing is automatic:
   - Team settings > Integrations > App Store Connect: add the API key (`AuthKey_<KEY_ID>.p8`,
     Key ID and Issuer ID; the key needs the **Admin** or **App Manager** role) and name the
     integration `tripsense_app_store_connect`.
   - Create one private key for the distribution certificate and keep it:
     `ssh-keygen -t rsa -b 2048 -m PEM -f ios_distribution_key -q -N ""`. Paste the whole content of
     `ios_distribution_key` into the variable `CERTIFICATE_PRIVATE_KEY` (group `tripsense_mobile`,
     **Secure**). Reuse the same key for every build so Apple does not run out of certificates.
   - The bundle id is `com.tripsense.app`. The build looks for, or creates, the distribution
     certificate and the App Store provisioning profile with that key; no file is uploaded by hand.

Keys, keystores and `.p8` files are never committed: `android/key.properties`, `*.jks` and
`*.keystore` are git-ignored, and the workflow writes `key.properties` at build time from the
values Codemagic injects.

A release keystore is created once and kept: an app installed with one key cannot be updated by
a build signed with another. Back it up outside the repository.

### Build the same APK on your machine

```shell
flutter build apk --release --flavor prod \
  --dart-define=TRIPSENSE_API_BASE_URL=https://tripsense.duckdns.org \
  --dart-define-from-file=dart_defines.local.json
```

With `android/key.properties` present the APK is signed with the release key; without it Gradle
falls back to the debug key.
