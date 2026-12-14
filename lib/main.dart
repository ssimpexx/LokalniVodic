import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:timezone/data/latest_all.dart' as tz;

import 'models/domain.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'services/firebase_connection.dart';
import 'services/marketplace.dart';
import 'widgets/common.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();
  await initializeDateFormatting('sl');
  runApp(const LokalniVodic());
}

class LokalniVodic extends StatefulWidget {
  const LokalniVodic({super.key});

  @override
  State<LokalniVodic> createState() => _LokalniVodicState();
}

class _LokalniVodicState extends State<LokalniVodic> {
  late Future<Marketplace> _service = openMarketplace();

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'LokalniVodič',
    debugShowCheckedModeBanner: false,
    theme: guideTheme(),
    locale: const Locale('sl'),
    supportedLocales: const [Locale('sl')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
      child: child!,
    ),
    home: FutureBuilder<Marketplace>(
      future: _service,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Brand()),
            body: PageBody(
              children: [
                EmptyState(
                  Icons.cloud_off_outlined,
                  'Povezave s storitvijo Firebase ni bilo mogoče vzpostaviti. Preverite nastavitve aplikacije.',
                  action: OutlinedButton(
                    onPressed: () =>
                        setState(() => _service = openMarketplace()),
                    child: const Text('Poskusi znova'),
                  ),
                ),
              ],
            ),
          );
        }
        final service = snapshot.data;
        if (service == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return Live<User?>(
          watch: () => service.authChanges,
          builder: (user) {
            if (user == null) return AuthScreen(service: service);
            return Live<Profile?>(
              key: ValueKey(user.uid),
              watch: () => service.profile(user.uid),
              builder: (profile) => profile == null
                  ? AuthScreen(service: service, incomplete: user)
                  : HomeScreen(service, profile, key: ValueKey(profile.id)),
            );
          },
        );
      },
    ),
  );
}
