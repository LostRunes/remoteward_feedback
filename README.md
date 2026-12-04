# RemoteWard Feedback

A Flutter app for collecting bug reports on a device owner's phone. The owner signs in with Google, hands the phone to users who fill in their details, a bug description and media, and later exports every entry to CSV after a biometric check.

> Work in progress. This README grows with the app.

## Stack

| Concern | Choice |
|---|---|
| State | `flutter_bloc` |
| Dependency injection | `get_it` |
| Auth | Firebase Authentication + `google_sign_in` 7.x |
| Routing | `go_router` with an auth redirect |
| Logging | `logger` |
| Tests | `bloc_test`, `mocktail` |

## Architecture

```
lib/
  app/          App widget, theme, router
  core/         DI, services (FirebaseAuth + GoogleSignIn wrapper), failures, logging
  data/         models and repositories
  features/     auth, feedback (one folder per feature: bloc/ + view/)
```

Layers: **UI → BLoC → Repository → Service**. Widgets never call Firebase directly.

### Device owner
The first Google account that signs in owns the device. Any other account is signed out and told which (masked) account the device belongs to.

## Running it

```bash
flutter pub get
flutter run
```

The Firebase config (`android/app/google-services.json`, `lib/firebase_options.dart`) is committed on purpose. These values identify the Firebase project; they are not secrets, and access is controlled by Firebase Auth and the SHA-1/SHA-256 fingerprints registered for the Android app. To build against your own Firebase project, run `flutterfire configure` and add your debug SHA-1 and SHA-256 in the Firebase console.

## Tests

```bash
flutter analyze
flutter test
```
