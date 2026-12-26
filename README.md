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
| `lib/figure/` | The 3D guide: poses, equipment and the renderer |
| `lib/screens/` | Onboarding, today, workout, finished, calendar, profile |

To add an exercise, give it the same id in `moves.dart` and `figure/motions.dart`,
then use it in `plan.dart`. The tests check that every id has both.

The 3D guide is drawn with `Canvas.drawVertices`, so it needs no GPU plugin.

`SHOTS=/some/folder flutter test` saves a picture of every screen.

The Archivo font is under the SIL Open Font License (`assets/fonts/OFL.txt`).
