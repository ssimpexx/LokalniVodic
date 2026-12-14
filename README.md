# LokalniVodič

LokalniVodič je slovenska aplikacija za Android, pripravljena za predmet Elektronsko in mobilno poslovanje. Vodniki objavijo ture in termine. Turisti rezervirajo mesta, izvedejo simulirano plačilo in spremljajo status. Firebase Authentication upravlja prijavo, Firestore pa hrani podatke.

## Najhitrejši zagon predstavitve v sistemu Windows

Na pripravljenem računalniku odpri mapo `outputs` v Raziskovalcu in izberi eno možnost.

- **Zaženi seminar.cmd** odpre Android Emulator `LokalniVodicTest` in zažene aplikacijo.
- **Zaženi seminar na telefonu.cmd** uporabi priključen telefon Android z omogočenim razhroščevanjem USB. Telefon odkleni in po potrebi potrdi poziv.
- Obe datoteki uporabita **LokalniVodic-Demo.apk** in zaženeta lokalna emulatorja Firebase. Po ponovni priključitvi telefona še enkrat zaženi datoteko za telefon, da se obnovi posredovanje vrat.

Datoteke za dvojni klik so del pripravljenega okolja s sosednjo mapo `work`. Na drugem računalniku uporabi spodnje korake. Za vajo si v aplikaciji prek **Nov račun? Registriraj se** ustvari dva računa z različnima naslovoma in vlogama **Vodnik** in **Turist**. Uporabi gesli, ki ju lahko hitro vpišeš. [Petminutni scenarij za dva študenta](docs/DEMO.md)

Pred izklopom računalnika odpri **Save LokalniVodic demo.cmd** in počakaj, da se podatki shranijo. Naslednji zagon uporabi ta izvoz.

## Zagon iz repozitorija

Potrebuješ Flutter 3.50.0 ali združljivo novejšo različico, Android SDK Platform 36 in Platform-Tools ter telefon ali emulator z Androidom 7.0 (API 24) ali novejšim. Za lokalni Firebase namesti Node.js 22 ali novejši, Java 21 ali novejšo in Firebase CLI. Če ukaz `firebase --version` še ne deluje, zaženi `npm install -g firebase-tools`. [Namestitev Flutterja za Android](https://docs.flutter.dev/platform-integration/android/setup) · [Firebase Emulator Suite](https://firebase.google.com/docs/emulator-suite/install_and_configure)

1. V prvem ukaznem oknu v korenu repozitorija zaženi lokalni Firebase. Okno pusti odprto.

   ```powershell
   firebase emulators:start --only auth,firestore --project demo-lokalnivodic --export-on-exit=./demo-data
   ```

2. Zaženi Android Emulator ali priključi telefon. V drugem oknu zaženi `adb devices`. V ukazih zamenjaj `ID_NAPRAVE` z vrednostjo iz prvega stolpca. Posredovanje vrat nastavi za vsako napravo.

   ```powershell
   adb -s ID_NAPRAVE reverse tcp:9099 tcp:9099
   adb -s ID_NAPRAVE reverse tcp:8080 tcp:8080
   flutter pub get
   flutter run -d ID_NAPRAVE --dart-define=FIREBASE_EMULATOR=true --dart-define=FIREBASE_EMULATOR_HOST=127.0.0.1 --dart-define=DEMO_TOOLS=true
   ```

   Če že imaš pripravljeni APK, lahko po posredovanju vrat namesto zadnjih dveh ukazov izvedeš `adb -s ID_NAPRAVE install -r "POT_DO_APK"` in odpreš **LokalniVodič** na napravi. Lokalni APK med uporabo potrebuje delujoča emulatorja Firebase na računalniku.

3. Ko končaš, ustavi Firebase s **Ctrl+C** v prvem oknu, da se podatki izvozijo. Za ponovni zagon z istimi podatki dodaj `--import=./demo-data`, ko mapa že vsebuje izvoz. Med predstavitvijo lahko aplikacijo zapreš in odpreš, medtem ko Firebase ostane odprt.

Za izdelavo demonstracijskega APK-ja zaženi:

```powershell
flutter build apk --debug --dart-define=FIREBASE_EMULATOR=true --dart-define=FIREBASE_EMULATOR_HOST=127.0.0.1 --dart-define=DEMO_TOOLS=true
```

Izpis je v `build/app/outputs/flutter-apk/app-debug.apk`.

## Možnost skupnega Cloud Firebase

Za samostojno uporabo brez računalnika potrebuješ svoj Firebase projekt. V njem registriraj Android aplikacijo `si.uni_lj.fri.lokalni_vodic`, omogoči prijavo **Email/Password** in ustvari privzeto bazo **Cloud Firestore** v produkcijskem načinu. Lokalno shrani Android konfiguracijo `google-services.json` v `android/app/`. Gradle iz nje pripravi nastavitve za obstoječi zagon Firebase v aplikaciji. [Nastavitev Firebase za Flutter](https://firebase.google.com/docs/flutter/setup)

```powershell
firebase login
firebase deploy --only firestore:rules --project ID_TVOJEGA_PROJEKTA
flutter build apk --debug
```

Za ta APK uporabi običajen internetni dostop in ustvari nova računa v aplikaciji. Pred uporabo pri zagovoru preizkusi prijavo in rezervacijo. Priloženi demonstracijski APK je pripravljen za lokalni Firebase.

## Preverjanje in javni repozitorij

```powershell
flutter analyze
flutter test
npm --prefix rules-test ci
firebase emulators:exec --project demo-lokalnivodic --only auth,firestore "npm --prefix rules-test test"
```

Test pravil zaženi v ločeni seji. Na začetku izbriše podatke testnega emulatorja Firestore. Aplikacija je v `lib/`, pravila v `firestore.rules`, testi pa v `test/`, `integration_test/` in `rules-test/`. [Rezultati preverjanja](docs/IMPLEMENTATION.md)

Za GitHub naloži razpakirane datoteke iz arhiva **LokalniVodic-GitHub.zip**. Pred objavo preglej spremembe in v repozitorij ne dodajaj gesel, ključev, lokalne nastavitve Firebase, izvozov podatkov, APK-jev ali predpomnilnikov. [Funkcionalna specifikacija](docs/SPECIFIKACIJA.md)
