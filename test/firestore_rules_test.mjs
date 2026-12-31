import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { after, before, test } from 'node:test';

import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import { doc, getDoc, setDoc } from 'firebase/firestore';

let testEnvironment;

before(async () => {
  const rules = await readFile(new URL('../firestore.rules', import.meta.url), 'utf8');
  testEnvironment = await initializeTestEnvironment({
    projectId: 'rutina-fitness-rules-test',
    firestore: { rules },
  });
});

after(async () => {
  await testEnvironment?.cleanup();
});

test('allows an authenticated user to read and write their own documents', async () => {
  const alice = testEnvironment.authenticatedContext('alice').firestore();
  const goal = doc(alice, 'users/alice/goals/goal-1');

  await assertSucceeds(setDoc(goal, { name: 'Fuerza' }));
  const snapshot = await assertSucceeds(getDoc(goal));
  assert.equal(snapshot.data()?.name, 'Fuerza');

  const routine = doc(alice, 'users/alice/routines/routine-1');
  await assertSucceeds(setDoc(routine, { name: 'Tren superior', exercises: [] }));
  assert.equal((await assertSucceeds(getDoc(routine))).data()?.name, 'Tren superior');

  const plannedSession = doc(alice, 'users/alice/plans/session-1');
  await assertSucceeds(
    setDoc(plannedSession, { routineId: 'routine-1', scheduledDate: new Date() }),
  );

  const workout = doc(alice, 'users/alice/workouts/workout-1');
  await assertSucceeds(
    setDoc(workout, { routineId: 'routine-1', rating: 5 }),
  );
});

test('prevents one user from reading or writing another user documents', async () => {
  const alice = testEnvironment.authenticatedContext('alice').firestore();
  const bob = testEnvironment.authenticatedContext('bob').firestore();
  const aliceGoal = doc(alice, 'users/alice/goals/goal-private');

  await assertSucceeds(setDoc(aliceGoal, { name: 'Privado' }));
  await assertFails(getDoc(doc(bob, 'users/alice/goals/goal-private')));
  await assertFails(
    setDoc(doc(bob, 'users/alice/goals/goal-stolen'), { name: 'No permitido' }),
  );
});

test('denies unauthenticated access and documents outside user collections', async () => {
  const anonymous = testEnvironment.unauthenticatedContext().firestore();
  const alice = testEnvironment.authenticatedContext('alice').firestore();

  await assertFails(
    getDoc(doc(anonymous, 'users/alice/goals/goal-1')),
  );
  await assertFails(
    setDoc(doc(alice, 'public/announcements/latest/item'), {
      title: 'No permitido',
    }),
  );
});