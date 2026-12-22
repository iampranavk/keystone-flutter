# Keystone

[![CI](https://github.com/iampranavk/keystone-flutter/actions/workflows/ci.yml/badge.svg)](https://github.com/iampranavk/keystone-flutter/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

**A Flutter + Supabase starter with auth, sessions and routing done right.**
Clone it, configure it, build your features.

Keystone is the part every app needs and nobody wants to rebuild: sign-up,
login, session restore, auth-aware navigation and a clean, tested structure
to grow from. It runs fully locally — no Supabase account needed to start.

---

## Features

- **Email & password auth** — register, login, logout, with email-confirmation support
- **Forgot / reset password** — reset email that deep-links back into the app
- **Session management** — sessions persist and restore on app start
- **Auth-aware routing** — splash → onboarding → login / home, driven by a single redirect
- **Onboarding** — shown once on first launch
- **Bloc architecture** — a global `AuthBloc` for the session, small cubits per form
- **Safe networking** — every auth call is timed out and mapped to one `AuthFailure` type
- **Light & dark themes** — one file to rebrand
- **Tested** — bloc, cubit, repository and navigation tests
- **Strict lints** — [very_good_analysis](https://pub.dev/packages/very_good_analysis), enforced in CI
- **Local-first** — the whole backend runs on your machine with the Supabase CLI
- **Localization-ready** — every string in one ARB file; add a language with one more
- **Magic link sign-in** — passwordless login (and sign-up) by email link
- **User profiles** — a profiles table with row level security, created automatically on sign-up
- **Sign in with Apple** — native sheet, name saved to the profile
- **Google sign-in** — native account picker on iOS and Android

## Tech stack

| Concern              | Package                                                                                        |
| -------------------- | ---------------------------------------------------------------------------------------------- |
| Backend & auth       | [supabase_flutter](https://pub.dev/packages/supabase_flutter)                                  |
| State management     | [flutter_bloc](https://pub.dev/packages/flutter_bloc)                                          |
| Routing              | [go_router](https://pub.dev/packages/go_router)                                                |
| Dependency injection | [get_it](https://pub.dev/packages/get_it) (swappable — see below)                              |
| Local storage        | [shared_preferences](https://pub.dev/packages/shared_preferences)                              |
| Testing              | [bloc_test](https://pub.dev/packages/bloc_test), [mocktail](https://pub.dev/packages/mocktail) |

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

### 2. Start Supabase locally

Run this **from the project root** (the CLI uses the `supabase/` folder in the
current directory):

```bash
supabase start
```

### 1b. Make it yours

Rename the project to your app in one step: Dart package, Android app ID,
iOS bundle ID, display name, deep link scheme and Supabase project ID.

```bash
dart run tool/rename.dart --name my_app --org com.acme --display "My App"
```

Add `--dry-run` to preview the changes first. Run it on a clean git tree so
the rename is easy to review.

The first run pulls Docker images and takes a few minutes. When it finishes it
prints your local **API URL** and **publishable key**.

### 3. Configure the app

```bash
cp env.example.json env.json
```

```bash
cp supabase/.env.example supabase/.env
```

Fill `env.json` with the values from `supabase start`:

```json
{
  "SUPABASE_URL": "http://127.0.0.1:54321",
  "SUPABASE_PUBLISHABLE_KEY": "sb_publishable_..."
}
```

`env.json` is git-ignored. Only ever use the **publishable** key in the app —
never the secret key.

### 4. Run

```bash
flutter run --dart-define-from-file=env.json
```

In VS Code, just press **F5** — the included launch configuration passes the
file for you.

**Android emulator:** forward the Supabase port so `127.0.0.1` reaches your
machine:

```bash
adb reverse tcp:54321 tcp:54321
```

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
│   ├── config/            # Env (compile-time config)
│   ├── extensions/
│   ├── forms/             # FormStatus
│   ├── theme/             # AppTheme (light/dark)
│   ├── utils/             # Validators
│   └── widgets/           # EmailField, PasswordField, LoadingButton
└── features/
    ├── auth/
    │   ├── bloc/          # AuthBloc — global session state
    │   ├── cubit/         # LoginCubit, RegisterCubit — one per form
    │   ├── data/          # AuthRepository + models
    │   └── presentation/  # Pages and auth-only widgets
    ├── home/
    ├── onboarding/
    └── splash/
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
AuthBloc  →  unknown | authenticated | unauthenticated
        │
        ▼
GoRouter redirect (re-runs on every AuthBloc / OnboardingCubit change)
```

| State                         | Destination               |
| ----------------------------- | ------------------------- |
| `unknown` (restoring session) | `/splash`                 |
| Onboarding not completed      | `/onboarding`             |
| `unauthenticated`             | `/login` (or `/register`) |
| `authenticated`               | `/home`                   |

Pages never navigate after a successful login or sign-up. They submit, Supabase
emits a session, and the router moves the user. Navigation logic lives in one
place: `AppRouter._redirect`.

## Deep links

Auth emails (password reset and magic links now; OAuth later) send users back
to the app through a custom URL scheme:

```
com.pranavk.keystone://login-callback
```

`supabase_flutter` receives the link, exchanges it for a session and emits the
matching auth event. Flutter's own deep linking is turned off so these links
aren't also pushed into go_router as routes.

**Use your own scheme.** `tool/rename.dart` sets it for you. To change it by
hand, update all four places:

| File                                       | Setting                         |
| ------------------------------------------ | ------------------------------- |
| `lib/core/config/app_config.dart`          | `deepLinkScheme`                |
| `ios/Runner/Info.plist`                    | `CFBundleURLSchemes`            |
| `android/app/src/main/AndroidManifest.xml` | `<data android:scheme=...>`     |
| `supabase/config.jsonc`                    | `auth.additional_redirect_urls` |

For a hosted Supabase project, also add the URL under **Authentication → URL
Configuration → Redirect URLs** in the dashboard.

### Testing a reset link locally

1. In the app, tap **Forgot password?** and submit your email.
2. Open the test inbox at http://127.0.0.1:54324 and copy the link from the email.
3. Open it **inside the simulator**, so the link reaches the app that requested it:

```bash
# iOS simulator
xcrun simctl openurl booted "<link from the email>"

# Android emulator (after adb reverse tcp:54321 tcp:54321)
adb shell am start -a android.intent.action.VIEW -d "<link from the email>"
```

The app should open on **Set a new password**. Reset links use PKCE, so they
only work on the device that asked for them.

If a link has expired or was already used, the app opens and shows _"This link
is invalid or has expired"_ with a **Request new link** action — including when
the link is what launched the app.

## Localization

All user-facing text lives in `lib/l10n/arb/app_en.arb`. Use it in widgets with
`context.l10n`:

​`dart
Text(context.l10n.loginTitle)
​`

**Add a string:** add a key to `app_en.arb`, then run `flutter pub get` (or
`flutter gen-l10n`) to regenerate `lib/l10n/gen/`. That folder is generated
and git-ignored.
Give every key a `@key` block with a `description`, so translators know
where and how the text is used.

**Add a language:** copy `app_en.arb` to e.g. `app_ml.arb`, set `"@@locale": "ml"`
and translate the values. It's picked up automatically.

## Database

Schema changes live in `supabase/migrations/` and are applied in order.

​`bash
supabase migration new add_something   # create a migration file
supabase migration up                  # apply new migrations locally
supabase db reset                      # rebuild from scratch (deletes local data)
supabase test db                       # run the database tests
​`

Every table gets row level security. `profiles` shows the pattern: users can
read and update only their own row, and `supabase/tests/database/` checks
those rules.

## Adding a feature

1. Create `lib/features/<name>/` with `data/`, `cubit/` (or `bloc/`) and `presentation/`.
2. Write a repository that wraps your data source and throws your own failure type.
3. Register the repository in `lib/app/di/injection.dart` and provide it in
   `app.dart` with `RepositoryProvider`.
4. In pages, create cubits with `context.read<YourRepository>()`.
5. Add a `GoRoute` in `app_router.dart`.
6. Add tests under `test/features/<name>/`.

## Swapping the DI package

Keystone uses get_it, but nothing outside the composition root knows that:

- **Constructor injection everywhere** — repositories, blocs and cubits never import get_it.
- **One composition root** — only `lib/app/di/` and `lib/main.dart` use get_it.
- **Widgets read from the tree** — pages use `context.read<T>()`, never `getIt<T>()`.

To switch to injectable, riverpod or manual wiring, rewrite `injection.dart`
and `main.dart`. Nothing else changes. CI enforces the rule with
`tool/check_di_usage.sh`.

---

## Development

```bash
dart format .                   # format
flutter analyze                 # lint
bash tool/check_di_usage.sh     # DI boundary check
flutter test                    # tests
```

CI runs all four on every push and pull request.

## Troubleshooting

**`supabase start` fails with a collation version mismatch.** A Docker image
update changed the database's system library. Reset the local database (this
deletes local data):

```bash
supabase stop --no-backup && supabase start
```

**Supabase containers have an unexpected name / wrong project starts.** You ran
the CLI outside the project root. `cd` into `keystone-flutter` first.

**Login or sign-up spins and then shows "Request timed out".** The app can't
reach Supabase. Check that `supabase status` shows it running, that `env.json`
uses `http://127.0.0.1:54321`, and on the Android emulator that you ran
`adb reverse tcp:54321 tcp:54321`. On the iOS simulator, a VPN or proxy on your
Mac can also block local requests.

**App stops at launch with "Missing Supabase config".** You ran without
`--dart-define-from-file=env.json`, or `env.json` is missing a key. Changes to
`env.json` need a full restart, not a hot reload.

**A reset link opens Safari / the browser instead of the app.** The deep link
scheme isn't registered or doesn't match. Check the four places listed under
[Deep links](#deep-links), restart Supabase after editing `config.jsonc`
(`supabase stop && supabase start`), and do a full rebuild of the app.

**VS Code shows "Gradle: Build Error" / "SDK location not found".** Set
`ANDROID_HOME` (usually `$HOME/Library/Android/sdk` on macOS) in your shell
profile and fully restart VS Code.

## Sign in with Apple

Native Sign in with Apple on iOS. It's off until you set it up:

1. In Xcode (`ios/Runner.xcworkspace` → Runner → Signing & Capabilities),
   pick your team and add the **Sign in with Apple** capability.
2. In `supabase/config.jsonc`, the `apple` provider's `client_id` must be your
   iOS bundle ID (`tool/rename.dart` keeps it in sync).
3. Set `"APPLE_SIGN_IN": true` in `env.json`.

Apple shares the user's name only on their first sign-in; Keystone saves it
straight into their profile.

## Google sign-in

Native Google sign-in on iOS and Android. It's off until you set it up:

1. In Google Cloud Console, configure the OAuth consent screen and create
   three OAuth client IDs: **Web**, **iOS** (your bundle ID) and **Android**
   (your package name and SHA-1).
2. In `ios/Runner/Info.plist`, add your iOS client's URL scheme
   (`com.googleusercontent.apps.…`) to `CFBundleURLSchemes`.
3. Copy `supabase/.env.example` to `supabase/.env` and set
   `SUPABASE_AUTH_EXTERNAL_GOOGLE_CLIENT_ID` to `<web ID>,<iOS ID>`, then
   restart Supabase.
4. Set `GOOGLE_WEB_CLIENT_ID` and `GOOGLE_IOS_CLIENT_ID` in `env.json`.

Google shares the user's name in the ID token, so it lands in their profile
automatically.

## Roadmap

- [x] Email & password auth with session restore
- [x] Auth-aware routing, onboarding, splash
- [x] Forgot / reset password
- [x] Auth deep links
- [x] Magic link sign-in
- [x] Sign in with Apple
- [ ] Google sign-in
- [x] User profiles table with RLS
- [x] Localization

## Contributing

Issues and pull requests are welcome. Before opening a PR, make sure
`dart format`, `flutter analyze`, the DI check and `flutter test` all pass.
Use [Conventional Commits](https://www.conventionalcommits.org/) for commit
messages (`feat:`, `fix:`, `refactor:`, ...).

## License

[MIT](LICENSE) © Pranav K
