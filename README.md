# Nexora Tutor App

Flutter mobile app for **Nexora Tutor**. Private tutors manage classes, students, QR attendance and fees from their phone.

Server: [nexora-tutor-server](https://github.com/isuru370/nexora-tutor-server)

## First time setup (Windows)

This repo has the Dart code only. Create the Android / iOS folders once:

```bash
flutter create . --org lk.nexorait --project-name nexora_tutor --platforms android,ios
flutter pub get
```

`flutter create .` does not touch `lib/`, `test/` or `pubspec.yaml` that are already here.

**Local server over http:** Android blocks plain http by default. For testing with `php artisan serve`, open `android/app/src/debug/AndroidManifest.xml` and add `android:usesCleartextTraffic="true"` to the `<application>` tag (debug builds only).

## Run

Start the server on your PC (`php artisan serve --host 0.0.0.0`), then:

```bash
# Android emulator (talks to your PC at 10.0.2.2:8000)
flutter run

# Real phone on the same Wi-Fi
flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8000

# Live server
flutter build apk --dart-define=API_BASE_URL=https://tutor.nexorait.lk
```

With `SMS_DRIVER=log` on the server, the login code is in the server's `storage/logs/laravel.log`.

## Sign-up

Phone + SMS code → **name** → **profile** → **waiting for Nexora** → the app.
The server sends `stage` (`register`, `profile`, `pending`, `rejected`, `suspended`, `ready`) and the app shows that screen.
Email is checked with a 6-digit code; the app works before that, with a "Verify your email" strip.

## Offline

- Login needs internet (the SMS code).
- After login the session is saved on the phone (secure storage), so the app opens and works without internet.
- Classes: the list is kept on the phone. A class made offline is saved on the phone (with a `client_uuid`) and sent when the app is online again (pull down to refresh, or Retry). The server makes each uuid only once.
- Sync is automatic (`core/sync/auto_sync.dart`): when the internet comes back, when the app is opened again, and every 2 minutes while something is waiting. Pull down to sync at once.
- Everything ends up in the server's MySQL database; the phone copy is only for working offline.
- Logout wipes everything saved on the phone.

## Tests

```bash
flutter test
```

## Structure

Clean Architecture, one folder per feature:

```
lib/
  core/
    di/            get_it wiring (injection.dart)
    error/         Failure (what the UI sees when something goes wrong)
    network/       ApiClient (JSON, token, timeouts)
    storage/       secure storage (token + offline session)
    theme/         Nexora colours
    utils/ widgets/
  features/
    auth/
      domain/        entities, repository interface, use cases (pure Dart)
      data/          models (JSON), remote + local data sources, repository impl
      presentation/  cubits + pages (phone -> SMS code -> onboarding)
    classes/
      domain/        TutorClass, ClassCategory, FeeOption, use cases (+ validation)
      data/          API + offline copy and pending saves (secure storage)
      presentation/  classes list, one-page "New class" form, class page
    students/
      domain/        Student, AddStudent (same checks as the server)
      data/          API + offline copy; offline adds keep their photo until sent
      presentation/  Students tab (search), quick "New student" form, QR card scanner
    profile/
      presentation/  register (name), profile (photo, logo, subjects, grades,
                     SMS sender name with prices), email code, waiting for Nexora
    intro/
      presentation/  3 welcome slides (shown once, before the first login)
    home/
      presentation/
```

The rule: `presentation` -> `domain` <- `data`. Pages and cubits only use use cases; only `data` knows about HTTP and storage.
