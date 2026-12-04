# RemoteWard Feedback

A Flutter app for collecting bug reports on a device owner's phone. The owner signs in with Google, hands the phone to users who fill in their details, describe the issue and attach screenshots or videos, and later exports every entry to CSV after a fingerprint or PIN check.

## Screens

1. **Splash**: animated landing screen while the session is restored.
2. **Google login**: only the device owner can get past it.
3. **User details**: name, email, Indian mobile number, with inline validation.
4. **Bug description**: category, short title, description with a character counter.
5. **Media**: photos, screenshots and videos from the camera or gallery (up to 5 files, 50 MB each), with thumbnails and full-screen preview.
6. **Thank you**: Lottie tick and confetti, then back to User details for the next person after a short countdown.

From the owner's avatar: entry count, **View entries**, **Export all to CSV** (biometric check first), theme switch and sign out. The menu itself shows no user data, because anyone holding the phone can open it.

**Entries screen** (unlocked with fingerprint, face or PIN): every saved entry grouped by day, category filters, infinite scroll, and **fuzzy search** across title, name, category, email, phone, description and device. Search tolerates typos ("pryia" finds Priya), prefixes and letters in order ("crsh" finds Crash), ranks title and name matches highest, and highlights matches. Phone numbers match exactly, with or without +91. Each entry opens into a detail view with contact details (tap to copy), the description, attachments (tap to preview) and the device. CSV export is available from this screen too.

Search runs in Dart (`core/utils/fuzzy_search.dart`) over the entries in the current category. That's quick for the few thousand entries one phone collects; SQLite FTS5 would be the next step for much larger data.

Three themes, saved on the device: **Calm Teal** (default), **Bold Pop** and **Ink**.

## Stack

| Concern | Choice |
|---|---|
| State | `flutter_bloc` (AuthBloc, FeedbackFlowBloc, ExportBloc, ThemeCubit) |
| Dependency injection | `get_it` |
| Auth | Firebase Authentication + `google_sign_in` 7.x |
| Database | `sqflite`, behind DAO classes |
| Shared storage | `media_store_plus` (MediaStore → Downloads/RemoteWardFeedback) |
| Biometrics | `local_auth` (fingerprint, face, or device PIN/password) |
| CSV | `csv` |
| Media | `image_picker`, `video_player` |
| Routing | `go_router` with an auth redirect |
| Animation | `flutter_animate`, `animations` (shared-axis), `lottie` |
| Tests | `bloc_test`, `mocktail`, `sqflite_common_ffi` |

## Architecture

```
lib/
  app/        App widget, router, themes (AppPalette ThemeExtension), shared widgets
  core/
    database/ AppDatabase (schema, migrations), OwnerDao, FeedbackDao
    services/ auth, storage (MediaStore), media picker, biometric, device info, CSV
    di/       get_it registrations
    error/    Failure types shown to the user
  data/       models and repositories
  features/   auth, feedback, export: each with bloc/ and view/
```

Layers: **UI → BLoC → Repository → Service / DAO**. Widgets never touch Firebase, SQLite or the file system directly, and every dependency comes from `get_it`, so tests swap in mocks.

### Data

```
owner(id, firebase_uid UNIQUE, email, display_name, photo_url, created_at)
feedback_entry(id, owner_uid → owner, user_name, user_email, user_phone,
               category, title, description, device_model, os_version,
               app_version, created_at)
media_attachment(id, entry_id → feedback_entry ON DELETE CASCADE, type,
                 uri, display_path, file_name, size_bytes, created_at)
```

An entry and its media rows are written in one transaction. Foreign keys are on, `created_at` and `entry_id` are indexed, and migrations run step by step from `schemaVersion`.

### Files

- Media is copied out of the picker's temporary cache into `Download/RemoteWardFeedback/media/fb_<timestamp>_<n>.<ext>`, so it survives cache clean-up.
- Exports go to `Download/RemoteWardFeedback/feedback_export_<yyyyMMdd_HHmmss>.csv`, with a UTF-8 BOM so Excel reads it correctly.
- Android 10+ writes through MediaStore and needs no storage permission. Android 9 and older use `WRITE_EXTERNAL_STORAGE` (limited to SDK ≤ 28). iOS has no shared Downloads folder, so files go to the app's Documents folder.

CSV columns: `Device Owner | User Details | Bug/Issue | User Device | Description and Media Links`.

## Security

- **Device owner binding.** The first Google account to sign in is stored as the owner. Any other account is signed out and told which (masked) account owns the device. Every route except login is behind a router guard.
- **Biometric gate on export.** Fingerprint, face or the device PIN/password, through `local_auth`.
- **CSV injection guard.** Cells that start with `=`, `+`, `-`, `@`, tab or CR are prefixed with `'`.
- **Input validation** with length limits on every field.
- **Release build** is minified and obfuscated (`--obfuscate --split-debug-info`).
- **Firebase config is committed on purpose.** `google-services.json` and `firebase_options.dart` identify the project; they are not secrets. Sign-in only works from builds signed with keys whose SHA fingerprints are registered in Firebase. The release keystore and its passwords are not in the repo.

## Running it

```bash
flutter pub get
flutter run
```

To use your own Firebase project instead: run `flutterfire configure`, enable the Google provider in Firebase Authentication, and add your debug SHA-1 and SHA-256 (`keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android`).

### Release APK

Create `android/key.properties` (ignored by git):

```properties
storePassword=...
keyPassword=...
keyAlias=...
storeFile=/absolute/path/to/release.jks
```

Then:

```bash
flutter build apk --release --obfuscate --split-debug-info=build/symbols
```

Without `key.properties` the release build falls back to the debug key.

## Tests

```bash
flutter analyze
flutter test
```

Covers all three BLoCs, the device-owner rule, the DAOs on an in-memory SQLite database (including transaction rollback and foreign keys), CSV escaping and injection, the validators and the theme setting.
