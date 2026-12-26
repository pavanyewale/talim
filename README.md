# talim
Your trainer, every day. A seven-day gym or yoga plan, made for your age, body and level.

One Flutter app for the web, iOS and Android.

## Run it
```sh
flutter pub get
flutter run -d chrome        # or a connected phone
flutter test
```

## Build it
```sh
flutter build web --release                 # build/web
flutter build apk --release                 # build/app/outputs/flutter-apk
flutter build ipa                           # needs an Apple signing team
```

Before a store release, choose the app id (now `com.talim.talim`) and add your
own signing keys. The Android release build is signed with the debug key.

## Where things are
| Path | What it holds |
| --- | --- |
| `lib/data/plan.dart` | Rules that turn a profile into a week |
| `lib/data/moves.dart` | Exercise names and coaching text |
| `lib/data/store.dart` | Profile, history and progress, saved on the device |
| `assets/talim-3d/` | The 3D guide: bodies, poses, equipment and drawing |
| `lib/figure/` | Shows the 3D guide and tells it what to do |
| `lib/screens/` | Onboarding, today, workout, finished, calendar, profile |

`body-data.js` and `talim-3d.js` come from the Talim design. Copy new versions
over them as they are. `stage.js` connects them to the app. On iOS and Android
the guide runs in a web view (`stage.html`); on the web it runs in the page.

To add an exercise, it has to be in `talim-3d.js` first. Then add the same id to
`moves.dart` and use it in `plan.dart`. The tests check that the ids match.

`SHOTS=/some/folder flutter test` saves a picture of every screen.

The Archivo font is under the SIL Open Font License (`assets/fonts/OFL.txt`).
