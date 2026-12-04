# RemoteWard Feedback

A Flutter app for collecting bug reports on a device owner's phone. The owner signs in with Google, hands the phone to users who fill in their details, describe the issue and attach screenshots or videos, and later exports every entry to CSV after a fingerprint or PIN check.

Design choices, challenges and planned improvements are in [DESIGN.md](DESIGN.md).

## Screens

1. **Splash**: animated landing screen while the session is restored.
2. **Google login**: only the device owner can get past it.
3. **User details**: name, email, Indian mobile number, with inline validation.
4. **Bug description**: one or more tags (new ones can be added on the spot), short title, description with a character counter.
5. **Media**: photos, screenshots and videos from the camera or gallery (up to 5 files, 50 MB each), with thumbnails and full-screen preview.
6. **Thank you**: Lottie tick and confetti, then back to User details for the next person after a short countdown (length set in Settings).

A notched bottom bar switches between three tabs: **Feedback**, **Entries** and **Settings**. Entries and Settings hold the owner's data, so they share one lock (fingerprint, face or PIN). It locks again when the owner switches back to Feedback to hand the phone over (can be turned off), after 30 seconds in the background, and on sign-out.

**Profile sheet** (owner's avatar on the Feedback tab): today's count against the daily goal as a progress bar, a 7-day bar chart, top tags, edit name, **Export all to CSV**, theme and sign out. It shows counts only, never other people's details, because anyone holding the phone can open it.

**Entries tab**
- **Fuzzy search** across title, name, tags, email, phone, description and device. Tolerates typos ("pryia" finds Priya), prefixes and letters in order ("crsh" finds Crash), ranks title and name matches highest and highlights matches. Phone numbers match exactly, with or without +91.
- **Dates**: All time, Today, Last 7 days, Last 30 days, or any custom range from a date picker.
- **Filter sheet**: tags (any of), with or without attachments, and sort by newest, oldest, name A–Z / Z–A or best match. Active filters show as removable chips.
- Entries are grouped by day and open into a detail view with contact details (tap to copy), the description, attachments (tap to preview) and the device.
- **Export CSV** of what's shown, of all entries, or of a date range.
- **Export history** lists every export with its filters, row count and location; any of them can be shared again.

**Settings tab**: profile name (used in the app and the CSV Device Owner column; the Google account isn't changed), daily goal, thank-you countdown, **tags** (add, rename, recolour, drag to reorder, delete), theme, vibration, lock behaviour, lock now, export history, delete all feedback (asks for the fingerprint/PIN again), sign out and app version.

Deleting a tag keeps it on past entries; it is just no longer offered for new feedback. Renaming a tag renames it on past entries too.

Search runs in Dart (`core/utils/fuzzy_search.dart`) over the entries matching the other filters, which SQLite narrows first. That's quick for the few thousand entries one phone collects; SQLite FTS5 would be the next step for much larger data.

Three themes, saved on the device: **Calm Teal** (default), **Bold Pop** and **Ink**.

## Stack

| Concern | Choice |
|---|---|
| State | `flutter_bloc`: AuthBloc, FeedbackFlowBloc, EntriesBloc, ExportBloc, OwnerLockCubit, TagsCubit, SettingsCubit, StatsCubit, ExportHistoryCubit, ThemeCubit |
| Dependency injection | `get_it` |
| Auth | Firebase Authentication + `google_sign_in` 7.x |
| Database | `sqflite`, behind DAO classes |
| Shared storage | `media_store_plus` (MediaStore → Downloads/RemoteWardFeedback) |
| Biometrics | `local_auth` (fingerprint, face, or device PIN/password) |
| CSV | `csv` |
| Media | `image_picker`, `video_player` |
| Routing | `go_router`: auth redirect and a `StatefulShellRoute` for the three tabs |
| Animation | `flutter_animate`, `animations` (shared-axis), `lottie` |
| Tests | `bloc_test`, `mocktail`, `sqflite_common_ffi` |

## Architecture

```
lib/
  app/        App widget, router, themes (AppPalette ThemeExtension), shared widgets
  core/
    database/ AppDatabase (schema, migrations), OwnerDao, FeedbackDao, TagDao, ExportLogDao
    services/ auth, storage (MediaStore), media picker, biometric, device info, CSV
    di/       get_it registrations
    error/    Failure types shown to the user
    settings/ AppSettings + SettingsRepository (shared_preferences), Haptics
  data/       models (entry, tag, filter, export record) and repositories
  features/   auth, feedback, entries, export, tags, settings, lock
```

Layers: **UI → BLoC → Repository → Service / DAO**. Widgets never touch Firebase, SQLite or the file system directly, and every dependency comes from `get_it`, so tests swap in mocks.

### Data

```
owner(id, firebase_uid UNIQUE, email, display_name, photo_url, nickname,
      created_at)
feedback_entry(id, owner_uid → owner, user_name, user_email, user_phone,
               category, title, description, device_model, os_version,
               app_version, created_at)
entry_tag(entry_id → feedback_entry ON DELETE CASCADE, tag, position)
tag(id, name UNIQUE NOCASE, color, sort_order, created_at)
media_attachment(id, entry_id → feedback_entry ON DELETE CASCADE, type,
                 uri, display_path, file_name, size_bytes, created_at)
export_log(id, file_name, display_path, local_path, entry_count,
           filter_label, created_at)
```

An entry, its tags and its media rows are written in one transaction. Foreign keys are on, and `created_at`, `user_name`, `entry_id` and `entry_tag.tag` are indexed. Migrations run step by step from `schemaVersion` (now 2). Version 2 added tags, the export log and the nickname, and turned each entry's old category into its first tag; `category` still holds the tags joined with commas. Entries keep tag *names*, so deleting a tag from the list doesn't change past entries.

### Files

- Media is copied out of the picker's temporary cache into `Download/RemoteWardFeedback/media/fb_<timestamp>_<n>.<ext>`, so it survives cache clean-up.
- Exports go to `Download/RemoteWardFeedback/feedback_export_<yyyyMMdd_HHmmss>.csv`, with a UTF-8 BOM so Excel reads it correctly.
- Android 10+ writes through MediaStore and needs no storage permission. Android 9 and older use `WRITE_EXTERNAL_STORAGE` (limited to SDK ≤ 28). iOS has no shared Downloads folder, so files go to the app's Documents folder.

CSV columns: `Device Owner | User Details | Bug/Issue | User Device | Description and Media Links`. Bug/Issue reads `[Crash, UI glitch] Title`.

## Security

- **Device owner binding.** The first Google account to sign in is stored as the owner. Any other account is signed out and told which (masked) account owns the device. Every route except login is behind a router guard.
- **Owner lock.** Entries, Settings, export history and CSV export need fingerprint, face or the device PIN/password (`local_auth`). Deleting all feedback asks again.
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

Covers the BLoCs and the owner lock, the device-owner rule, the DAOs on an in-memory SQLite database (transactions, foreign keys, tags, filters, sorting, stats, export log), the version 1 → 2 migration, CSV escaping and injection, the validators and the theme setting.
