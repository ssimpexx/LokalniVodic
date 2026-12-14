import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:timezone/timezone.dart' as tz;

typedef Data = Map<String, dynamic>;

enum Role {
  tourist('Turist'),
  guide('Vodnik');

  const Role(this.label);
  final String label;
}

enum TourCategory {
  food('Kulinarika'),
  history('Zgodovina'),
  culture('Kultura'),
  nature('Narava'),
  other('Drugo');

  const TourCategory(this.label);
  final String label;
}

enum BookingStatus {
  pending('Čaka na potrditev'),
  confirmed('Potrjeno'),
  cancelled('Preklicano'),
  rejected('Zavrnjeno');

  const BookingStatus(this.label);
  final String label;
}

enum PaymentStatus {
  paid('Simulirano plačilo'),
  refunded('Simulirano vračilo');

  const PaymentStatus(this.label);
  final String label;
}

DateTime readTime(Data data, String key) =>
    (data[key] as Timestamp).toDate().toUtc();

class Profile {
  Profile.fromData(Data data)
    : id = data['uid'] as String,
      name = data['fullName'] as String,
      email = data['email'] as String,
      role = Role.values.byName(data['role'] as String);

  final String id, name, email;
  final Role role;
}

class TourDraft {
  const TourDraft({
    required this.title,
    required this.description,
    required this.city,
    required this.category,
    required this.price,
    required this.minutes,
  });

  final String title, description, city;
  final TourCategory category;
  final int price, minutes;

  Data toData() => {
    'title': title,
    'description': description,
    'city': city,
    'category': category.name,
    'pricePerPerson': price,
    'durationMinutes': minutes,
  };
}

class Tour {
  Tour.fromData(Data data)
    : id = data['id'] as String,
      guideId = data['guideId'] as String,
      guideName = data['guideName'] as String,
      active = data['isActive'] as bool,
      heldSeats = data['heldSeats'] as int,
      holdUntil = readTime(data, 'holdUntil'),
      details = TourDraft(
        title: data['title'] as String,
        description: data['description'] as String,
        city: data['city'] as String,
        category: TourCategory.values.byName(data['category'] as String),
        price: data['pricePerPerson'] as int,
        minutes: data['durationMinutes'] as int,
      );

  final String id, guideId, guideName;
  final bool active;
  final int heldSeats;
  final DateTime holdUntil;
  final TourDraft details;

  bool canDeactivateAt(DateTime now) =>
      heldSeats == 0 || !holdUntil.isAfter(now);
}

class TourSlot {
  TourSlot.fromData(Data data)
    : id = data['id'] as String,
      tourId = data['tourId'] as String,
      start = readTime(data, 'startDateTime'),
      capacity = data['capacity'] as int,
      reserved = data['reservedSeats'] as int;

  final String id, tourId;
  final DateTime start;
  final int capacity, reserved;

  int get remaining => capacity - reserved;
  bool bookableAt(DateTime now) => start.isAfter(now) && remaining > 0;
}

class Booking {
  Booking.fromData(Data data)
    : id = data['id'] as String,
      touristId = data['touristId'] as String,
      guideId = data['guideId'] as String,
      tourId = data['tourId'] as String,
      slotId = data['slotId'] as String,
      touristName = data['touristName'] as String,
      title = data['tourTitle'] as String,
      people = data['numberOfPeople'] as int,
      price = data['pricePerPerson'] as int,
      total = data['totalPrice'] as int,
      status = BookingStatus.values.byName(data['status'] as String),
      payment = PaymentStatus.values.byName(data['paymentStatus'] as String),
      start = readTime(data, 'startDateTime'),
      end = readTime(data, 'endDateTime'),
      reviewed = data['reviewed'] as bool;

  final String id, touristId, guideId, tourId, slotId, touristName, title;
  final int people, price, total;
  final BookingStatus status;
  final PaymentStatus payment;
  final DateTime start, end;
  final bool reviewed;

  bool canCancelAt(DateTime now) =>
      start.isAfter(now) &&
      (status == BookingStatus.pending || status == BookingStatus.confirmed);

  bool canDecideAt(DateTime now) =>
      start.isAfter(now) && status == BookingStatus.pending;

  bool canReviewAt(DateTime now) =>
      status == BookingStatus.confirmed && !reviewed && !end.isAfter(now);
}

class Review {
  Review.fromData(Data data)
    : tourId = data['tourId'] as String,
      title = data['tourTitle'] as String,
      rating = data['rating'] as int,
      comment = data['comment'] as String,
      createdAt = data['createdAt'] is Timestamp
          ? readTime(data, 'createdAt')
          : null;

  final String tourId, title, comment;
  final int rating;
  final DateTime? createdAt;
}

class Ratings {
  const Ratings(this.count, this.total);
  const Ratings.empty() : this(0, 0);

  final int count, total;
  double get average => count == 0 ? 0 : total / count;

  Ratings add(int rating) => Ratings(count + 1, total + rating);

  static Map<String, Ratings> byTour(Iterable<Review> reviews) {
    final result = <String, Ratings>{};
    for (final review in reviews) {
      final previous = result[review.tourId] ?? const Ratings.empty();
      result[review.tourId] = previous.add(review.rating);
    }
    return result;
  }
}

tz.Location get ljubljana => tz.getLocation('Europe/Ljubljana');
tz.TZDateTime inLjubljana(DateTime time) => tz.TZDateTime.from(time, ljubljana);

DateTime? slotTime(DateTime date, int hour, int minute) {
  final local = tz.TZDateTime(
    ljubljana,
    date.year,
    date.month,
    date.day,
    hour,
    minute,
  );
  // A clock change can skip a local time entirely.
  if (local.hour != hour || local.minute != minute) return null;
  return local.toUtc();
}

String money(int cents) =>
    NumberFormat.currency(locale: 'sl', symbol: '€').format(cents / 100);
String shortDate(DateTime time) => DateFormat('d. M. yyyy', 'sl').format(time);
String dateAndTime(DateTime time) =>
    DateFormat("d. M. yyyy 'ob' HH:mm", 'sl').format(inLjubljana(time));
String ratingText(double rating) => NumberFormat('0.0', 'sl').format(rating);

String dateKey(DateTime date) => '${date.year}-${date.month}-${date.day}';

int? parsePrice(String value) {
  final normalized = value.trim().replaceAll(',', '.');
  final match = RegExp(r'^(\d{1,5})(?:\.(\d{1,2}))?$').firstMatch(normalized);
  if (match == null) return null;
  final euros = int.parse(match[1]!);
  final cents = int.parse((match[2] ?? '').padRight(2, '0'));
  final price = euros * 100 + cents;
  return price > 0 && price <= 1000000 ? price : null;
}

String searchable(String text) => text
    .trim()
    .toLowerCase()
    .replaceAll('č', 'c')
    .replaceAll('š', 's')
    .replaceAll('ž', 'z');

class TourFilters {
  const TourFilters({this.city, this.category, this.maxPrice, this.date});
  final String? city;
  final TourCategory? category;
  final int? maxPrice;
  final DateTime? date;

  int get count => [city, category, maxPrice, date].whereType<Object>().length;

  List<Tour> apply(
    List<Tour> tours,
    List<TourSlot> slots,
    String query,
    DateTime now,
  ) {
    final lookup = searchable(query);
    final selectedDate = date;
    final available = selectedDate == null
        ? <String>{}
        : {
            for (final slot in slots)
              if (slot.bookableAt(now) &&
                  dateKey(inLjubljana(slot.start)) == dateKey(selectedDate))
                slot.tourId,
          };

    return tours.where((tour) {
      final details = tour.details;
      return tour.active &&
          (searchable(details.title).contains(lookup) ||
              searchable(details.city).contains(lookup)) &&
          (city == null || searchable(details.city) == searchable(city!)) &&
          (category == null || details.category == category) &&
          (maxPrice == null || details.price <= maxPrice!) &&
          (selectedDate == null || available.contains(tour.id));
    }).toList();
  }
}
