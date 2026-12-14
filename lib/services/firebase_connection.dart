import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'marketplace.dart';

const useLocalFirebase =
    kDebugMode && bool.fromEnvironment('FIREBASE_EMULATOR');
const _emulatorName = 'LokalniVodicEmulator';
const _emulatorOptions = FirebaseOptions(
  apiKey: 'demo-local-api-key',
  appId: '1:1234567890:android:0123456789abcdef',
  messagingSenderId: '1234567890',
  projectId: 'demo-lokalnivodic',
);

Future<Marketplace> openMarketplace() async {
  final app = useLocalFirebase
      ? await _openEmulatorApp()
      : await Firebase.initializeApp();

  final auth = FirebaseAuth.instanceFor(app: app);
  final database = FirebaseFirestore.instanceFor(app: app);
  if (useLocalFirebase) {
    const host = String.fromEnvironment(
      'FIREBASE_EMULATOR_HOST',
      defaultValue: '10.0.2.2',
    );
    await auth.useAuthEmulator(host, 9099, automaticHostMapping: false);
    database.useFirestoreEmulator(host, 8080, automaticHostMapping: false);
  }
  return Marketplace(auth, database);
}

Future<FirebaseApp> _openEmulatorApp() async {
  try {
    return await Firebase.initializeApp(options: _emulatorOptions);
  } on FirebaseException catch (error) {
    if (error.code != 'duplicate-app') rethrow;
    // The native Firestore plugin expects a default app. When native cloud
    // options supplied one, direct emulator traffic to a separate app.
    return Firebase.apps
            .where((app) => app.name == _emulatorName)
            .firstOrNull ??
        await Firebase.initializeApp(
          name: _emulatorName,
          options: _emulatorOptions,
        );
  }
}
