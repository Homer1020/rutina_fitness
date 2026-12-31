import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/date_format.dart';
import '../domain/goal.dart';
import '../goals_providers.dart';
import 'goal_delete_confirmation.dart';
import 'goal_progress_view.dart';

class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goalsState = ref.watch(goalsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis objetivos'),
        leading: BackButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/home');
            }
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/goals/new'),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo objetivo'),
      ),
      body: goalsState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => _GoalsMessage(
          icon: Icons.cloud_off_outlined,
          message: 'No se pudieron cargar los objetivos: $error',
        ),
        data: (goals) => goals.isEmpty
            ? const _GoalsMessage(
                icon: Icons.flag_outlined,
                message: 'Todavía no tienes objetivos. Crea uno para empezar.',
              )
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                itemCount: goals.length,
                itemBuilder: (context, index) => _GoalCard(goal: goals[index]),
              ),
      ),
    );
  }
}

class _GoalCard extends ConsumerWidget {
  const _GoalCard({required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final endDate = goal.endDate == null
        ? 'Sin fecha de término'
        : formatDate(goal.endDate!);
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.flag_outlined)),
            title: Text(goal.name),
            subtitle: Text(
              '${goal.weeklySessionsTarget} sesiones por semana\n'
              '${formatDate(goal.startDate)} — $endDate\n'
              'Estado: ${_statusLabel(goal.status)}',
            ),
            isThreeLine: true,
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/goals/${goal.id}'),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GoalProgressView(goal: goal),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    key: Key('delete-goal-${goal.id}'),
                    onPressed: () => _deleteGoal(context, ref),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Eliminar objetivo'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteGoal(BuildContext context, WidgetRef ref) async {
    final choice = await confirmGoalDeletion(context, goal);
    if (choice == GoalDeletionChoice.cancel || !context.mounted) return;
    final deleteRelatedRoutines = choice == GoalDeletionChoice.goalAndRoutines;
    try {
      await ref
          .read(goalsRepositoryProvider)
          .delete(goal.id, deleteRelatedRoutines: deleteRelatedRoutines);
      if (!context.mounted) return;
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

class _GoalsMessage extends StatelessWidget {
  const _GoalsMessage({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 44),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
