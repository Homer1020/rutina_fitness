import 'package:flutter_test/flutter_test.dart';
import 'package:rutina_fitness/features/goals/domain/goal.dart';
import 'package:rutina_fitness/features/goals/domain/goal_progress.dart';
import 'package:rutina_fitness/features/routines/domain/routine.dart';
import 'package:rutina_fitness/features/workout/domain/workout_session.dart';

void main() {
  test('counts only finished sessions for this goal in the current week', () {
    final goal = Goal(
      id: 'goal-1',
      name: 'Crear constancia',
      weeklySessionsTarget: 3,
      startDate: DateTime(2026, 12, 28),
      endDate: DateTime(2026, 12, 30),
    );
    final routines = [
      Routine(id: 'routine-1', name: 'Fuerza', goalId: goal.id, exercises: []),
      Routine(id: 'routine-2', name: 'Cardio', goalId: 'goal-2', exercises: []),
    ];
    final sessions = [
      _session(
        id: 'snapshot-goal',
        routineId: 'deleted-routine',
        goalId: goal.id,
        finishedAt: DateTime(2026, 12, 28, 12),
      ),
      _session(
        id: 'legacy-routine-link',
        routineId: 'routine-1',
        finishedAt: DateTime(2026, 12, 29, 12),
      ),
      _session(
        id: 'third-session',
        routineId: 'routine-1',
        goalId: goal.id,
        finishedAt: DateTime(2026, 12, 30, 12),
      ),
      _session(id: 'unfinished', routineId: 'routine-1'),
      _session(
        id: 'other-goal',
        routineId: 'routine-1',
        goalId: 'goal-2',
        finishedAt: DateTime(2026, 12, 30, 13),
      ),
      _session(
        id: 'previous-week',
        routineId: 'routine-1',
        finishedAt: DateTime(2026, 12, 27, 12),
      ),
      _session(
        id: 'after-end-date',
        routineId: 'routine-1',
        finishedAt: DateTime(2026, 12, 31, 12),
      ),
    ];

    final progress = calculateGoalProgress(
      goal: goal,
      routines: routines,
      sessions: sessions,
      now: DateTime(2026, 12, 30, 16),
    );

    expect(progress.completedSessions, 3);
    expect(progress.weeklyTarget, 3);
    expect(progress.fraction, 1);
    expect(progress.remainingSessions, 0);
    expect(progress.isTargetReached, isTrue);
  });
}

WorkoutSession _session({
  required String id,
  required String routineId,
  String? goalId,
  DateTime? finishedAt,
}) => WorkoutSession(
  id: id,
  routineId: routineId,
  goalId: goalId,
  startedAt: DateTime(2026, 12, 30, 10),
  finishedAt: finishedAt,
  completedExercises: const [],
);
