import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lokalni_vodic/models/domain.dart';
import 'package:timezone/data/latest_all.dart' as tz;

void main() {
  setUpAll(() async {
    tz.initializeTimeZones();
    await initializeDateFormatting('sl');
  });

  test('currency is stored in cents and displayed in Slovenian', () {
    expect(parsePrice('25,05'), 2505);
    expect(parsePrice(' 25.1 '), 2510);
    expect(parsePrice('18'), 1800);
    expect(parsePrice('10000,00'), 1000000);
    for (final invalid in [
      '',
      'NaN',
      '0',
      '1e3',
      '-20',
      '25,001',
      '10000,01',
    ]) {
      expect(parsePrice(invalid), isNull);
    }
    expect(money(5000), matches(RegExp(r'^50,00\s*€$')));
  });

  test('Ljubljana date handling respects daylight saving and midnight', () {
    final winter = slotTime(DateTime.utc(2026, 12, 12), 14, 0);
    final summer = slotTime(DateTime.utc(2026, 7, 12), 14, 0);
    expect(winter, DateTime.utc(2026, 12, 12, 13));
    expect(summer, DateTime.utc(2026, 7, 12, 12));
    expect(dateAndTime(winter!), '12. 12. 2026 ob 14:00');
    expect(slotTime(DateTime.utc(2026, 3, 29), 2, 30), isNull);
    expect(dateKey(inLjubljana(DateTime.utc(2026, 7, 12, 22))), '2026-7-13');
  });

  test(
    'title, city, category, maximum price and available local date compose',
    () {
      final now = DateTime.utc(2026, 7, 12, 21, 50);
      final midnight = DateTime.utc(2026, 7, 12, 22);
      final tours = [
        sampleTour(
          'food',
          'Kulinarični sprehod',
          'Ljubljana',
          TourCategory.food,
          2500,
        ),
        sampleTour(
          'history',
          'Skrivnosti stare Ljubljane',
          'Ljubljana',
          TourCategory.history,
          1800,
        ),
        sampleTour(
          'culture',
          'Obalni sprehod',
          'Piran',
          TourCategory.culture,
          2100,
        ),
        sampleTour(
          'nature',
          'Naravne znamenitosti',
          'Bled',
          TourCategory.nature,
          2300,
          active: false,
        ),
      ];
      final slots = [
        sampleSlot('food', midnight, reserved: 4),
        sampleSlot('history', midnight),
        sampleSlot('culture', now.subtract(const Duration(minutes: 1))),
      ];
      final filters = TourFilters(
        city: 'ljubljana',
        category: TourCategory.history,
        maxPrice: 1800,
        date: DateTime(2026, 7, 13),
      );
      expect(
        filters.apply(tours, slots, 'SKRIVNOSTI', now).map((tour) => tour.id),
        ['history'],
      );
      final date = TourFilters(date: DateTime(2026, 7, 13));
      expect(date.apply(tours, slots, '', now).map((tour) => tour.id), [
        'history',
      ]);
      expect(
        const TourFilters().apply(tours, slots, 'kulinarični', now).single.id,
        'food',
      );
      expect(
        const TourFilters().apply(tours, slots, 'kulinaricni', now).single.id,
        'food',
      );
      expect(
        const TourFilters().apply(tours, slots, 'piran', now).single.id,
        'culture',
      );
    },
  );

  test('timing and status determine confirmation, cancellation, and review eligibility', () {
    final start = DateTime.utc(2026, 12, 12, 13);
    final end = start.add(const Duration(minutes: 90));
    final before = start.subtract(const Duration(seconds: 1));
    final pending = sampleBooking(BookingStatus.pending, start, end);
    final confirmed = sampleBooking(BookingStatus.confirmed, start, end);
    final cancelled = sampleBooking(BookingStatus.cancelled, start, end);
    final reviewed = sampleBooking(
      BookingStatus.confirmed,
      start,
      end,
      reviewed: true,
    );
    expect(pending.canDecideAt(before), isTrue);
    expect(pending.canDecideAt(start), isFalse);
    expect(pending.canReviewAt(end), isFalse);
    expect(confirmed.canCancelAt(before), isTrue);
    expect(confirmed.canCancelAt(start), isFalse);
    expect(confirmed.canReviewAt(start), isFalse);
    expect(confirmed.canReviewAt(end), isTrue);
    expect(cancelled.canCancelAt(before), isFalse);
    expect(cancelled.canReviewAt(end), isFalse);
    expect(reviewed.canReviewAt(end), isFalse);
  });

  test('ratings accumulate per tour', () {
    final grouped = Ratings.byTour([
      sampleReview('first', 3),
      sampleReview('first', 5),
      sampleReview('second', 2),
    ]);
    expect(grouped['first']!.count, 2);
    expect(grouped['first']!.average, 4);
    expect(grouped['second']!.average, 2);
  });
}

Tour sampleTour(
  String id,
  String title,
  String city,
  TourCategory category,
  int price, {
  bool active = true,
}) => Tour.fromData({
  'id': id,
  'guideId': 'guide',
  'guideName': 'Miha Novak',
  'title': title,
  'city': city,
  'description': 'Opis testne ture.',
  'category': category.name,
  'pricePerPerson': price,
  'durationMinutes': 90,
  'isActive': active,
  'heldSeats': 0,
  'holdUntil': Timestamp(0, 0),
});

TourSlot sampleSlot(
  String tour,
  DateTime start, {
  int capacity = 4,
  int reserved = 0,
}) => TourSlot.fromData({
  'id': 'slot',
  'tourId': tour,
  'startDateTime': Timestamp.fromDate(start),
  'capacity': capacity,
  'reservedSeats': reserved,
});

Booking sampleBooking(
  BookingStatus status,
  DateTime start,
  DateTime end, {
  bool reviewed = false,
}) => Booking.fromData({
  'id': 'booking',
  'guideId': 'guide',
  'touristId': 'tourist',
  'touristName': 'Maja Zupan',
  'tourId': 'history',
  'tourTitle': 'Skrivnosti stare Ljubljane',
  'slotId': 'slot',
  'status': status.name,
  'numberOfPeople': 2,
  'pricePerPerson': 1800,
  'totalPrice': 3600,
  'paymentStatus': 'paid',
  'startDateTime': Timestamp.fromDate(start),
  'endDateTime': Timestamp.fromDate(end),
  'reviewed': reviewed,
});

Review sampleReview(String tour, int rating) => Review.fromData({
  'tourId': tour,
  'tourTitle': 'Testna tura',
  'rating': rating,
  'comment': '',
});
