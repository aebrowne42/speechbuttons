# CLAUDE.md

Guidance for Claude Code (and human contributors) working in this repository.

## What this is

Speech Buttons is a free, open-source AAC (augmentative and alternative
communication) app built with Flutter for Android and iOS. Users tap picture
buttons, grouped into pages, to speak words aloud with the device's
text-to-speech voice, and can chain them into sentences.

Core principles, which changes must keep:

- **Fully offline and private.** No internet permission, no analytics, no ads,
  no accounts. Do not add network-dependent packages or permissions.
- **Simple for the person communicating.** Large targets, few taps, nothing
  that can be changed by accident while the caregiver lock is on.
- **Never lose user data.** Pages, buttons and photos represent hours of a
  caregiver's work. Database changes need migrations, and backups must restore.

## Commands

```bash
flutter pub get
flutter analyze                 # must report "No issues found!"
flutter test                    # all tests must pass
flutter run                     # on a connected device or emulator
flutter build apk --release --split-per-abi
flutter build appbundle --release   # for Google Play
dart run tool/generate_icon.dart     # regenerate launcher icons
```

Requires Flutter 3.50+ (Dart 3.14+).

## Code conventions

- Import Material from `package:material_ui/material_ui.dart`, not the
  deprecated `package:flutter/material.dart`.
- Dart 3.14 private named parameters are used for injected dependencies,
  e.g. `DatabaseService({this._factory, this._path})`.
- State management is `provider` (`ChangeNotifier`s in `lib/providers/`).
  Services in `lib/services/` hold no UI code and are injectable for tests.
- Show user-facing errors with `showSnack` (`lib/utils/snack.dart`), and turn
  exceptions into readable messages with `errorMessage`
  (`lib/utils/errors.dart`).
- Every interactive control needs a tooltip or a `Semantics` label so screen
  readers can announce it.

## Layout

```
lib/
  main.dart              app entry and provider wiring
  models/                PageModel, ButtonModel, AppSettings
  providers/             pages, buttons, settings, sentence strip
  screens/               page list (home), button grid, editors, settings
  services/              database (sqflite), TTS, images, backup, starter content
  utils/                 built-in icon library, error/snackbar helpers
  widgets/               reusable UI (speech button, sentence bar, lock, pickers)
test/                    unit and widget tests (sqflite_common_ffi)
tool/generate_icon.dart  draws the launcher icon for Android and iOS
```

## Data model and compatibility rules

- SQLite database `speechapp.db`, currently **version 2**, tables `pages`,
  `buttons` and `app_settings`. Any schema change must bump
  `DatabaseService.version`, add an `_onUpgrade` step, and add a test that
  upgrades from the previous version. Existing installs must keep their data.
- `buttons.image_path` is either `icon:<name>` (built-in icon from
  `IconLibrary`) or `file:<absolute path>` (a photo in
  `<app documents>/button_images/`). Never rename built-in icons: saved
  buttons refer to them by name.
- Photos are resized to at most 1000px and saved as JPEG by `ImageService`.
  Delete a photo only when no button still uses it
  (`countButtonsUsingImage`).
- Backups are a zip with `backup.json` (format `speech-buttons-backup`,
  `version: 1`) plus `images/`. If the format changes, bump the version and
  keep restoring older backups. Settings in `AppSettings.deviceOnlyKeys`
  (lock and PIN) are never exported or overwritten on restore.
- The Android application ID `com.speechapp.speechapp` must not change, or
  Google Play updates will break.

## Testing

Tests use a real SQLite database via `sqflite_common_ffi`
(`test/helpers.dart` -> `memoryDb()`) and a `FakeTtsEngine` that records what
would be spoken. Widget tests in `test/app_test.dart` cover tapping buttons,
the sentence strip, the caregiver lock and creating pages and buttons. Add
tests alongside any behaviour change.

## Release signing

Release builds are signed with `android/key.properties` (storeFile,
storePassword, keyAlias, keyPassword); without it they fall back to the debug
key. Keystores and `key.properties` are git-ignored and must never be
committed.
