# RemoteWard Feedback: Design Document

A Flutter app for collecting bug reports on a device owner's phone. The owner signs in with Google and hands the phone to people who enter their details, describe the issue and attach media. The owner can then export everything to CSV after a fingerprint or PIN check.

Source code: <https://github.com/LostRunes/remoteward_feedback>. Setup, schema and build steps are in the README.

## 1. Design choices

### Architecture

The app is split into four layers: **UI → BLoC → Repository → Service / DAO**.

- Widgets only send events and render states.
- Repositories hold the business rules: the device-owner check, export logic and search ranking.
- Services and DAOs are the only code that touches Firebase, SQLite, MediaStore or the biometric API.

Every dependency is registered in `get_it`, so tests can swap in mocks or an in-memory database without changing app code. The code is organised by feature (`auth`, `feedback`, `entries`, `export`, `tags`, `settings`, `lock`), each with its own `bloc/` and `view/` folders.

### State management

- I used `flutter_bloc`, as the brief asks: full Blocs where events matter, Cubits for simple state.
- **FeedbackFlowBloc** owns the whole five-step flow in one state object. Going back keeps what was typed, and the entry is saved only at the end.
- **EntriesBloc** debounces search input and drops stale results. It also listens to a change stream from the repository, so the list refreshes when a new entry is saved or data is deleted in another tab.

### Data storage

- **sqflite behind DAOs.** I chose it over drift to keep the SQL visible and avoid code generation.
- **Six tables:**
  - `owner`
  - `feedback_entry`
  - `media_attachment`
  - `entry_tag`
  - `tag`
  - `export_log`
- **Data integrity:**
  - An entry, its tags and its media rows are written in one transaction.
  - Foreign keys are enforced, with cascading deletes.
  - The columns used for sorting and filtering are indexed.
- **Migrations** run step by step from `schemaVersion`. Version 2 added tags, the export log and the owner nickname. It converted existing data in place, and a test checks this on a real version 1 database file.
- **Tags are stored by name on each entry,** not as a foreign key:
  - Deleting a tag from the list never changes past reports.
  - Renaming a tag updates past reports in the same transaction.

### Device owner

- The first Google account that signs in is stored as the device owner.
- Any other account is signed out immediately. The message shows a masked version of the owner's email, so the person knows whose phone it is.
- A router guard keeps every screen except Login behind authentication.

### Protecting the owner's data

The phone is handed to strangers, so I separated what a stranger can see from what only the owner can see.

- The **Feedback** tab and the profile sheet show counts only, never other people's details.
- The **Entries** and **Settings** tabs, export history and CSV export sit behind one shared lock: fingerprint, face or device PIN, using `local_auth`.
- **When the lock turns back on:**
  - When the owner switches back to the Feedback tab to hand the phone over.
  - After 30 seconds in the background.
  - On sign-out.
- **Deleting all feedback** asks for the fingerprint or PIN again, even when the tabs are unlocked.

### Scoped storage

- Media is copied out of the image picker's temporary cache into `Download/RemoteWardFeedback/media/`, so attachments survive cache clean-up.
- CSV exports are saved to `Download/RemoteWardFeedback/`.
- **How files are saved:**
  - Android 10 and newer: through MediaStore (`media_store_plus`), which needs no storage permission.
  - Android 9 and older: falls back to `WRITE_EXTERNAL_STORAGE`, limited to those versions in the manifest.
- **The CSV file:**
  - Uses the exact columns from the brief: `Device Owner | User Details | Bug/Issue | User Device | Description and Media Links`.
  - Starts with a UTF-8 BOM so Excel opens it correctly.
  - Is protected against CSV formula injection.

### Search and filters

- SQLite narrows the entries first, by date range, tags and whether they have attachments.
- A fuzzy matcher written in Dart then ranks what's left:
  - It tolerates typos ("pryia" finds Priya) and matches letters in order ("crsh" finds Crash).
  - Title and name matches rank highest.
  - Phone numbers match exactly, with or without +91.
- This is fast for the few thousand entries one phone collects, and it needs no extra index to maintain.
- Exports can cover what's currently shown, all entries, or a date range. Each export is recorded in Export history, where it can be shared again.

### UI and UX

- **Three themes,** saved on the device: Calm Teal, Bold Pop and Ink. All colours come from one `ThemeExtension`.
- **Navigation:** shared-axis transitions between the feedback steps, and a custom notched bottom bar whose highlight slides between the tabs.
- **Animation:**
  - Lottie and confetti on the Thank-you screen, which counts down and returns to User Details for the next person.
  - Staggered entrance animations throughout the app.
- **Forms:** inline validation with length limits, and an Indian mobile number format.
- **Owner settings:** a daily collection goal, the length of the Thank-you countdown, tag management (add, rename, recolour, reorder, delete), vibration on or off, and lock behaviour.

### Quality

- 94 unit and bloc tests cover:
  - all BLoCs and the lock;
  - the device-owner rule;
  - the DAOs on a real in-memory SQLite database, including transactions, foreign keys, filters, sorting and statistics;
  - the version 1 → 2 migration;
  - CSV escaping and injection;
  - the validators.
- `flutter analyze` reports no issues.
- The release build is minified with R8 and obfuscated, and signed with a release key that isn't in the repo.

## 2. Challenges faced

1. **Google Sign-In 7.x.** The plugin's API changed completely in version 7: `initialize()`, then `authenticate()`, and no more `signIn()`. Most examples online are for the old API. Release builds also need the release key's SHA-1 and SHA-256 registered in Firebase, or sign-in fails with a developer error even though debug builds work.
2. **Biometrics on Android.** `local_auth` needs the main activity to be a `FlutterFragmentActivity`, or the prompt never appears. I also had to handle phones without a fingerprint enrolled, by falling back to the device PIN or password.
3. **The lock firing at the wrong time.** The system PIN screen and the Android share sheet both send the app to the background. A simple "lock when paused" rule therefore locked the app in the middle of an unlock or a share. I solved it by locking only after 30 seconds away. The clock can be injected, so tests check the timing without waiting.
4. **Scoped storage across Android versions.** MediaStore behaves differently before and after Android 10. Picked files live in a temporary cache that Android can clear, so they had to be copied before saving the entry. R8 also stripped classes that `media_store_plus` loads through Gson at runtime, and that only broke in release builds. I fixed it with ProGuard keep rules.
5. **Changing the schema once there was real data.** Moving from a single category to multiple tags meant migrating existing entries without losing anything. The migration copies each entry's category into its first tag, and a test runs it against a real version 1 database file.
6. **Keeping tabs in sync.** Each tab keeps its own navigation stack, so a list could be out of date after a new entry was saved or data was deleted in another tab. A change stream from the repository fixed this.
7. **Testing without a USB cable.** I couldn't run debug builds on a phone over USB, so every on-device test meant building a signed release APK and sideloading it. That made the unit tests and the in-memory database tests more important for catching problems early.

## 3. Improvements with more time

- **Cloud backup and sync.** Optional Firestore or Cloud Storage upload of entries and media, so data survives a lost phone and can be read from a dashboard. Firebase Auth is already in place.
- **Encryption at rest.** Encrypt the database with SQLCipher and keep the key in the Android Keystore. Right now the data relies on Android's app sandbox.
- **Scale search.** Move to SQLite FTS5 once entry counts reach tens of thousands, instead of ranking in Dart.
- **Media handling.** Compress images and videos before saving, and annotate screenshots (drawing and blurring sensitive areas) inside the app.
- **More testing:**
  - widget and golden tests for the screens;
  - integration tests on a real device for sign-in, MediaStore and biometrics;
  - a GitHub Actions pipeline that runs analysis, tests and the release build on every push.
- **Crash reporting and analytics** with Firebase Crashlytics, to see real-world failures.
- **Accessibility and localisation:** screen reader labels, large-text layouts, and Hindi and Kannada translations.
- **More export formats:** Excel or PDF reports, and the option to bundle media files into a ZIP with the CSV.
- **Multiple owners or devices,** with roles, for teams that share phones.
- **iOS.** The code mostly supports it, but saving to a Downloads-like folder and the release setup haven't been tested on an iPhone.
