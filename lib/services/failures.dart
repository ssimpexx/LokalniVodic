import 'package:firebase_core/firebase_core.dart';

class AppFailure implements Exception {
  const AppFailure(this.message);
  final String message;
}

String errorMessage(Object error) {
  if (error is AppFailure) return error.message;
  if (error is FirebaseException) {
    return switch (error.code) {
      'invalid-email' => 'Vnesite veljaven e-poštni naslov.',
      'weak-password' => 'Geslo mora imeti najmanj 6 znakov.',
      'email-already-in-use' => 'Račun s tem e-poštnim naslovom že obstaja.',
      'wrong-password' ||
      'invalid-credential' ||
      'user-not-found' => 'E-poštni naslov ali geslo ni pravilno.',
      'user-disabled' => 'Ta račun je onemogočen.',
      'too-many-requests' => 'Preveč poskusov. Poskusite znova pozneje.',
      'network-request-failed' || 'unavailable' || 'deadline-exceeded' =>
        'Povezava ni na voljo. Preverite internet in poskusite znova.',
      'aborted' => 'Podatki so se pravkar spremenili. Poskusite znova.',
      'permission-denied' =>
        'Dejanje ni dovoljeno ali pa podatki niso več aktualni.',
      'operation-not-allowed' => 'Prijava z e-pošto trenutno ni omogočena.',
      _ => 'Prišlo je do napake. Poskusite znova.',
    };
  }
  return 'Prišlo je do napake. Poskusite znova.';
}
