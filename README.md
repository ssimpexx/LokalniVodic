# LokalniVodič

Android aplikacija za rezervacijo lokalnih vodenih tur. Vodniki objavijo ture in termine, turisti pa poiščejo ponudbo, rezervirajo mesta in opravijo simulirano plačilo.

Elektronsko in mobilno poslovanje, 2026/27 · Marija Trpkova in Siniša Savić

[Funkcionalna specifikacija](docs/SPECIFIKACIJA.md)

## APK za Cloud Firebase

Shrani konfiguracijo Firebase za `si.uni_lj.fri.lokalni_vodic` v `android/app/google-services.json`. V korenu projekta zaženi `flutter pub get` in `flutter build apk --debug`. APK je v `build/app/outputs/flutter-apk/app-debug.apk`. Za rezervacije nad šest oseb mora projekt Cloud Firestore uporabljati posodobljena pravila iz `firestore.rules`.

## Lokalni zagon

Potrebuješ Flutter, Android SDK (Platform 36 in Platform-Tools), Node.js 22 ali novejši, Javo 21 ali novejšo in Firebase CLI. Uporabi Android 7.0 ali novejši. Na telefonu omogoči razhroščevanje USB.

V korenu repozitorija zaženi emulatorja Firebase in pusti okno odprto.

```powershell
firebase emulators:start --only auth,firestore --project demo-lokalnivodic
```

V drugem oknu zaženi `adb devices` in v ukazih zamenjaj `ID_NAPRAVE` z ID-jem telefona ali emulatorja.

```powershell
adb -s ID_NAPRAVE reverse tcp:9099 tcp:9099
adb -s ID_NAPRAVE reverse tcp:8080 tcp:8080
flutter pub get
flutter run -d ID_NAPRAVE --dart-define=FIREBASE_EMULATOR=true --dart-define=FIREBASE_EMULATOR_HOST=127.0.0.1 --dart-define=DEMO_TOOLS=true
```

V aplikaciji ustvari ločena računa za vlogi **Vodnik** in **Turist**.
