<p align="center"><img src="assets/icon/icon.png" width="120" alt="Speech Buttons icon"></p>

# Speech Buttons

A free, open-source **AAC** (augmentative and alternative communication) app
for Android and iOS. Tap a picture button and the device speaks for you.

AAC apps can cost hundreds of dollars. This one is free, has **no ads, no
accounts and no tracking**, and works completely offline.

## Features

- **Speech buttons** with a built-in icon or your own photo. Tap to speak.
- **Pages** to group buttons by topic. A new install starts with four ready
  pages (Common, Food, Activities, Feelings) and 79 buttons.
- **Sentence strip**: tapped buttons line up at the top so a whole sentence
  can be spoken at once ("I want" + "juice"). It stays while moving between
  pages. Long-press a word to remove it.
- **Voice settings**: choose any voice installed on the device, and set the
  speed and pitch.
- **Caregiver lock**: hides add, edit, delete and settings so the board can't
  be changed by accident. Press and hold the lock icon for 2 seconds to
  unlock, with an optional PIN.
- **Backup and restore**: save everything (pages, buttons, photos, voice
  settings) to one file and restore it on another device.
- **Button size**: small, medium or large buttons.
- Drag to rearrange buttons and pages (long press, then drag).
- Light and dark mode, screen reader labels.

## Using the app

1. Open a page (for example **Food**) and tap a button to hear it.
2. Tap **Add Button** to make your own: type the words to speak, then pick an
   icon, take a photo, or choose one from the gallery.
3. When the board is set up, tap the **lock** icon so it can't be changed by
   accident. To unlock, press and hold the lock for 2 seconds.
4. Use **Settings → Save backup** now and then, and keep the file somewhere
   safe.

## Building from source

Requires [Flutter](https://docs.flutter.dev/get-started/install) **3.50 or
newer** (run `flutter upgrade` if yours is older).

```sh
flutter pub get
flutter test          # run the tests
flutter run           # run on a connected phone or emulator
flutter build apk     # build an installable Android APK
```

The project opens directly in Android Studio or VS Code with the Flutter
plugin.

### Release signing (Android)

Release builds are signed with the debug key unless `android/key.properties`
exists:

```properties
storePassword=...
keyPassword=...
keyAlias=upload
storeFile=/absolute/path/to/upload-keystore.jks
```

Never commit `key.properties` or your keystore; both are in `.gitignore`.

## Project layout

```
lib/
  main.dart               app setup and theme
  models/                 page, button and settings data
  providers/              app state (pages, buttons, settings, sentence)
  screens/                page list, button grid, editors, settings
  services/               database, speech, photos, backup
  utils/icon_library.dart the 79 built-in icons
  widgets/                speech button, sentence strip, lock, pickers
tool/generate_icon.dart   draws the app icon (dart run tool/generate_icon.dart)
test/                     unit and widget tests
```

Data lives in a local SQLite database (`speechapp.db`) and photos in the
app's private `button_images` folder.

## Contributing

Bug reports, ideas and pull requests are welcome. Please run `flutter analyze`
and `flutter test` before sending a pull request. If you work with AAC users
(as a parent, therapist or user), feedback on what would help most is
especially valuable.

## License

[MIT](LICENSE)
