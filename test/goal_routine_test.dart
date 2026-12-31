import 'package:flutter_test/flutter_test.dart';
import 'package:rutina_fitness/features/goals/domain/goal.dart';
import 'package:rutina_fitness/features/routines/domain/routine.dart';

void main() {
  group('Goal', () {
    test('accepts a weekly target and a valid date range', () {
      final goal = Goal(
        id: '',
        name: 'Ganar fuerza',
        weeklySessionsTarget: 3,
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2027, 1, 1),
      );

      expect(goal.validationError, isNull);
    });

    test('rejects invalid names, weekly targets, and inverted dates', () {
      final invalidName = Goal(
        id: '',
        name: '  ',
        weeklySessionsTarget: 3,
        startDate: DateTime(2026, 12, 10),
      );
      final invalidTarget = Goal(
        id: '',
        name: 'Fuerza',
        weeklySessionsTarget: 8,
        startDate: DateTime(2026, 12, 10),
      );
      final invalidDates = Goal(
        id: '',
        name: 'Fuerza',
        weeklySessionsTarget: 3,
        startDate: DateTime(2026, 12, 10),
        endDate: DateTime(2026, 12, 9),
      );

      expect(invalidName.validationError, contains('3 y 60 caracteres'));
      expect(invalidTarget.validationError, contains('1 y 7 sesiones'));
      expect(invalidDates.validationError, contains('igual o posterior'));
    });
  });

  group('RoutineExercise and Routine', () {
    test('accepts either repetitions or a timed exercise with rest', () {
      final repetitions = RoutineExercise(
        exerciseId: 'wger-1',
        order: 0,
        sets: 3,
        repetitions: 12,
        restSeconds: 60,
      );
      final timed = RoutineExercise(
        exerciseId: 'everkinetic-33',
        order: 1,
        sets: 2,
        durationSeconds: 30,
        restSeconds: 45,
      );
      final routine = Routine(
        id: '',
        name: 'Fuerza de piernas',
        exercises: [timed, repetitions],
      );

      expect(routine.validationError, isNull);
      expect(routine.exercises.map((exercise) => exercise.order), [0, 1]);
    });

    test(
      'rejects missing or conflicting exercise targets and duplicate order',
      () {
        final noTarget = RoutineExercise(
          exerciseId: 'wger-1',
          order: 0,
          sets: 3,
          restSeconds: 30,
        );
        final conflictingTarget = RoutineExercise(
          exerciseId: 'wger-1',
          order: 0,
          sets: 3,
          repetitions: 8,
          durationSeconds: 20,
          restSeconds: 30,
        );
        final routine = Routine(
          id: '',
          name: 'Rutina inválida',
          exercises: [noTarget, conflictingTarget],
        );

        expect(noTarget.validationError, contains('repeticiones o duración'));
        expect(
          conflictingTarget.validationError,
          contains('repeticiones o duración'),
        );
        expect(routine.validationError, contains('posición distinta'));
      },
    );
  });
}
