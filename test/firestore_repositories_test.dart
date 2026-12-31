import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rutina_fitness/features/goals/data/goals_repository.dart';
import 'package:rutina_fitness/features/goals/domain/goal.dart';
import 'package:rutina_fitness/features/routines/data/routines_repository.dart';
import 'package:rutina_fitness/features/routines/domain/routine.dart';

void main() {
  late FakeFirebaseFirestore firestore;

  setUp(() {
    firestore = FakeFirebaseFirestore();
  });

  test('saves, updates, streams, and deletes a user goal', () async {
    final repository = FirestoreGoalsRepository(
      uid: 'user-a',
      firestore: firestore,
    );
    final saved = await repository.save(
      Goal(
        id: '',
        name: 'Ganar fuerza',
        weeklySessionsTarget: 3,
        startDate: DateTime(2026, 12, 1),
      ),
    );
    final streamed = await repository.watchGoals().first;

    expect(saved.id, isNotEmpty);
    expect(streamed, hasLength(1));
    expect(streamed.single.name, 'Ganar fuerza');

    await repository.save(
      Goal(
        id: saved.id,
        name: 'Ganar fuerza y movilidad',
        weeklySessionsTarget: 4,
        startDate: DateTime(2026, 12, 1),
        status: GoalStatus.paused,
      ),
    );
    expect(
      (await repository.watchGoals().first).single.status,
      GoalStatus.paused,
    );

    await repository.delete(saved.id);
    expect(await repository.watchGoals().first, isEmpty);
  });

  test('keeps goal data in the authenticated user document path', () async {
    final alice = FirestoreGoalsRepository(uid: 'alice', firestore: firestore);
    final bob = FirestoreGoalsRepository(uid: 'bob', firestore: firestore);

    await alice.save(
      Goal(
        id: '',
        name: 'Más resistencia',
        weeklySessionsTarget: 2,
        startDate: DateTime(2026, 12, 1),
      ),
    );

    expect(await alice.watchGoals().first, hasLength(1));
    expect(await bob.watchGoals().first, isEmpty);
  });

  test('saves and restores ordered routine exercise configuration', () async {
    final repository = FirestoreRoutinesRepository(
      uid: 'user-a',
      firestore: firestore,
    );
    final routine = Routine(
      id: '',
      name: 'Rutina de fuerza',
      goalId: 'goal-1',
      exercises: [
        const RoutineExercise(
          exerciseId: 'wger-1',
          order: 1,
          sets: 3,
          repetitions: 12,
          restSeconds: 60,
        ),
        const RoutineExercise(
          exerciseId: 'everkinetic-33',
          order: 0,
          sets: 2,
          durationSeconds: 30,
          restSeconds: 45,
        ),
      ],
    );

    final saved = await repository.save(routine);
    final restored = (await repository.watchRoutines().first).single;

    expect(saved.id, isNotEmpty);
    expect(restored.goalId, 'goal-1');
    expect(restored.exercises.map((exercise) => exercise.exerciseId), [
      'everkinetic-33',
      'wger-1',
    ]);
    expect(restored.exercises.first.durationSeconds, 30);
    expect(restored.exercises.last.repetitions, 12);
  });

  test('rejects invalid goals and routines before writing', () async {
    final goals = FirestoreGoalsRepository(uid: 'user-a', firestore: firestore);
    final routines = FirestoreRoutinesRepository(
      uid: 'user-a',
      firestore: firestore,
    );

    await expectLater(
      goals.save(
        Goal(
          id: '',
          name: 'x',
          weeklySessionsTarget: 0,
          startDate: DateTime(2026, 12, 1),
        ),
      ),
      throwsA(isA<GoalValidationException>()),
    );
    await expectLater(
      routines.save(Routine(id: '', name: 'Vacía', exercises: const [])),
      throwsA(isA<RoutineValidationException>()),
    );
    expect(await goals.watchGoals().first, isEmpty);
    expect(await routines.watchRoutines().first, isEmpty);
  });
}
