import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lokalni_vodic/models/domain.dart';
import 'package:lokalni_vodic/services/failures.dart';
import 'package:lokalni_vodic/services/firebase_connection.dart';
import 'package:timezone/data/latest_all.dart' as tz;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Android FlutterFire guide and tourist booking lifecycle', (
    tester,
  ) async {
    if (!useLocalFirebase) {
      fail(
        'Start the Firebase Emulator Suite and pass --dart-define=FIREBASE_EMULATOR=true.',
      );
    }
    tz.initializeTimeZones();
    final service = await openMarketplace();
    await service.signOut();
    addTearDown(service.signOut);

    final stamp = DateTime.now().microsecondsSinceEpoch;
    final guideEmail = 'vodnik-$stamp@example.test';
    final touristEmail = 'turist-$stamp@example.test';
    final password = 'Local-test-$stamp';
    await service.register('Miha Novak', guideEmail, password, Role.guide);
    final guideUser = await service.authChanges.firstWhere(
      (user) => user != null,
    );
    final guide = (await service
        .profile(guideUser!.uid)
        .firstWhere((user) => user != null))!;
    expect(guide.role, Role.guide);

    final tourId = await service.saveTour(
      guide,
      const TourDraft(
        title: 'Ogled stare Ljubljane',
        description: 'Voden ogled starega mestnega jedra.',
        city: 'Ljubljana',
        category: TourCategory.history,
        price: 1800,
        minutes: 90,
      ),
    );
    final start = DateTime.now().toUtc().add(const Duration(days: 1));
    const capacity = 20;
    await service.saveSlot(tourId, start, capacity);
    final slot =
        (await service
                .slots(tourId: tourId)
                .firstWhere((slots) => slots.isNotEmpty))
            .single;
    expect(slot.remaining, capacity);

    await service.signOut();
    await service.register('Maja Zupan', touristEmail, password, Role.tourist);
    final tourist = (await service
        .profile(service.auth.currentUser!.uid)
        .firstWhere((user) => user != null))!;
    expect(tourist.role, Role.tourist);
    final listings = await service
        .tours(tourist)
        .firstWhere((tours) => tours.any((tour) => tour.id == tourId));
    final filtered = TourFilters(
      city: 'Ljubljana',
      maxPrice: 1800,
      date: inLjubljana(start),
    ).apply(listings, [slot], 'stare Ljubljane', DateTime.now());
    final tour = filtered.singleWhere((tour) => tour.id == tourId);
    final bookingId = service.newBookingId();
    await expectLater(
      service.book(tourist, tour, slot, capacity + 1, service.newBookingId()),
      throwsA(isA<AppFailure>()),
    );
    await service.book(tourist, tour, slot, capacity, bookingId);
    await service.book(tourist, tour, slot, capacity, bookingId);
    await expectLater(
      service.book(tourist, tour, slot, 1, service.newBookingId()),
      throwsA(isA<AppFailure>()),
    );
    final paid =
        (await service
                .bookings(tourist)
                .firstWhere(
                  (bookings) =>
                      bookings.any((booking) => booking.id == bookingId),
                ))
            .single;
    expect(paid.people, capacity);
    expect(paid.total, 1800 * capacity);
    expect(paid.payment, PaymentStatus.paid);
    expect(paid.status, BookingStatus.pending);

    await service.signOut();
    await service.signIn(guideEmail, password);
    final incoming =
        (await service
                .bookings(guide)
                .firstWhere((bookings) => bookings.isNotEmpty))
            .single;
    expect(incoming.id, bookingId);
    final full = await service
        .slots(tourId: tourId)
        .firstWhere((slots) => slots.singleOrNull?.remaining == 0);
    expect(full.single.reserved, capacity);
    await service.changeBooking(guide, bookingId, BookingStatus.confirmed);

    await service.signOut();
    await service.signIn(touristEmail, password);
    final confirmed =
        (await service
                .bookings(tourist)
                .firstWhere(
                  (bookings) =>
                      bookings.singleOrNull?.status == BookingStatus.confirmed,
                ))
            .single;
    expect(confirmed.canReviewAt(DateTime.now()), isFalse);
    await expectLater(
      service.addReview(tourist, bookingId, 5, ''),
      throwsA(isA<AppFailure>()),
    );
    await service.changeBooking(tourist, bookingId, BookingStatus.cancelled);
    await expectLater(
      service.changeBooking(tourist, bookingId, BookingStatus.cancelled),
      throwsA(isA<AppFailure>()),
    );
    final restored = await service
        .slots(tourId: tourId)
        .firstWhere((slots) => slots.singleOrNull?.remaining == capacity);
    expect(restored.single.reserved, 0);
    final cancelled =
        (await service
                .bookings(tourist)
                .firstWhere(
                  (bookings) =>
                      bookings.singleOrNull?.status == BookingStatus.cancelled,
                ))
            .single;
    expect(cancelled.payment, PaymentStatus.refunded);
  }, timeout: const Timeout(Duration(minutes: 3)));
}
