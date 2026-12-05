import { readFileSync } from 'node:fs';
import { after, before, beforeEach, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  Timestamp,
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  query,
  setDoc,
  updateDoc,
  where,
} from 'firebase/firestore';

const projectId = 'demo-control-driver-flutter-26-03';
const rules = readFileSync(new URL('../firestore.rules', import.meta.url), 'utf8');
let testEnvironment;

before(async () => {
  testEnvironment = await initializeTestEnvironment({
    projectId,
    firestore: { rules },
  });
});

after(async () => {
  await testEnvironment.cleanup();
});

beforeEach(async () => {
  await testEnvironment.clearFirestore();
});

function validDocuments(userId = 'owner') {
  const timestamp = Timestamp.fromDate(new Date('2026-01-01T12:00:00.000Z'));

  return {
    vehicles: {
      id: 'vehicle-1',
      userId,
      brand: 'Toyota',
      model: 'Corolla',
      year: 2020,
      plate: 'ABC123',
      fuelEfficiency: 12.5,
      nickname: null,
      createdAt: timestamp,
    },
    incomes: {
      id: 'income-1',
      userId,
      vehicleId: 'vehicle-1',
      date: timestamp,
      platform: 'Uber',
      initialOdometer: 1000,
      finalOdometer: null,
      subtotalEarning: null,
      extraEarning: 0,
      fuelCostForDay: 0,
      kilometersDriven: 0,
      totalEarning: 0,
      isCompleted: false,
    },
    expenses: {
      id: 'expense-1',
      userId,
      vehicleId: 'vehicle-1',
      date: timestamp,
      type: 'otros',
      amount: 500,
      odometer: 1000,
      description: null,
      liters: 0,
      pricePerLiter: 0,
      isCash: false,
      category: 'Otros',
    },
    platforms: {
      id: 'platform-1',
      userId,
      name: 'Uber',
    },
    maintenances: {
      id: 'maintenance-1',
      userId,
      vehicleId: 'vehicle-1',
      description: 'Cambio de aceite',
      lastMaintenanceKm: 1000,
      intervalKm: 5000,
    },
  };
}

test('owners can create and query each app collection by userId', async () => {
  const db = testEnvironment.authenticatedContext('owner').firestore();
  const documents = validDocuments();

  for (const [collectionName, data] of Object.entries(documents)) {
    await assertSucceeds(setDoc(doc(db, collectionName, data.id), data));
    await assertSucceeds(
      getDocs(
        query(
          collection(db, collectionName),
          where('userId', '==', 'owner'),
        ),
      ),
    );
  }
});

test('requires authentication and prevents cross-owner reads and unfiltered queries', async () => {
  const documents = validDocuments();
  const ownerDb = testEnvironment.authenticatedContext('owner').firestore();
  const otherDb = testEnvironment.authenticatedContext('other').firestore();
  const unauthenticatedDb = testEnvironment.unauthenticatedContext().firestore();
  const vehicle = documents.vehicles;

  await assertFails(
    setDoc(doc(unauthenticatedDb, 'vehicles', vehicle.id), vehicle),
  );
  await assertSucceeds(setDoc(doc(ownerDb, 'vehicles', vehicle.id), vehicle));
  await assertFails(getDoc(doc(otherDb, 'vehicles', vehicle.id)));
  await assertFails(getDocs(collection(ownerDb, 'vehicles')));
  await assertFails(setDoc(doc(ownerDb, 'unknown', 'document-1'), vehicle));
});

test('rejects invalid ownership, schemas, and values', async () => {
  const db = testEnvironment.authenticatedContext('owner').firestore();
  const documents = validDocuments();

  for (const [collectionName, data] of Object.entries(documents)) {
    await assertFails(
      setDoc(
        doc(db, collectionName, `wrong-owner-${data.id}`),
        { ...data, id: `wrong-owner-${data.id}`, userId: 'other' },
      ),
    );
    await assertFails(
      setDoc(
        doc(db, collectionName, `extra-field-${data.id}`),
        { ...data, id: `extra-field-${data.id}`, unexpected: true },
      ),
    );
  }

  await assertFails(
    setDoc(
      doc(db, 'vehicles', 'invalid-vehicle'),
      {
        ...documents.vehicles,
        id: 'invalid-vehicle',
        fuelEfficiency: 0,
      },
    ),
  );
  await assertFails(
    setDoc(
      doc(db, 'incomes', 'invalid-income'),
      {
        ...documents.incomes,
        id: 'invalid-income',
        initialOdometer: -1,
      },
    ),
  );
  await assertFails(
    setDoc(
      doc(db, 'expenses', 'invalid-expense'),
      {
        ...documents.expenses,
        id: 'invalid-expense',
        amount: -1,
      },
    ),
  );
  await assertFails(
    setDoc(
      doc(db, 'platforms', 'invalid-platform'),
      { ...documents.platforms, id: 'invalid-platform', name: '' },
    ),
  );
  await assertFails(
    setDoc(
      doc(db, 'maintenances', 'invalid-maintenance'),
      {
        ...documents.maintenances,
        id: 'invalid-maintenance',
        intervalKm: 0,
      },
    ),
  );
});

test('allows owner edits but prevents changing ownership', async () => {
  const db = testEnvironment.authenticatedContext('owner').firestore();
  const platform = validDocuments().platforms;
  const reference = doc(db, 'platforms', platform.id);

  await assertSucceeds(setDoc(reference, platform));
  await assertSucceeds(updateDoc(reference, { name: 'Didi' }));
  await assertFails(updateDoc(reference, { userId: 'other' }));
  await assertSucceeds(deleteDoc(reference));
});
