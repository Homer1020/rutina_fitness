import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rutina_fitness/features/goals/data/goals_repository.dart';

void main() {
  test('deleting a goal with its routines removes their calendar sessions but keeps workout history', () async {
    final firestore = FakeFirebaseFirestore();
    final repository = FirestoreGoalsRepository(
      uid: 'user-a',
      firestore: firestore,
    );
    final user = firestore.collection('users').doc('user-a');
    await user.collection('goals').doc('goal-a').set({'name': 'Fuerza'});
    await user.collection('routines').doc('routine-a').set({
      'goalId': 'goal-a',
    });
    await user.collection('routines').doc('routine-b').set({
      'goalId': 'goal-b',
    });
    await user.collection('plans').doc('linked-session').set({
      'routineId': 'routine-a',
    });
    await user.collection('plans').doc('goal-session').set({
      'goalId': 'goal-a',
      'routineId': 'routine-b',
    });
    await user.collection('plans').doc('unrelated-session').set({
      'routineId': 'routine-b',
      'goalId': 'goal-b',
    });
    await user.collection('workouts').doc('workout-a').set({
      'routineId': 'routine-a',
      'goalId': 'goal-a',
    });

    await repository.delete('goal-a', deleteRelatedRoutines: true);

    expect(
      await user
          .collection('goals')
          .doc('goal-a')
          .get()
          .then((doc) => doc.exists),
      isFalse,
    );
    expect(
      (await user.collection('routines').get()).docs.map((doc) => doc.id),
      ['routine-b'],
    );
    expect((await user.collection('plans').get()).docs.map((doc) => doc.id), [
      'unrelated-session',
    ]);
    expect(
      (await user.collection('workouts').get()).docs.map((doc) => doc.id),
      ['workout-a'],
    );
  });
}
