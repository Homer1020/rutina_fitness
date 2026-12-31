import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/date_format.dart';
import '../domain/goal.dart';
import '../goals_providers.dart';
import 'goal_delete_confirmation.dart';
import 'goal_progress_view.dart';

class GoalDetailScreen extends ConsumerWidget {
  const GoalDetailScreen({required this.goalId, super.key});

  final String goalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goalsState = ref.watch(goalsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Detalles del objetivo')),
      body: goalsState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('No se pudo cargar el objetivo: $error'),
          ),
        ),
        data: (goals) {
          Goal? goal;
          for (final item in goals) {
            if (item.id == goalId) {
              goal = item;
              break;
            }
          }
          if (goal == null) {
            return const Center(child: Text('No encontramos este objetivo.'));
          }
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                goal.name,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: GoalProgressView(goal: goal),
                ),
              ),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.repeat),
                  title: const Text('Sesiones por semana'),
                  subtitle: Text('${goal.weeklySessionsTarget} sesiones'),
                ),
              ),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.calendar_today_outlined),
                  title: const Text('Fecha de inicio'),
                  subtitle: Text(formatDate(goal.startDate)),
                ),
              ),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.event_available_outlined),
                  title: const Text('Fecha de término'),
                  subtitle: Text(
                    goal.endDate == null
                        ? 'Sin fecha de término'
                        : formatDate(goal.endDate!),
                  ),
                ),
              ),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.flag_outlined),
                  title: const Text('Estado'),
                  subtitle: Text(_statusLabel(goal.status)),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('delete-goal-detail'),
                onPressed: () => _deleteGoal(context, ref, goal!),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Eliminar objetivo'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _deleteGoal(
    BuildContext context,
    WidgetRef ref,
    Goal goal,
  ) async {
    final choice = await confirmGoalDeletion(context, goal);
    if (choice == GoalDeletionChoice.cancel || !context.mounted) return;
    final deleteRelatedRoutines = choice == GoalDeletionChoice.goalAndRoutines;
    try {
      await ref
          .read(goalsRepositoryProvider)
          .delete(goal.id, deleteRelatedRoutines: deleteRelatedRoutines);
      if (!context.mounted) return;
      context.go('/goals');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            deleteRelatedRoutines
                ? 'Objetivo y rutinas relacionadas eliminados.'
                : 'Objetivo eliminado; las rutinas se conservaron.',
          ),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo eliminar el objetivo: $error')),
      );
    }
  }

  String _statusLabel(GoalStatus status) => switch (status) {
    GoalStatus.active => 'Activo',
    GoalStatus.completed => 'Completado',
    GoalStatus.paused => 'Pausado',
  };
}
