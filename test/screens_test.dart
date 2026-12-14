import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lokalni_vodic/models/domain.dart';
import 'package:lokalni_vodic/screens/auth_screen.dart';
import 'package:lokalni_vodic/screens/explore_screen.dart';
import 'package:lokalni_vodic/services/marketplace.dart';
import 'package:lokalni_vodic/widgets/common.dart';
import 'package:timezone/data/latest_all.dart' as tz;

import 'domain_test.dart' show sampleSlot, sampleTour;

class TestMarketplace implements Marketplace {
  TestMarketplace({this.listings = const [], this.schedule = const []});
  final List<Tour> listings;
  final List<TourSlot> schedule;

  @override
  Stream<List<Tour>> tours(Profile profile) => Stream.value(listings);

  @override
  Stream<Tour?> tour(String id) =>
      Stream.value(listings.firstWhere((tour) => tour.id == id));

  @override
  Stream<List<TourSlot>> slots({String? tourId}) => Stream.value(
    schedule.where((slot) => tourId == null || slot.tourId == tourId).toList(),
  );

  @override
  Stream<List<Review>> reviews({String? tourId, String? guideId}) =>
      Stream.value([]);

  @override
  String newBookingId() => 'checkout';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget screen(Widget child) => MaterialApp(
  locale: const Locale('sl'),
  supportedLocales: const [Locale('sl')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  theme: guideTheme(),
  home: child,
);

void main() {
  setUpAll(() async {
    tz.initializeTimeZones();
    await initializeDateFormatting('sl');
  });

  testWidgets('login validates empty inputs with Slovenian messages', (
    tester,
  ) async {
    await tester.pumpWidget(screen(AuthScreen(service: TestMarketplace())));
    await tester.pumpAndSettle();
    final submit = find.widgetWithText(FilledButton, 'Prijava');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Vnesite veljaven e-poštni naslov.'), findsOneWidget);
    expect(find.text('Geslo mora imeti najmanj 6 znakov.'), findsOneWidget);
  });

  testWidgets(
    'tourist searches and opens a tour, selects seats and sees simulated payment',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final now = DateTime.now().toUtc();
      final tourist = Profile.fromData({
        'uid': 'tourist',
        'fullName': 'Maja Zupan',
        'email': 'demo@example.test',
        'role': 'tourist',
      });
      final service = TestMarketplace(
        listings: [
          sampleTour(
            'a',
            'Skrivnosti stare Ljubljane',
            'Ljubljana',
            TourCategory.history,
            1800,
          ),
          sampleTour(
            'b',
            'Obalni sprehod',
            'Piran',
            TourCategory.culture,
            2100,
          ),
        ],
        schedule: [
          sampleSlot('a', now.add(const Duration(days: 1)), reserved: 2),
        ],
      );
      await tester.pumpWidget(
        screen(Scaffold(body: ExploreScreen(service, tourist, now: now))),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'ljubljana');
      await tester.pumpAndSettle();
      expect(find.text('Skrivnosti stare Ljubljane'), findsOneWidget);
      expect(find.text('Obalni sprehod'), findsNothing);
      final details = find.text('Podrobnosti');
      await tester.ensureVisible(details);
      await tester.tap(details);
      await tester.pumpAndSettle();

      final reserve = find.text('Rezerviraj');
      await tester.ensureVisible(reserve);
      expect(find.text('Prosta mesta: 2 / 4'), findsOneWidget);
      await tester.tap(reserve);
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DropdownButtonFormField<int>));
      await tester.pumpAndSettle();
      expect(find.text('3'), findsNothing);
      await tester.tap(find.text('2').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('36,00'), findsOneWidget);
      await tester.tap(find.text('Nadaljuj na plačilo'));
      await tester.pumpAndSettle();
      expect(find.text('Simulirano plačilo'), findsOneWidget);
      expect(find.text('Simuliraj plačilo'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
