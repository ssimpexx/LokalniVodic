import assert from 'node:assert/strict';
import { randomBytes } from 'node:crypto';
import { createRequire } from 'node:module';
import { test } from 'node:test';

// RULES_TEST_DEPS permits an existing local installation in a separate workspace.
const require = createRequire(process.env.RULES_TEST_DEPS || import.meta.url);
const { initializeTestEnvironment, assertFails, assertSucceeds } = require('@firebase/rules-unit-testing');
const { initializeApp, deleteApp } = require('firebase/app');
const { connectAuthEmulator, createUserWithEmailAndPassword, getAuth, signInWithEmailAndPassword } = require('firebase/auth');
const {
  Timestamp, collection, connectFirestoreEmulator, doc, getDoc, getDocs,
  getFirestore, query, runTransaction, serverTimestamp, setDoc, updateDoc,
  where, writeBatch, deleteDoc,
} = require('firebase/firestore');

const projectId = 'demo-lokalnivodic';
const host = '127.0.0.1';
const firestorePort = Number(process.env.RULES_TEST_FIRESTORE_PORT ?? 8080);
const authPort = Number(process.env.RULES_TEST_AUTH_PORT ?? 9099);
const epoch = Timestamp.fromMillis(0);
const now = Date.now();
const future = Timestamp.fromMillis(now + 86_400_000);
const end = Timestamp.fromMillis(future.toMillis() + 90 * 60_000);
const past = Timestamp.fromMillis(now - 3_600_000);
const tourId = 'stara-ljubljana';
const slotId = 'jutri';
const unique = randomBytes(5).toString('hex');
const password = randomBytes(18).toString('base64url');

function client(name) {
  const app = initializeApp({
    projectId, apiKey: 'demo-local-api-key', appId: 'demo-local-app',
  }, name);
  const auth = getAuth(app);
  connectAuthEmulator(auth, `http://${host}:${authPort}`, { disableWarnings: true });
  const db = getFirestore(app);
  connectFirestoreEmulator(db, host, firestorePort);
  return { app, auth, db };
}

function ref(db, path) { return doc(db, path); }
async function data(db, path) { return (await getDoc(ref(db, path))).data(); }

function tourData(guide, id = tourId) {
  return {
    id, guideId: guide.uid, guideName: guide.name, title: 'Skrivnosti stare Ljubljane',
    city: 'Ljubljana', category: 'history', description: 'Zgodbe in skriti kotički mesta.',
    pricePerPerson: 1800, durationMinutes: 90, isActive: true,
    heldSeats: 0, holdUntil: epoch, lastBookingId: '', createdAt: serverTimestamp(),
  };
}

function slotData(id, startDateTime = future, capacity = 2, parent = tourId) {
  return { id, tourId: parent, startDateTime, capacity, reservedSeats: 0, lastBookingId: '' };
}

function bookingData(tourist, id, tour, slot, people) {
  return {
    id, touristId: tourist.uid, touristName: tourist.name, guideId: tour.guideId,
    tourId: tour.id, tourTitle: tour.title, slotId: slot.id,
    startDateTime: slot.startDateTime,
    endDateTime: Timestamp.fromMillis(slot.startDateTime.toMillis() + tour.durationMinutes * 60_000),
    numberOfPeople: people, pricePerPerson: tour.pricePerPerson,
    totalPrice: tour.pricePerPerson * people, status: 'pending', paymentStatus: 'paid',
    reviewed: false, createdAt: serverTimestamp(),
  };
}

function createBooking(tourist, id, people, selected = slotId, overrides = {}) {
  const { db } = tourist;
  return runTransaction(db, async (tx) => {
    const bookingRef = ref(db, 'bookings/' + id);
    if ((await tx.get(bookingRef)).exists()) return;
    const slotRef = ref(db, 'tour_slots/' + selected);
    const tourRef = ref(db, 'tours/' + tourId);
    const slot = (await tx.get(slotRef)).data();
    const tour = (await tx.get(tourRef)).data();
    const booking = { ...bookingData(tourist, id, tour, slot, people), ...overrides };

    tx.set(bookingRef, booking);
    tx.update(slotRef, { reservedSeats: slot.reservedSeats + people, lastBookingId: id });
    tx.update(tourRef, {
      heldSeats: tour.heldSeats + people, lastBookingId: id,
      holdUntil: tour.holdUntil.toMillis() > booking.endDateTime.toMillis()
        ? tour.holdUntil : booking.endDateTime,
    });
  });
}

function releaseBooking(actor, id, status) {
  const { db } = actor;
  return runTransaction(db, async (tx) => {
    const bookingRef = ref(db, 'bookings/' + id);
    const booking = (await tx.get(bookingRef)).data();
    const slotRef = ref(db, 'tour_slots/' + booking.slotId);
    const tourRef = ref(db, 'tours/' + booking.tourId);
    const slot = (await tx.get(slotRef)).data();
    const tour = (await tx.get(tourRef)).data();
    const heldSeats = tour.heldSeats - booking.numberOfPeople;
    tx.update(bookingRef, { status, paymentStatus: 'refunded' });
    tx.update(slotRef, { reservedSeats: slot.reservedSeats - booking.numberOfPeople, lastBookingId: id });
    tx.update(tourRef, { heldSeats, holdUntil: heldSeats === 0 ? epoch : tour.holdUntil, lastBookingId: id });
  });
}

function reviewBooking(tourist, id, booking, rating = 5) {
  const { db } = tourist;
  const batch = writeBatch(db);
  batch.set(ref(db, 'reviews/' + id), {
    id, bookingId: id, tourId: booking.tourId, tourTitle: booking.tourTitle,
    guideId: booking.guideId, touristId: tourist.uid, rating,
    comment: 'Zanimiv ogled mesta.', createdAt: serverTimestamp(),
  });
  batch.update(ref(db, 'bookings/' + id), { reviewed: true });
  return batch.commit();
}

test('email/password accounts and marketplace workflows with Firestore rules', async (t) => {
  const environment = await initializeTestEnvironment({ projectId, firestore: { host, port: firestorePort } });
  await environment.clearFirestore();
  const apps = [];
  t.after(async () => {
    await Promise.all(apps.map(deleteApp));
    await environment.cleanup();
  });
  const newClient = (name) => {
    const connection = client(name);
    apps.push(connection.app);
    return connection;
  };
  const register = async (name, role, emailAlias) => {
    const connection = newClient(emailAlias);
    const email = emailAlias + '-' + unique + '@example.test';
    const { user } = await createUserWithEmailAndPassword(connection.auth, email, password);
    const account = { uid: user.uid, fullName: name, email, role, createdAt: serverTimestamp() };
    await assertSucceeds(setDoc(ref(connection.db, 'users/' + user.uid), account));
    return { ...connection, uid: user.uid, name, email };
  };

  const guide = await register('Miha Novak', 'guide', 'guide');
  const otherGuide = await register('Ana Kovač', 'guide', 'other-guide');
  const tourist = await register('Maja Zupan', 'tourist', 'tourist');
  const otherTourist = await register('Nejc Kralj', 'tourist', 'other-tourist');
  const anonymous = newClient('anonymous');

  await t.test('roles are fixed and profiles are private', async () => {
    assert.equal((await data(guide.db, 'users/' + guide.uid)).role, 'guide');
    await assertFails(updateDoc(ref(tourist.db, 'users/' + tourist.uid), { role: 'guide' }));
    await assertFails(getDoc(ref(tourist.db, 'users/' + guide.uid)));
    await assertFails(getDocs(collection(anonymous.db, 'tours')));
    await assertFails(setDoc(ref(tourist.db, 'tours/wrong-role'), tourData(tourist, 'wrong-role')));
  });

  await t.test('guide publishes, edits, and owns tour and dates', async () => {
    const batch = writeBatch(guide.db);
    batch.set(ref(guide.db, 'tours/' + tourId), tourData(guide));
    batch.set(ref(guide.db, 'tour_slots/' + slotId), slotData(slotId));
    await assertSucceeds(batch.commit());
    await assertSucceeds(updateDoc(ref(guide.db, 'tours/' + tourId), { city: 'Ljubljana' }));
    await assertFails(updateDoc(ref(otherGuide.db, 'tours/' + tourId), { city: 'Piran' }));
    await assertFails(setDoc(ref(otherGuide.db, 'tour_slots/foreign'), slotData('foreign')));
    await assertFails(setDoc(ref(guide.db, 'tour_slots/past'), slotData('past', past)));
    assert.equal((await getDocs(query(collection(guide.db, 'tours'), where('guideId', '==', guide.uid)))).size, 1);
    assert.equal((await getDocs(query(collection(guide.db, 'tour_slots'), where('tourId', '==', tourId)))).size, 1);
    await assertFails(getDocs(query(collection(otherGuide.db, 'tour_slots'), where('tourId', '==', tourId))));
    const listings = await getDocs(query(collection(tourist.db, 'tours'), where('isActive', '==', true)));
    assert.equal(listings.docs[0].id, tourId);
    assert.equal((await getDocs(collection(tourist.db, 'tour_slots'))).size, 1);
  });

  let winningTourist, winningId;
  await t.test('atomic booking enforces quote, dates, capacity and checkout idempotency', async () => {
    const tour = await data(tourist.db, 'tours/' + tourId);
    const slot = await data(tourist.db, 'tour_slots/' + slotId);
    await assertFails(setDoc(ref(tourist.db, 'bookings/unlinked'), bookingData(tourist, 'unlinked', tour, slot, 1)));
    await assertFails(updateDoc(ref(tourist.db, 'tour_slots/' + slotId), { reservedSeats: 1 }));
    await assertFails(createBooking(tourist, 'bad-price', 1, slotId, { totalPrice: 1 }));
    await assertFails(createBooking(tourist, 'unpaid', 1, slotId, { paymentStatus: 'refunded' }));
    await environment.withSecurityRulesDisabled(async (context) => {
      const db = context.firestore();
      await setDoc(ref(db, 'tour_slots/ended'), slotData('ended', past));
    });
    await assertFails(createBooking(tourist, 'late', 1, 'ended'));
    const results = await Promise.allSettled([
      createBooking(tourist, 'race-one', 2),
      createBooking(otherTourist, 'race-two', 2),
    ]);
    assert.equal(results.filter((result) => result.status === 'fulfilled').length, 1);
    const firstWon = results[0].status === 'fulfilled';
    winningTourist = firstWon ? tourist : otherTourist;
    winningId = firstWon ? 'race-one' : 'race-two';
    await assertSucceeds(createBooking(winningTourist, winningId, 2));
    assert.equal((await data(tourist.db, 'tour_slots/' + slotId)).reservedSeats, 2);
    assert.equal((await data(tourist.db, 'tours/' + tourId)).heldSeats, 2);
    const booking = await data(winningTourist.db, 'bookings/' + winningId);
    assert.equal(booking.status, 'pending');
    assert.equal(booking.paymentStatus, 'paid');
    assert.equal(booking.totalPrice, 3600);
    assert.equal((await getDocs(query(collection(guide.db, 'bookings'), where('guideId', '==', guide.uid)))).size, 1);
    const losingTourist = firstWon ? otherTourist : tourist;
    assert.equal((await getDocs(query(collection(losingTourist.db, 'bookings'), where('touristId', '==', losingTourist.uid)))).size, 0);
    await assertFails(getDoc(ref(losingTourist.db, 'bookings/' + winningId)));
    await assertFails(updateDoc(ref(otherGuide.db, 'bookings/' + winningId), { status: 'confirmed' }));
    await assertFails(updateDoc(ref(guide.db, 'tour_slots/' + slotId), { capacity: 1 }));
    await assertFails(updateDoc(ref(guide.db, 'tour_slots/' + slotId), { startDateTime: end }));
    await assertFails(deleteDoc(ref(guide.db, 'tour_slots/' + slotId)));
    await assertFails(updateDoc(ref(guide.db, 'tours/' + tourId), { isActive: false }));
  });

  await t.test('guide confirms, tourist cancels, and guide rejects with one seat release', async () => {
    const path = 'bookings/' + winningId;
    await assertFails(updateDoc(ref(winningTourist.db, path), { status: 'confirmed' }));
    await assertSucceeds(updateDoc(ref(guide.db, path), { status: 'confirmed' }));
    assert.equal((await data(winningTourist.db, path)).status, 'confirmed');
    await assertSucceeds(updateDoc(ref(guide.db, 'tours/' + tourId), { pricePerPerson: 2000 }));
    assert.equal((await data(winningTourist.db, path)).pricePerPerson, 1800);
    await assertFails(updateDoc(ref(winningTourist.db, path), { status: 'cancelled', paymentStatus: 'refunded' }));
    await assertSucceeds(releaseBooking(winningTourist, winningId, 'cancelled'));
    assert.equal((await data(guide.db, path)).paymentStatus, 'refunded');
    assert.equal((await data(guide.db, path)).status, 'cancelled');
    await assertFails(releaseBooking(winningTourist, winningId, 'cancelled'));
    await assertFails(updateDoc(ref(guide.db, path), { status: 'confirmed' }));
    assert.equal((await data(guide.db, 'tour_slots/' + slotId)).reservedSeats, 0);

    await createBooking(tourist, 'rejected', 1);
    await assertSucceeds(releaseBooking(guide, 'rejected', 'rejected'));
    assert.equal((await data(tourist.db, 'bookings/rejected')).status, 'rejected');
    assert.equal((await data(tourist.db, 'bookings/rejected')).paymentStatus, 'refunded');
    await assertFails(releaseBooking(guide, 'rejected', 'rejected'));
    assert.equal((await data(guide.db, 'tour_slots/' + slotId)).reservedSeats, 0);
    assert.equal((await data(guide.db, 'tours/' + tourId)).heldSeats, 0);
    await assertSucceeds(updateDoc(ref(guide.db, 'tours/' + tourId), { isActive: false }));
    assert.equal((await getDocs(query(collection(tourist.db, 'tours'), where('isActive', '==', true)))).size, 0);
    await assertSucceeds(updateDoc(ref(guide.db, 'tours/' + tourId), { isActive: true }));
  });

  await t.test('groups can reserve all remaining seats and cancel the correct number', async () => {
    const groupSlot = 'skupinski-termin';
    const slotPath = 'tour_slots/' + groupSlot;
    const tourPath = 'tours/' + tourId;
    await assertSucceeds(setDoc(ref(guide.db, slotPath), slotData(groupSlot, future, 20)));
    await assertFails(createBooking(tourist, 'too-many', 21, groupSlot));
    await assertFails(createBooking(tourist, 'zero-people', 0, groupSlot));
    await assertFails(createBooking(tourist, 'fractional-people', 7.5, groupSlot));

    await assertSucceeds(createBooking(tourist, 'group-seven', 7, groupSlot));
    const first = await data(tourist.db, 'bookings/group-seven');
    assert.equal(first.numberOfPeople, 7);
    assert.equal(first.totalPrice, first.pricePerPerson * 7);
    assert.equal((await data(tourist.db, slotPath)).reservedSeats, 7);
    await assertFails(createBooking(otherTourist, 'over-remaining', 14, groupSlot));
    await assertSucceeds(createBooking(otherTourist, 'group-thirteen', 13, groupSlot));
    assert.equal((await data(tourist.db, slotPath)).reservedSeats, 20);
    assert.equal((await data(tourist.db, tourPath)).heldSeats, 20);
    await assertFails(createBooking(tourist, 'full-slot', 1, groupSlot));

    await assertSucceeds(releaseBooking(tourist, 'group-seven', 'cancelled'));
    const cancelled = await data(tourist.db, 'bookings/group-seven');
    assert.equal(cancelled.status, 'cancelled');
    assert.equal(cancelled.paymentStatus, 'refunded');
    assert.equal(cancelled.totalPrice, first.totalPrice);
    assert.equal((await data(tourist.db, slotPath)).reservedSeats, 13);
    assert.equal((await data(tourist.db, tourPath)).heldSeats, 13);
    await assertFails(releaseBooking(tourist, 'group-seven', 'cancelled'));
    await assertSucceeds(releaseBooking(otherTourist, 'group-thirteen', 'cancelled'));
    assert.equal((await data(tourist.db, slotPath)).reservedSeats, 0);
    assert.equal((await data(tourist.db, tourPath)).heldSeats, 0);
  });

  await t.test('only the tourist can review a completed confirmed reservation once', async () => {
    await createBooking(tourist, 'reviewable', 1);
    const path = 'bookings/reviewable';
    const bookingRef = ref(guide.db, path);
    const booking = await data(tourist.db, path);
    await assertFails(reviewBooking(tourist, 'reviewable', booking));
    await assertSucceeds(updateDoc(bookingRef, { status: 'confirmed' }));
    await assertFails(reviewBooking(tourist, 'reviewable', booking));
    await environment.withSecurityRulesDisabled(async (context) => {
      const db = context.firestore();
      const batch = writeBatch(db);
      batch.update(ref(db, path), { startDateTime: past, endDateTime: past });
      batch.update(ref(db, 'tour_slots/' + slotId), { startDateTime: past });
      batch.update(ref(db, 'tours/' + tourId), { holdUntil: past });
      const cancelled = await data(guide.db, 'bookings/rejected');
      batch.update(ref(db, 'bookings/rejected'), { endDateTime: past });
      assert.equal(cancelled.status, 'rejected');
      await batch.commit();
    });
    await assertFails(reviewBooking(tourist, 'rejected', await data(tourist.db, 'bookings/rejected')));
    await assertFails(reviewBooking(otherTourist, 'reviewable', booking));
    await assertFails(reviewBooking(tourist, 'reviewable', booking, 6));
    await assertFails(updateDoc(ref(tourist.db, path), { reviewed: true }));
    await assertSucceeds(reviewBooking(tourist, 'reviewable', booking));
    await assertFails(reviewBooking(tourist, 'reviewable', booking));
    await assertFails(updateDoc(ref(guide.db, 'reviews/reviewable'), { rating: 1 }));
    await assertFails(getDoc(ref(otherGuide.db, 'reviews/reviewable')));
    assert.equal((await getDocs(query(collection(guide.db, 'reviews'), where('guideId', '==', guide.uid)))).size, 1);
    assert.equal((await getDocs(query(collection(tourist.db, 'reviews'), where('tourId', '==', tourId)))).size, 1);
    assert.equal((await data(tourist.db, path)).reviewed, true);
    await assertSucceeds(updateDoc(ref(guide.db, 'tours/' + tourId), { isActive: false }));
  });

  await t.test('fresh Firebase clients can log in and retrieve persisted role data', async () => {
    for (const [account, role] of [[tourist, 'tourist'], [guide, 'guide']]) {
      const fresh = newClient('fresh-' + role);
      const result = await signInWithEmailAndPassword(fresh.auth, account.email, password);
      assert.equal(result.user.uid, account.uid);
      assert.equal((await data(fresh.db, 'users/' + account.uid)).role, role);
      const field = role === 'tourist' ? 'touristId' : 'guideId';
      const bookings = await getDocs(query(collection(fresh.db, 'bookings'), where(field, '==', account.uid)));
      assert.ok(bookings.docs.some((item) => item.id === 'reviewable'));
    }
  });
});
