# Keystone

[![CI](https://github.com/iampranavk/keystone-flutter/actions/workflows/ci.yml/badge.svg)](https://github.com/iampranavk/keystone-flutter/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

**A Flutter + Supabase starter with auth, sessions and routing done right.**
Clone it, configure it, build your features.

Keystone is the part every app needs and nobody wants to rebuild: sign-up,
login, social sign-in, session restore, auth-aware navigation, user profiles
and a clean, tested structure to grow from. It runs fully locally — no
Supabase account needed to start.

<p align="center">
  <img src="docs/screenshots/login-light.png" alt="Login screen, light theme" width="260">
  &nbsp;&nbsp;
  <img src="docs/screenshots/login-dark.png" alt="Login screen, dark theme" width="260">
</p>

---

## Features

**Authentication**

- **Email & password** — register, login, logout, with email-confirmation support
- **Magic link** — passwordless login (and sign-up) by email link
- **Sign in with Apple** — native sheet on iOS, name saved to the profile
- **Google sign-in** — native account picker on iOS and Android
- **Forgot / reset password** — reset email that deep-links back into the app
- **Expired link handling** — a clear message when an email link is invalid or already used

**App foundation**

- **Session management** — sessions persist and restore on app start
- **Auth-aware routing** — splash → onboarding → login / home, driven by a single redirect
- **Onboarding** — shown once on first launch
- **User profiles** — a `profiles` table with row level security, created automatically on sign-up
- **Localization-ready** — every string in one ARB file; add a language with one more
- **Light & dark themes** — one file to rebrand
- **One-command rename** — make it your app with `tool/rename.dart`

**Code quality**

- **Bloc architecture** — a global `AuthBloc` for the session, small cubits per form
- **Safe networking** — every auth call is timed out and mapped to one `AuthFailure` type
- **Tested** — bloc, cubit, repository and navigation tests, plus pgTAP database tests
- **Strict lints** — [very_good_analysis](https://pub.dev/packages/very_good_analysis), enforced in CI
- **Local-first** — the whole backend runs on your machine with the Supabase CLI

## Tech stack

| Concern              | Package                                                                                                                      |
| -------------------- | ---------------------------------------------------------------------------------------------------------------------------- |
| Backend & auth       | [supabase_flutter](https://pub.dev/packages/supabase_flutter)                                                                |
| Social sign-in       | [sign_in_with_apple](https://pub.dev/packages/sign_in_with_apple), [google_sign_in](https://pub.dev/packages/google_sign_in) |
| State management     | [flutter_bloc](https://pub.dev/packages/flutter_bloc)                                                                        |
| Routing              | [go_router](https://pub.dev/packages/go_router)                                                                              |
| Dependency injection | [get_it](https://pub.dev/packages/get_it) (swappable — see below)                                                            |
| Local storage        | [shared_preferences](https://pub.dev/packages/shared_preferences)                                                            |
| Localization         | [flutter_localizations](https://api.flutter.dev/flutter/flutter_localizations/flutter_localizations-library.html) + gen-l10n |
| Testing              | [bloc_test](https://pub.dev/packages/bloc_test), [mocktail](https://pub.dev/packages/mocktail), pgTAP                        |

---

## Quick start

### Prerequisites

- [Flutter](https://docs.flutter.dev/get-started/install) (stable) — `flutter doctor` should be clean
- [Supabase CLI](https://supabase.com/docs/guides/local-development/cli/getting-started)
- [Docker Desktop](https://www.docker.com/products/docker-desktop/) or [OrbStack](https://orbstack.dev/), running

### 1. Clone and install

```bash
git clone https://github.com/iampranavk/keystone-flutter.git
cd keystone-flutter
flutter pub get
```

### 2. Make it yours

Rename the project in one step: Dart package, Android application ID, iOS
bundle ID, display name, deep link scheme, Supabase project ID and the Apple
sign-in client ID.

```bash
dart run tool/rename.dart --name my_app --org com.acme --display "My App"
```

Add `--dry-run` to preview the changes first. Run it on a clean git tree so
the rename is easy to review.

Do this **before** starting Supabase: the project ID names your local
containers.

### 3. Start Supabase locally

Run this **from the project root** (the CLI uses the `supabase/` folder in the
current directory):

```bash
supabase start
```

The first run pulls Docker images and takes a few minutes. When it finishes it
prints your local **API URL** and **publishable key**. Migrations in
`supabase/migrations/` are applied automatically.

### 4. Configure the app

```bash
cp env.example.json env.json
cp supabase/.env.example supabase/.env
```

Fill `env.json` with the values from `supabase start`:

```json
{
  "SUPABASE_URL": "http://127.0.0.1:54321",
  "SUPABASE_PUBLISHABLE_KEY": "sb_publishable_...",
  "APPLE_SIGN_IN": false,
  "GOOGLE_WEB_CLIENT_ID": "",
  "GOOGLE_IOS_CLIENT_ID": ""
}
```

Leave the Apple and Google values as they are until you set those up (see
[Sign in with Apple](#sign-in-with-apple) and [Google sign-in](#google-sign-in)).
Their buttons stay hidden until then.

`supabase/.env` holds provider secrets for your local Supabase. It can stay
empty for now.

Both files are git-ignored. Only ever use the **publishable** key in the app —
never the secret key.

### 5. Run

```bash
flutter run --dart-define-from-file=env.json
```

In VS Code, just press **F5** — the included launch configuration passes the
file for you.

Where `SUPABASE_URL` should point depends on where the app runs:

| Target                         | `SUPABASE_URL`                                                    |
| ------------------------------ | ----------------------------------------------------------------- |
| iOS simulator                  | `http://127.0.0.1:54321`                                          |
| Android emulator or USB device | `http://127.0.0.1:54321`, after `adb reverse tcp:54321 tcp:54321` |
| iPhone                         | `http://<your Mac's local IP>:54321` (same Wi-Fi network)         |

### Useful local URLs

| Service                  | URL                    |
| ------------------------ | ---------------------- |
| Supabase Studio          | http://127.0.0.1:54323 |
| Test inbox (auth emails) | http://127.0.0.1:54324 |

---

## Project structure

```
lib/
├── main.dart              # Bootstrap: env, Supabase, DI, runApp
├── app/
│   ├── app.dart           # Providers + MaterialApp.router
│   ├── bloc_observer.dart # Logs bloc errors
│   ├── di/                # Composition root (the only place get_it is used)
│   └── router/            # Routes, redirects, not-found page
├── core/                  # Shared, feature-agnostic code
│   ├── config/            # Env (compile-time config), AppConfig
│   ├── extensions/
│   ├── forms/             # FormStatus
│   ├── theme/             # AppTheme (light/dark)
│   ├── utils/             # Validators
│   └── widgets/           # Shared form fields and buttons
├── l10n/
│   └── arb/               # app_en.arb — every user-facing string
└── features/
    ├── auth/
    │   ├── bloc/          # AuthBloc — global session state
    │   ├── cubit/         # One cubit per form: login, register, magic link,
    │   │                  # forgot / reset password, social sign-in
    │   ├── data/          # AuthRepository, GoogleAuthClient, models
    │   └── presentation/  # Pages and auth-only widgets
    ├── home/
    ├── onboarding/
    ├── profile/           # ProfileRepository, ProfileCubit, profile page
    └── splash/

supabase/
├── config.jsonc           # Local Supabase settings (auth providers, redirects)
├── migrations/            # Database schema
└── tests/database/        # pgTAP tests for tables and RLS

tool/
├── rename.dart            # Rename the project
└── check_di_usage.sh      # CI check: get_it stays in the composition root
```

`test/` mirrors `lib/`.

## How auth and routing work

```
Supabase onAuthStateChange
        │
        ▼
AuthRepository.user  (Stream<AppUser?>)
        │
        ▼
AuthBloc  →  unknown | authenticated | unauthenticated | passwordRecovery
        │
        ▼
GoRouter redirect (re-runs on every AuthBloc / OnboardingCubit change)
```

| State                         | Destination                                         |
| ----------------------------- | --------------------------------------------------- |
| `unknown` (restoring session) | `/splash`                                           |
| `passwordRecovery`            | `/reset-password`                                   |
| Onboarding not completed      | `/onboarding`                                       |
| `unauthenticated`             | `/login` (or register, magic link, forgot password) |
| `authenticated`               | `/home` (and pages pushed from it, like `/profile`) |

Pages never navigate after a successful login or sign-up. They submit, Supabase
emits a session, and the router moves the user. Navigation logic lives in one
place: `AppRouter._redirect`.

## Deep links

Password reset and magic link emails send users back to the app through a
custom URL scheme:

```
com.pranavk.keystone://login-callback
```

`supabase_flutter` receives the link, exchanges it for a session and emits the
matching auth event. Flutter's own deep linking is turned off so these links
aren't also pushed into go_router as routes. Apple and Google sign-in are
native and don't use deep links.

**Use your own scheme.** `tool/rename.dart` sets it for you. To change it by
hand, update all four places:

| File                                       | Setting                         |
| ------------------------------------------ | ------------------------------- |
| `lib/core/config/app_config.dart`          | `deepLinkScheme`                |
| `ios/Runner/Info.plist`                    | `CFBundleURLSchemes`            |
| `android/app/src/main/AndroidManifest.xml` | `<data android:scheme=...>`     |
| `supabase/config.jsonc`                    | `auth.additional_redirect_urls` |

### Testing an email link locally

1. In the app, tap **Forgot password?** (or the magic link option) and submit your email.
2. Open the test inbox at http://127.0.0.1:54324 and copy the link from the email.
3. Open it **inside the simulator**, so the link reaches the app that requested it:

```bash
# iOS simulator
xcrun simctl openurl booted "<link from the email>"

# Android emulator (after adb reverse tcp:54321 tcp:54321)
adb shell am start -a android.intent.action.VIEW -d "<link from the email>"
```

A reset link opens **Set a new password**; a magic link signs you in. These
links use PKCE, so they only work on the device that asked for them.

If a link has expired or was already used, the app opens and says so —
including when the link is what launched the app.

## Sign in with Apple

Native Sign in with Apple on iOS. It's off until you set it up:

1. In Xcode (`ios/Runner.xcworkspace` → Runner → Signing & Capabilities),
   pick your team and add the **Sign in with Apple** capability.
2. In `supabase/config.jsonc`, the `apple` provider's `client_id` must be your
   iOS bundle ID (`tool/rename.dart` keeps it in sync).
3. Set `"APPLE_SIGN_IN": true` in `env.json`.

Test on a real iPhone; the simulator needs an Apple ID signed in under
Settings. Apple shares the user's name only on their first sign-in; Keystone
saves it straight into their profile.

## Google sign-in

Native Google sign-in on iOS and Android. It's off until you set it up:

1. In [Google Cloud Console](https://console.cloud.google.com/apis/credentials),
   configure the OAuth consent screen and create three OAuth client IDs:
   - **Web application** — used by Supabase to verify sign-ins
   - **iOS** — your bundle ID
   - **Android** — your package name and SHA-1 (see below)
2. Copy the iOS config and set your iOS client's **reversed** client ID
   (shown in Cloud Console as "iOS URL scheme"):

   ```bash
   cp ios/Flutter/GoogleSignIn.xcconfig.example ios/Flutter/GoogleSignIn.xcconfig
   ```

   ```
   GOOGLE_REVERSED_CLIENT_ID = com.googleusercontent.apps.123-abc
   ```

   `Info.plist` reads it through `$(GOOGLE_REVERSED_CLIENT_ID)`. The file is
   git-ignored.

3. In `supabase/.env`, set the Web and iOS client IDs, comma-separated, then
   restart Supabase (`supabase stop && supabase start`):

   ```
   SUPABASE_AUTH_EXTERNAL_GOOGLE_CLIENT_ID=<web ID>,<iOS ID>
   ```

4. In `env.json`, set `GOOGLE_WEB_CLIENT_ID` and `GOOGLE_IOS_CLIENT_ID`.
5. Do a full rebuild of the app (not a hot restart).

**Android SHA-1.** The Android client ID isn't used in code; Google matches
your app by package name and signing certificate. Get the debug SHA-1 with:

```bash
keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android
```

Release builds are signed with a different key, so add a second Android client
with your release (or Play App Signing) SHA-1 before you ship.

Google shares the user's name in the ID token, so it lands in their profile
automatically.

## Localization

All user-facing text lives in `lib/l10n/arb/app_en.arb`. Use it in widgets with
`context.l10n`:

```dart
Text(context.l10n.loginTitle)
```

**Add a string:** add a key to `app_en.arb`, then run `flutter pub get` (or
`flutter gen-l10n`) to regenerate `lib/l10n/gen/`. That folder is generated
and git-ignored. Give every key a `@key` block with a `description`, so
translators know where and how the text is used.

**Add a language:** copy `app_en.arb` to e.g. `app_ml.arb`, set `"@@locale": "ml"`
and translate the values. It's picked up automatically.

## Database

Schema changes live in `supabase/migrations/` and are applied in order.

```bash
supabase migration new add_something   # create a migration file
supabase migration up                  # apply new migrations locally
supabase db reset                      # rebuild from scratch (deletes local data)
supabase test db                       # run the database tests
```

Every table gets row level security. `profiles` shows the pattern: users can
read their own row and update only their display name, and
`supabase/tests/database/` checks those rules.

## Adding a feature

1. Create `lib/features/<name>/` with `data/`, `cubit/` (or `bloc/`) and `presentation/`.
2. Write a repository that wraps your data source and throws your own failure type.
3. Register the repository in `lib/app/di/injection.dart` and provide it in
   `app.dart` with `RepositoryProvider`.
4. In pages, create cubits with `context.read<YourRepository>()`.
5. Add a `GoRoute` in `app_router.dart`, and its strings to `app_en.arb`.
6. If it needs a table, add a migration with RLS and a pgTAP test.
7. Add tests under `test/features/<name>/`.

`features/profile/` is a small, complete example to copy from.

## Swapping the DI package

Keystone uses get_it, but nothing outside the composition root knows that:

- **Constructor injection everywhere** — repositories, blocs and cubits never import get_it.
- **One composition root** — only `lib/app/di/` and `lib/main.dart` use get_it.
- **Widgets read from the tree** — pages use `context.read<T>()`, never `getIt<T>()`.

To switch to injectable, riverpod or manual wiring, rewrite `injection.dart`
and `main.dart`. Nothing else changes. CI enforces the rule with
`tool/check_di_usage.sh`.

## Going to production

When you're ready for a hosted Supabase project:

1. Create a project at [supabase.com](https://supabase.com) and link it:

   ```bash
   supabase link --project-ref <your-project-ref>
   supabase db push
   ```

2. Point `env.json` (or a separate `env.prod.json`) at the project's URL and
   **publishable** key.
3. In the dashboard, under **Authentication → URL Configuration → Redirect
   URLs**, add your deep link (`<your-scheme>://login-callback`).
4. Under **Authentication → Sign In / Providers**, enable the providers you use:
   - **Apple** — add your bundle ID to Client IDs.
   - **Google** — add your Web and iOS client IDs, and turn on **Skip nonce check**.
5. Set up a custom SMTP server so auth emails don't hit the built-in rate limit.

---

## Development

```bash
dart format .                   # format
flutter analyze                 # lint
bash tool/check_di_usage.sh     # DI boundary check
flutter test                    # app tests
supabase test db                # database tests (Supabase must be running)
```

CI runs format, analyze, the DI check, the app tests and the database tests on
every push and pull request, plus a smoke test that renames the project and
checks it still builds and passes.

## Troubleshooting

**`supabase start` fails with a collation version mismatch.** A Docker image
update changed the database's system library. Reset the local database (this
deletes local data):

```bash
supabase stop --no-backup && supabase start
```

**Supabase containers have an unexpected name / wrong project starts.** You ran
the CLI outside the project root. `cd` into the project first.

**Login or sign-up spins and then shows "Request timed out".** The app can't
reach Supabase. Check that `supabase status` shows it running and that
`SUPABASE_URL` matches your target (see [Run](#5-run)). On Android, run
`adb reverse tcp:54321 tcp:54321` again after reconnecting the device. On iOS,
a VPN or proxy on your Mac can also block local requests.

**App stops at launch with "Missing Supabase config".** You ran without
`--dart-define-from-file=env.json`, or `env.json` is missing a key. Changes to
`env.json` need a full restart, not a hot reload.

**An email link opens Safari / the browser instead of the app.** The deep link
scheme isn't registered or doesn't match. Check the four places listed under
[Deep links](#deep-links), restart Supabase after editing `config.jsonc`
(`supabase stop && supabase start`), and do a full rebuild of the app.

**The Apple or Google button doesn't show.** Apple needs `"APPLE_SIGN_IN": true`
and only shows on iOS. Google needs `GOOGLE_WEB_CLIENT_ID`, and on iOS also
`GOOGLE_IOS_CLIENT_ID`.

**Google sign-in fails on Android right after picking an account.** The
Android OAuth client doesn't match the app. Check its package name and that its
SHA-1 is the one for the key that signed this build (debug and release differ).

**Google sign-in fails on iOS.** `ios/Flutter/GoogleSignIn.xcconfig` is missing
or has the wrong value. Fix it and do a full rebuild.

**Install hangs on "Installing app-debug.apk" on an Android phone.** The phone
is waiting for you: unlock it and accept the install prompt. On Honor, Xiaomi
and similar phones, turn off **Verify apps over USB** in Developer options to
stop the prompt.

**VS Code shows "Gradle: Build Error" / "SDK location not found".** Set
`ANDROID_HOME` (usually `$HOME/Library/Android/sdk` on macOS) in your shell
profile and fully restart VS Code.

## Contributing

Issues and pull requests are welcome. Before opening a PR, make sure
`dart format`, `flutter analyze`, the DI check and `flutter test` all pass, and
`supabase test db` too if you changed the database. Use
[Conventional Commits](https://www.conventionalcommits.org/) for commit
messages (`feat:`, `fix:`, `refactor:`, ...).

## License

[MIT](LICENSE) © Pranav K
