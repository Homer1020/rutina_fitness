import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../routines/routines_providers.dart';
import '../../workout/workout_providers.dart';
import '../domain/goal.dart';
import '../domain/goal_progress.dart';

class GoalProgressView extends ConsumerWidget {
  const GoalProgressView({required this.goal, super.key});

  final Goal goal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routinesState = ref.watch(routinesProvider);
    final workoutsState = ref.watch(workoutHistoryProvider);
    final routines = routinesState.asData?.value;
    final workouts = workoutsState.asData?.value;
    if (routines == null || workouts == null) {
      if (routinesState.hasError || workoutsState.hasError) {
        return const Text('No se pudo cargar el progreso semanal.');
      }
      return const Text('Cargando progreso semanal…');
    }

    final progress = calculateGoalProgress(
      goal: goal,
      routines: routines,
      sessions: workouts,
      now: DateTime.now(),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Progreso de esta semana',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(value: progress.fraction),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${progress.completedSessions} de ${progress.weeklyTarget} '
              'sesiones',
            ),
            Text(
              progress.isTargetReached
                  ? 'Meta lograda'
                  : 'Faltan ${progress.remainingSessions}',
            ),
          ],
        ),
      ],
    );
  }
}
