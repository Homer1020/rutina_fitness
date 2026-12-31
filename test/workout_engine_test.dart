import 'package:flutter_test/flutter_test.dart';
import 'package:rutina_fitness/features/routines/domain/routine.dart';
import 'package:rutina_fitness/features/workout/application/workout_engine.dart';
import 'package:rutina_fitness/features/workout/domain/workout_session.dart';

void main() {
  test('advances repetition sets, rest timers, timed work, and completion', () {
    final routine = Routine(
      id: 'routine-1',
      name: 'Fuerza y movilidad',
      exercises: const [
        RoutineExercise(
          exerciseId: 'wger-1',
          order: 0,
          sets: 2,
          repetitions: 10,
          restSeconds: 3,
        ),
        RoutineExercise(
          exerciseId: 'everkinetic-33',
          order: 1,
          sets: 1,
          durationSeconds: 5,
          restSeconds: 2,
        ),
        RoutineExercise(
          exerciseId: 'wger-2',
          order: 2,
          sets: 1,
          repetitions: 8,
          restSeconds: 0,
        ),
      ],
    );
    final engine = WorkoutEngine(routine);
    final start = DateTime(2026, 12, 30, 10);
    engine.start(now: start);

    expect(engine.phase, WorkoutPhase.work);
    expect(engine.currentExercise.exerciseId, 'wger-1');
    engine.completeCurrentSet(now: start);
    expect(engine.phase, WorkoutPhase.rest);
    expect(engine.remainingSeconds, 3);
    expect(engine.progress.first.completedSets, 1);

    engine.tick(now: start.add(const Duration(seconds: 2)));
    expect(engine.remainingSeconds, 1);
    engine.tick(now: start.add(const Duration(seconds: 3)));
    expect(engine.phase, WorkoutPhase.work);
    expect(engine.setNumber, 2);

    engine.completeCurrentSet(now: start.add(const Duration(seconds: 3)));
    expect(engine.phase, WorkoutPhase.rest);
    expect(engine.currentExercise.exerciseId, 'everkinetic-33');
    engine.tick(now: start.add(const Duration(seconds: 6)));
    expect(engine.phase, WorkoutPhase.work);
    expect(engine.remainingSeconds, 5);
    engine.tick(now: start.add(const Duration(seconds: 10)));
    expect(engine.remainingSeconds, 1);
    engine.tick(now: start.add(const Duration(seconds: 11)));
    expect(engine.phase, WorkoutPhase.rest);
    expect(engine.remainingSeconds, 2);
    engine.tick(now: start.add(const Duration(seconds: 13)));
    expect(engine.phase, WorkoutPhase.work);
    expect(engine.currentExercise.exerciseId, 'wger-2');
    engine.completeCurrentSet(now: start.add(const Duration(seconds: 13)));

    expect(engine.isCompleted, isTrue);
    expect(engine.completionFraction, 1);
    expect(engine.progress.map((item) => item.isComplete), [true, true, true]);
    expect(engine.finishedAt, start.add(const Duration(seconds: 13)));
  });

  test('supports skipping a rest and guards unsupported transitions', () {
    final routine = Routine(
      id: 'routine-1',
      name: 'Rutina corta',
      exercises: const [
        RoutineExercise(
          exerciseId: 'wger-1',
          order: 0,
          sets: 2,
          repetitions: 8,
          restSeconds: 15,
        ),
      ],
    );
    final engine = WorkoutEngine(routine);
    final start = DateTime(2026, 12, 30, 10);
    engine.start(now: start);
    expect(() => engine.start(now: start), throwsStateError);

    engine.completeCurrentSet(now: start);
    expect(() => engine.completeCurrentSet(now: start), throwsStateError);
    engine.skipRest(now: start.add(const Duration(seconds: 1)));
    expect(engine.phase, WorkoutPhase.work);
    engine.completeCurrentSet(now: start.add(const Duration(seconds: 2)));
    expect(engine.isCompleted, isTrue);
  });
}
