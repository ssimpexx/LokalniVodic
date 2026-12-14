# Implementation and verification

## Firestore data

| Collection | Purpose and important fields |
| --- | --- |
| `users` | Profile keyed by the Firebase Auth UID. Role is fixed on creation. |
| `tours` | Guide-owned listing with category, price, duration, and publication state. Also stores the guide's display name and reservation hold data. |
| `tour_slots` | UTC start timestamp, capacity, and seats reserved for a tour. |
| `bookings` | Tourist, guide, tour and slot IDs, status, simulated payment status, participant count, price snapshot, and display snapshots for names and start/end. |
| `reviews` | Immutable review keyed by the booking ID, with stars, optional comment, and ownership references. |

Prices use integer **euro cents** in Firestore. The app displays them in Slovenian. Slot starts and booking starts/ends are stored as timestamps and displayed in **Europe/Ljubljana**, including when the device uses another timezone. A booking's title, price, start, and end snapshots remain stable when the listing is edited.

## Reservation integrity

- A successful checkout creates a pending booking and its simulated payment in the transaction that adds to both the slot counter and the tour's hold counter. The checkout screen reuses its generated booking ID when retrying. A failed commit creates no paid booking.
- Confirmation keeps the existing hold. Cancellation from the tourist and rejection from the guide atomically change the booking to refunded and release its places. These actions use the current status and Firestore server time. Cancellation and guide decisions close when the start time arrives.
- A confirmed booking can be reviewed from its expected end time. Rules pair the immutable review created at the booking ID with setting the booking's reviewed flag.
- Rules use `getAfter()` to require the matching documents and deltas in the same operation. The rules also restrict queries to the relevant owners, enforce quote and capacity values, and keep roles immutable. [Firebase rules and atomic writes documentation](https://firebase.google.com/docs/firestore/manage-data/transactions#security_rules_limits).

## Prototype boundaries

Guide availability changes are deliberately conservative. The app preserves appointments with bookings by preventing booked slots from moving or being removed. It permits capacity changes that retain all held places. For deactivation, the tour stores the total held seats and the latest end time associated with those holds. If the latest booking is cancelled while older holds remain, the tour may stay protected until that original end time. The guide can still edit the listing, and the cancellation releases the slot's seats immediately.

The two roles are self-selected at registration. Signed-in tourists can read the tour catalogue, schedule and review records. Booking and profile records remain private to the parties authorized by the rules. There is no moderation, guide verification, automated abuse prevention, or real payment processing. Catalogue filtering and ratings aggregation load small collections on the client, and bookings for the same tour also update one shared tour document. These choices suit a classroom-sized data set.

The app considers a confirmed booking completed when its recorded end passes. A pending booking that reaches its start remains in its historical state, and review eligibility requires confirmation. The app uses Firestore's Android cache for reads and requires a connection for transactions.

## Repeatable checks

Run from the project root.

```sh
flutter pub get
flutter analyze
flutter test
npm --prefix rules-test ci
firebase emulators:exec --project demo-lokalnivodic --only auth,firestore "npm --prefix rules-test test"
```

The Firebase suite creates real local email/password accounts and exercises role restrictions, availability, concurrent booking, idempotent checkout, confirmation, both refund transitions, reviews, and sign-in from fresh clients. It clears the Firestore emulator for the fixed demo project on each run, so use a separate emulator session from your live demo.

For the Android FlutterFire integration test, start the Auth and Firestore emulators in one terminal. Boot an Android emulator, run `flutter devices`, and run the following in a second terminal with the actual Android device ID.

```sh
flutter test -d ANDROID_DEVICE_ID integration_test/marketplace_test.dart --dart-define=FIREBASE_EMULATOR=true
```

The Android test covers guide and tourist registration, editing the catalogue through the FlutterFire service, discovering and booking the new tour, simulated payment, idempotent retry, capacity protection, guide confirmation, and tourist cancellation. The Flutter unit and widget tests cover Slovenia-local date formatting, price calculations, filters, eligibility, form validation, and checkout screens.

## Initial verification, 19 November 2026

- Flutter analysis, all seven Flutter unit and widget tests, and the seven Firebase emulator tests passed. The Firebase suite verified concurrent contention, both seat-release transitions, authorization, and review rules.
- The Android debug build passed. The Google Services Gradle task also passed with a temporary project configuration fixture.
- On an API 36 Android emulator, the app signed in as a guide, seeded the catalogue, and restored the guide session and tours after a process restart. A standalone Android smoke build using the same FlutterFire service passed registration for both roles, tour and slot creation, filter and booking checks, capacity protection, simulated payment and refund, and one review after a confirmed tour ended.
- The standard Flutter integration-test runner encountered a debugger connection failure on this host. The standalone Android smoke run supplied the device verification. A live Cloud Firebase project and physical Android hardware were outside this verification environment.

## Seminar verification, 14 December 2026

- Flutter analysis and all seven local Firebase tests passed. The permission denials in the rules test output are expected for the negative test cases.
- A separate Android smoke build used the same FlutterFire service to register both roles, create a 10-seat slot, book two seats with simulated payment, and confirm the booking as the guide. It also checked that retrying checkout did not create an extra booking.
- After a force-stop and relaunch, the smoke build restored the tourist session and read the confirmed reservation and 8 available places directly from Firestore. This verified the local emulator mode.
- The Windows seminar launcher installed and opened the delivered signed APK on the Android emulator. A guide signed in and opened the retained review screen via **Profil → Ocene**.
- Windows Application Control blocked `flutter_tester.exe`, and the Chrome fallback stalled during browser test startup. The Flutter unit and widget tests remain in the repository. No Cloud Firebase project or physical phone was used for this seminar verification.
