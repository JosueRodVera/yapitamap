import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { after, before, beforeEach, test } from 'node:test';

import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection,
  doc,
  GeoPoint,
  getDoc,
  getDocs,
  query,
  serverTimestamp,
  setDoc,
  updateDoc,
  where,
} from 'firebase/firestore';

const projectId = 'demo-yapitamap';
let environment;

before(async () => {
  environment = await initializeTestEnvironment({
    projectId,
    firestore: {
      rules: await readFile(new URL('../firestore.rules', import.meta.url), 'utf8'),
    },
  });
});

after(async () => {
  await environment?.cleanup();
});

beforeEach(async () => {
  await environment.clearFirestore();
  await environment.withSecurityRulesDisabled(async (context) => {
    const database = context.firestore();
    await setDoc(doc(database, 'users', 'user-a'), {
      uid: 'user-a',
      email: 'user-a@example.com',
      role: 'user',
    });
    await setDoc(doc(database, 'users', 'user-b'), {
      uid: 'user-b',
      email: 'user-b@example.com',
      role: 'user',
    });
    await setDoc(doc(database, 'users', 'admin'), {
      uid: 'admin',
      email: 'admin@example.com',
      role: 'admin',
    });
  });
});

function restaurantData(createdBy) {
  return {
    name: 'Yapa Restaurant',
    description: 'Local test restaurant',
    category: 'Restaurante',
    address: 'Centro',
    location: new GeoPoint(-16.398, -71.535),
    latitude: -16.398,
    longitude: -71.535,
    createdBy,
    status: 'pending',
    reviewedBy: null,
    reviewedAt: null,
    rejectionReason: '',
  };
}

test('admin can list and review another user’s pending restaurants', async () => {
  const ownerDb = environment.authenticatedContext('user-a').firestore();
  await assertSucceeds(
    setDoc(doc(ownerDb, 'restaurants', 'to-approve'), restaurantData('user-a')),
  );
  await assertSucceeds(
    setDoc(doc(ownerDb, 'restaurants', 'to-reject'), restaurantData('user-a')),
  );

  const adminDb = environment.authenticatedContext('admin').firestore();
  const pending = await assertSucceeds(
    getDocs(collection(adminDb, 'restaurants')),
  );
  assert.deepEqual(
    pending.docs.map((restaurant) => restaurant.id).sort(),
    ['to-approve', 'to-reject'],
  );

  await assertSucceeds(
    updateDoc(doc(adminDb, 'restaurants', 'to-approve'), {
      status: 'approved',
      reviewedBy: 'admin',
      reviewedAt: serverTimestamp(),
      rejectionReason: '',
    }),
  );
  await assertSucceeds(
    updateDoc(doc(adminDb, 'restaurants', 'to-reject'), {
      status: 'rejected',
      reviewedBy: 'admin',
      reviewedAt: serverTimestamp(),
      rejectionReason: 'Falta información de contacto',
    }),
  );

  const approved = await assertSucceeds(
    getDoc(doc(adminDb, 'restaurants', 'to-approve')),
  );
  const rejected = await assertSucceeds(
    getDoc(doc(adminDb, 'restaurants', 'to-reject')),
  );
  assert.equal(approved.data()?.status, 'approved');
  assert.equal(approved.data()?.reviewedBy, 'admin');
  assert.equal(rejected.data()?.status, 'rejected');
  assert.equal(rejected.data()?.rejectionReason, 'Falta información de contacto');
});

test('admin can review a restaurant they created', async () => {
  const adminDb = environment.authenticatedContext('admin').firestore();
  await assertSucceeds(
    setDoc(doc(adminDb, 'restaurants', 'admin-owned'), restaurantData('admin')),
  );
  await assertSucceeds(
    updateDoc(doc(adminDb, 'restaurants', 'admin-owned'), {
      status: 'approved',
      reviewedBy: 'admin',
      reviewedAt: serverTimestamp(),
      rejectionReason: '',
    }),
  );
});

test('normal users cannot review restaurants or promote themselves', async () => {
  const ownerDb = environment.authenticatedContext('user-a').firestore();
  const otherDb = environment.authenticatedContext('user-b').firestore();
  await assertSucceeds(
    setDoc(doc(ownerDb, 'restaurants', 'owned'), restaurantData('user-a')),
  );
  const ownPending = await assertSucceeds(
    getDocs(
      query(
        collection(ownerDb, 'restaurants'),
        where('createdBy', '==', 'user-a'),
        where('status', '==', 'pending'),
      ),
    ),
  );
  assert.equal(ownPending.size, 1);

  await assertFails(
    updateDoc(doc(ownerDb, 'restaurants', 'owned'), {
      status: 'approved',
      reviewedBy: 'user-a',
      reviewedAt: serverTimestamp(),
      rejectionReason: '',
    }),
  );
  await assertFails(
    updateDoc(doc(otherDb, 'restaurants', 'owned'), {
      status: 'rejected',
      reviewedBy: 'user-b',
      reviewedAt: serverTimestamp(),
      rejectionReason: 'Not authorized',
    }),
  );
  await assertFails(
    updateDoc(doc(ownerDb, 'restaurants', 'owned'), { createdBy: 'user-b' }),
  );
  await assertFails(
    updateDoc(doc(ownerDb, 'users', 'user-a'), { role: 'admin' }),
  );
});

test('notification writes require the authenticated restaurant owner', async () => {
  const ownerDb = environment.authenticatedContext('user-a').firestore();
  const otherDb = environment.authenticatedContext('user-b').firestore();
  const restaurantRef = doc(ownerDb, 'restaurants', 'notification-request');
  await assertSucceeds(
    setDoc(restaurantRef, restaurantData('user-a')),
  );

  const notification = {
    type: 'new_request',
    requesterUid: 'user-a',
    restaurantId: 'notification-request',
    restaurantName: 'Yapa Restaurant',
    read: false,
  };
  await assertSucceeds(
    setDoc(doc(ownerDb, 'notifications', 'owner-request'), notification),
  );
  await assertFails(
    setDoc(doc(otherDb, 'notifications', 'forged-request'), {
      ...notification,
      requesterUid: 'user-b',
    }),
  );
  await assertFails(
    setDoc(
      doc(environment.unauthenticatedContext().firestore(), 'notifications', 'public'),
      notification,
    ),
  );
});
