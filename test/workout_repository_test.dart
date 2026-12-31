import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rutina_fitness/features/planner/data/planner_repository.dart';
import 'package:rutina_fitness/features/planner/domain/plan.dart';
import 'package:rutina_fitness/features/workout/data/workouts_repository.dart';
import 'package:rutina_fitness/features/workout/domain/workout_session.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late FirestoreWorkoutsRepository workouts;
  late FirestorePlannerRepository planner;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    workouts = FirestoreWorkoutsRepository(uid: 'user-a', firestore: firestore);
    planner = FirestorePlannerRepository(uid: 'user-a', firestore: firestore);
  });

  test('records start, progress, rating, and completion in history', () async {
    final scheduled = await planner.schedule(
      PlanSession(
        id: '',
        routineId: 'routine-1',
        scheduledDate: DateTime(2026, 12, 30),
      ),
    );
    final startedAt = DateTime(2026, 12, 30, 10);
    final session = await workouts.start(
      WorkoutSession(
        id: '',
        routineId: 'routine-1',
        goalId: 'goal-1',
        planSessionId: scheduled.id,
        startedAt: startedAt,
        completedExercises: const [
          WorkoutExerciseProgress(
            exerciseId: 'wger-1',
            completedSets: 0,
            totalSets: 2,
          ),
        ],
      ),
    );
    const progress = [
      WorkoutExerciseProgress(
        exerciseId: 'wger-1',
        completedSets: 2,
        totalSets: 2,
        completedAt: null,
      ),
    ];
    await workouts.saveProgress(session.id, progress);
    final finishedAt = startedAt.add(const Duration(minutes: 8));
    await workouts.finish(
      workoutId: session.id,
      progress: progress,
      finishedAt: finishedAt,
      rating: 5,
      comment: 'Me sentí con energía.',
    );
    await planner.markCompleted(scheduled.id, finishedAt);

    final history = await workouts.watchHistory().first;
    final plan = await planner
        .watchPlan(
          PlanRange(start: DateTime(2026, 12, 1), end: DateTime(2027, 1, 1)),
        )
        .first;
    expect(history, hasLength(1));
    expect(history.single.isFinished, isTrue);
    expect(history.single.goalId, 'goal-1');
    expect(history.single.completedExercises.single.completedSets, 2);
    expect(history.single.rating, 5);
    expect(history.single.comment, 'Me sentí con energía.');
    expect(plan.sessions.single.completedAt, finishedAt);
  });

  test('requires a valid rating and bounds comments', () async {
    final session = await workouts.start(
      WorkoutSession(
        id: '',
        routineId: 'routine-1',
        startedAt: DateTime(2026, 12, 30, 10),
        completedExercises: const [],
      ),
    );

    await expectLater(
      workouts.finish(
        workoutId: session.id,
        progress: const [],
        finishedAt: DateTime(2026, 12, 30, 11),
        rating: 0,
        comment: '',
      ),
      throwsA(isA<WorkoutRepositoryException>()),
    );
    await expectLater(
      workouts.finish(
        workoutId: session.id,
        progress: const [],
        finishedAt: DateTime(2026, 12, 30, 11),
        rating: 4,
        comment: 'a' * 1001,
      ),
      throwsA(isA<WorkoutRepositoryException>()),
    );
  });
}
