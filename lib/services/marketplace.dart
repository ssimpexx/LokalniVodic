import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/domain.dart';
import 'failures.dart';

class Marketplace {
  Marketplace(this.auth, this.db);

  final FirebaseAuth auth;
  final FirebaseFirestore db;
  Completer<void>? _registration;

  CollectionReference<Data> get _users => db.collection('users');
  CollectionReference<Data> get _tours => db.collection('tours');
  CollectionReference<Data> get _slots => db.collection('tour_slots');
  CollectionReference<Data> get _bookings => db.collection('bookings');
  CollectionReference<Data> get _reviews => db.collection('reviews');

  Stream<User?> get authChanges =>
      auth.authStateChanges().asyncMap((user) async {
        if (user != null) await _registration?.future;
        return user;
      });

  Stream<Profile?> profile(String uid) => _users
      .doc(uid)
      .snapshots(includeMetadataChanges: true)
      .where((snapshot) => snapshot.exists || !snapshot.metadata.isFromCache)
      .map((snapshot) {
        final data = snapshot.data();
        return data == null ? null : Profile.fromData(data);
      });

  Future<void> signIn(String email, String password) async {
    await auth.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<void> signOut() => auth.signOut();

  Future<void> register(
    String name,
    String email,
    String password,
    Role role,
  ) async {
    final registration = Completer<void>();
    _registration = registration;
    try {
      final credential = await auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await finishProfile(credential.user!, name, role);
    } finally {
      _registration = null;
      registration.complete();
    }
  }

  Future<void> finishProfile(User user, String name, Role role) async {
    final ref = _users.doc(user.uid);
    await db.runTransaction((transaction) async {
      if ((await transaction.get(ref)).exists) return;
      transaction.set(ref, {
        'uid': user.uid,
        'fullName': name,
        'email': user.email!,
        'role': role.name,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Stream<List<Tour>> tours(Profile profile) {
    final query = profile.role == Role.guide
        ? _tours.where('guideId', isEqualTo: profile.id)
        : _tours.where('isActive', isEqualTo: true);
    return query.snapshots().map((snapshot) {
      final tours = snapshot.docs
          .map((doc) => Tour.fromData(doc.data()))
          .toList();
      return tours..sort(
        (a, b) => a.details.title.toLowerCase().compareTo(
          b.details.title.toLowerCase(),
        ),
      );
    });
  }

  Stream<Tour?> tour(String id) => _tours
      .doc(id)
      .snapshots()
      .map(
        (snapshot) => snapshot.exists ? Tour.fromData(snapshot.data()!) : null,
      );

  Stream<List<TourSlot>> slots({String? tourId}) {
    final query = tourId == null
        ? _slots
        : _slots.where('tourId', isEqualTo: tourId);
    return query.snapshots().map((snapshot) {
      final slots = snapshot.docs
          .map((doc) => TourSlot.fromData(doc.data()))
          .toList();
      return slots..sort((a, b) => a.start.compareTo(b.start));
    });
  }

  Stream<List<Booking>> bookings(Profile profile) {
    final field = profile.role == Role.guide ? 'guideId' : 'touristId';
    return _bookings.where(field, isEqualTo: profile.id).snapshots().map((
      snapshot,
    ) {
      final bookings = snapshot.docs
          .map((doc) => Booking.fromData(doc.data()))
          .toList();
      return bookings..sort((a, b) => b.start.compareTo(a.start));
    });
  }

  Stream<List<Review>> reviews({String? tourId, String? guideId}) {
    Query<Data> query = _reviews;
    if (tourId != null) query = query.where('tourId', isEqualTo: tourId);
    if (guideId != null) query = query.where('guideId', isEqualTo: guideId);
    return query.snapshots().map((snapshot) {
      final reviews = snapshot.docs
          .map((doc) => Review.fromData(doc.data()))
          .toList();
      final epoch = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
      return reviews..sort(
        (a, b) => (b.createdAt ?? epoch).compareTo(a.createdAt ?? epoch),
      );
    });
  }

  Data _newTour(Profile guide, String id, TourDraft draft) => {
    ...draft.toData(),
    'id': id,
    'guideId': guide.id,
    'guideName': guide.name,
    'isActive': true,
    'heldSeats': 0,
    'holdUntil': Timestamp(0, 0),
    'lastBookingId': '',
    'createdAt': FieldValue.serverTimestamp(),
  };

  Future<String> saveTour(Profile guide, TourDraft draft, {String? id}) async {
    final ref = _tours.doc(id);
    await db.runTransaction((transaction) async {
      if (id == null) {
        transaction.set(ref, _newTour(guide, ref.id, draft));
      } else {
        final current = await transaction.get(ref);
        if (current.data()?['guideId'] != guide.id) {
          throw const AppFailure('Ture ni več mogoče urediti.');
        }
        transaction.update(ref, draft.toData());
      }
    });
    return ref.id;
  }

  Future<void> setTourActive(String id, bool active) =>
      db.runTransaction((transaction) async {
        final ref = _tours.doc(id);
        final data = (await transaction.get(ref)).data();
        if (data == null) throw const AppFailure('Tura ni več na voljo.');
        if (!active && !Tour.fromData(data).canDeactivateAt(DateTime.now())) {
          throw const AppFailure('Tura ima še zasedene termine.');
        }
        transaction.update(ref, {'isActive': active});
      });

  Data _newSlot(String id, String tourId, DateTime start, int capacity) => {
    'id': id,
    'tourId': tourId,
    'startDateTime': Timestamp.fromDate(start),
    'capacity': capacity,
    'reservedSeats': 0,
    'lastBookingId': '',
  };

  Future<void> saveSlot(
    String tourId,
    DateTime start,
    int capacity, {
    String? id,
  }) => db.runTransaction((transaction) async {
    if (!start.isAfter(DateTime.now())) {
      throw const AppFailure('Termin mora biti v prihodnosti.');
    }
    final ref = _slots.doc(id);
    if (id == null) {
      transaction.set(ref, _newSlot(ref.id, tourId, start, capacity));
      return;
    }
    final data = (await transaction.get(ref)).data();
    if (data == null) throw const AppFailure('Termin ni več na voljo.');
    final slot = TourSlot.fromData(data);
    if (slot.reserved > capacity ||
        (slot.reserved > 0 && slot.start != start)) {
      throw const AppFailure('Sprememba bi vplivala na obstoječe rezervacije.');
    }
    transaction.update(ref, {
      'startDateTime': Timestamp.fromDate(start),
      'capacity': capacity,
    });
  });

  Future<void> removeSlot(String id) => db.runTransaction((transaction) async {
    final ref = _slots.doc(id);
    final data = (await transaction.get(ref)).data();
    if (data == null) return;
    if (data['reservedSeats'] != 0) {
      throw const AppFailure('Zasedenega termina ni mogoče odstraniti.');
    }
    transaction.delete(ref);
  });

  String newBookingId() => _bookings.doc().id;

  Future<void> book(
    Profile tourist,
    Tour quote,
    TourSlot selectedSlot,
    int people,
    String bookingId,
  ) => db.runTransaction((transaction) async {
    final bookingRef = _bookings.doc(bookingId);
    final slotRef = _slots.doc(selectedSlot.id);
    final tourRef = _tours.doc(quote.id);
    // The same checkout ID is reused on retries, including a lost response.
    if ((await transaction.get(bookingRef)).exists) return;
    final slotData = (await transaction.get(slotRef)).data();
    final tourData = (await transaction.get(tourRef)).data();
    if (slotData == null || tourData == null) {
      throw const AppFailure('Izbrani termin ni več na voljo.');
    }
    final slot = TourSlot.fromData(slotData);
    final tour = Tour.fromData(tourData);
    if (!tour.active ||
        slot.tourId != tour.id ||
        !slot.start.isAfter(DateTime.now()) ||
        slot.start != selectedSlot.start) {
      throw const AppFailure('Izbrani termin ni več na voljo.');
    }
    if (people < 1 || people > 6 || people > slot.remaining) {
      throw const AppFailure('Za toliko oseb ni več prostih mest.');
    }
    if (tour.details.price != quote.details.price ||
        tour.details.minutes != quote.details.minutes ||
        tour.details.title != quote.details.title) {
      throw const AppFailure(
        'Podrobnosti ture so se spremenile. Odprite turo znova.',
      );
    }
    final end = slot.start.add(Duration(minutes: tour.details.minutes));
    final holdUntil = end.isAfter(tour.holdUntil) ? end : tour.holdUntil;

    // Booking, simulated payment and both seat counters commit together.
    transaction.set(bookingRef, {
      'id': bookingId,
      'touristId': tourist.id,
      'touristName': tourist.name,
      'guideId': tour.guideId,
      'tourId': tour.id,
      'tourTitle': tour.details.title,
      'slotId': slot.id,
      'startDateTime': Timestamp.fromDate(slot.start),
      'endDateTime': Timestamp.fromDate(end),
      'numberOfPeople': people,
      'pricePerPerson': tour.details.price,
      'totalPrice': tour.details.price * people,
      'status': BookingStatus.pending.name,
      'paymentStatus': PaymentStatus.paid.name,
      'reviewed': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
    transaction.update(slotRef, {
      'reservedSeats': slot.reserved + people,
      'lastBookingId': bookingId,
    });
    transaction.update(tourRef, {
      'heldSeats': tour.heldSeats + people,
      'holdUntil': Timestamp.fromDate(holdUntil),
      'lastBookingId': bookingId,
    });
  });

  Future<void> changeBooking(
    Profile actor,
    String id,
    BookingStatus next,
  ) => db.runTransaction((transaction) async {
    final ref = _bookings.doc(id);
    final data = (await transaction.get(ref)).data();
    if (data == null) throw const AppFailure('Rezervacija ni več na voljo.');
    final booking = Booking.fromData(data);
    final now = DateTime.now();
    final allowed = switch (next) {
      BookingStatus.cancelled =>
        actor.id == booking.touristId && booking.canCancelAt(now),
      BookingStatus.confirmed || BookingStatus.rejected =>
        actor.id == booking.guideId && booking.canDecideAt(now),
      BookingStatus.pending => false,
    };
    if (!allowed) {
      throw const AppFailure('Stanje rezervacije ne dovoljuje tega dejanja.');
    }
    if (next == BookingStatus.confirmed) {
      transaction.update(ref, {'status': next.name});
      return;
    }

    final tourRef = _tours.doc(booking.tourId);
    final slotRef = _slots.doc(booking.slotId);
    final tour = Tour.fromData((await transaction.get(tourRef)).data()!);
    final slot = TourSlot.fromData((await transaction.get(slotRef)).data()!);
    final heldSeats = tour.heldSeats - booking.people;

    // Releasing seats requires the current booking to still hold them.
    transaction.update(ref, {
      'status': next.name,
      'paymentStatus': PaymentStatus.refunded.name,
    });
    transaction.update(slotRef, {
      'reservedSeats': slot.reserved - booking.people,
      'lastBookingId': booking.id,
    });
    transaction.update(tourRef, {
      'heldSeats': heldSeats,
      'holdUntil': heldSeats == 0
          ? Timestamp(0, 0)
          : Timestamp.fromDate(tour.holdUntil),
      'lastBookingId': booking.id,
    });
  });

  Future<void> addReview(
    Profile tourist,
    String id,
    int rating,
    String comment,
  ) => db.runTransaction((transaction) async {
    final bookingRef = _bookings.doc(id);
    final data = (await transaction.get(bookingRef)).data();
    if (data == null) throw const AppFailure('Rezervacija ni več na voljo.');
    final booking = Booking.fromData(data);
    if (booking.touristId != tourist.id ||
        !booking.canReviewAt(DateTime.now())) {
      throw const AppFailure(
        'Te rezervacije še ni mogoče oceniti ali pa je že ocenjena.',
      );
    }
    transaction.set(_reviews.doc(id), {
      'id': id,
      'bookingId': id,
      'tourId': booking.tourId,
      'tourTitle': booking.title,
      'guideId': booking.guideId,
      'touristId': tourist.id,
      'rating': rating,
      'comment': comment,
      'createdAt': FieldValue.serverTimestamp(),
    });
    transaction.update(bookingRef, {'reviewed': true});
  });

  Future<void> seedDemo(Profile guide) async {
    final now = inLjubljana(DateTime.now());
    final day = DateTime.utc(now.year, now.month, now.day);
    for (final (index, draft) in _sampleTours.indexed) {
      final tour = _tours.doc('demo_${guide.id}_$index');
      final date = day.add(Duration(days: index + 2));
      final start = slotTime(date, 15, 0)!;
      final slot = _slots.doc(
        '${tour.id}_${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}',
      );
      await db.runTransaction((transaction) async {
        final tourExists = (await transaction.get(tour)).exists;
        final slotExists = (await transaction.get(slot)).exists;
        if (!tourExists) {
          transaction.set(tour, _newTour(guide, tour.id, draft));
        }
        if (!slotExists) {
          transaction.set(slot, _newSlot(slot.id, tour.id, start, 10));
        }
      });
    }
  }
}

const _sampleTours = [
  TourDraft(
    title: 'Kulinarični sprehod po Ljubljani',
    description: 'Na osrednji tržnici in med ulicami starega mestnega jedra spoznamo ljubljanske kulinarične navade ter zgodbe lokalnih ponudnikov.',
    city: 'Ljubljana',
    category: TourCategory.food,
    price: 2500,
    minutes: 120,
  ),
  TourDraft(
    title: 'Skrivnosti stare Ljubljane',
    description: 'Od rimskih ostankov do mestnih ulic ob Ljubljanici. Ustavimo se pri manj znanih kotičkih in razvozlamo zgodbe starih trgov.',
    city: 'Ljubljana',
    category: TourCategory.history,
    price: 1800,
    minutes: 90,
  ),
  TourDraft(
    title: 'Obalni sprehod po Piranu',
    description: 'S Tartinijevega trga se podamo med ozke ulice, mimo pristanišča in do razgleda z mestnega obzidja.',
    city: 'Piran',
    category: TourCategory.culture,
    price: 2100,
    minutes: 105,
  ),
  TourDraft(
    title: 'Zgodovinski ogled Maribora',
    description: 'Sprehod po Lentu, Glavnem trgu in mimo stare trte poveže zgodbe o reki Dravi, obrti in nastanku mesta.',
    city: 'Maribor',
    category: TourCategory.history,
    price: 1600,
    minutes: 90,
  ),
  TourDraft(
    title: 'Naravne znamenitosti Bleda',
    description: 'Na sprehodu ob jezeru poiščemo razglede na otok, spoznamo izvor jezera in opazujemo življenje na njegovi obali.',
    city: 'Bled',
    category: TourCategory.nature,
    price: 2300,
    minutes: 150,
  ),
];
