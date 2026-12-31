import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../goals/goals_providers.dart';
import '../../workout/domain/workout_session.dart';
import '../domain/routine.dart';
import '../routines_providers.dart';

class RoutinesScreen extends ConsumerWidget {
  const RoutinesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routinesState = ref.watch(routinesProvider);
    final goals = ref.watch(goalsProvider).asData?.value ?? const [];
    final goalNames = {for (final goal in goals) goal.id: goal.name};
    return Scaffold(
      appBar: AppBar(title: const Text('Mis rutinas')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/routines/new'),
        icon: const Icon(Icons.add),
        label: const Text('Nueva rutina'),
      ),
      body: routinesState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'No se pudieron cargar las rutinas: $error',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (routines) => routines.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Todavía no tienes rutinas. Crea una y añade ejercicios.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                itemCount: routines.length,
                itemBuilder: (context, index) => _RoutineCard(
                  routine: routines[index],
                  goalName: goalNames[routines[index].goalId],
                  onStart: () => context.push(
                    '/workout',
                    extra: WorkoutLaunchData(routine: routines[index]),
                  ),
                  onEdit: () => context.push(
                    '/routines/${routines[index].id}/edit',
                    extra: routines[index],
                  ),
                  onDelete: () => ref
                      .read(routinesRepositoryProvider)
                      .delete(routines[index].id),
                ),
              ),
      ),
    );
  }
}

class _RoutineCard extends StatelessWidget {
  const _RoutineCard({
    required this.routine,
    required this.onDelete,
    required this.onStart,
    required this.onEdit,
    this.goalName,
  });

  final Routine routine;
  final VoidCallback onDelete;
  final VoidCallback onStart;
  final VoidCallback onEdit;
  final String? goalName;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.fitness_center)),
            title: Text(routine.name),
            subtitle: Text(
              '${routine.exercises.length} ejercicios'
              '${goalName == null ? '' : '\nObjetivo: $goalName'}',
            ),
            isThreeLine: goalName != null,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  key: Key('routine-edit-${routine.id}'),
                  tooltip: 'Editar rutina',
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Eliminar rutina',
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                spacing: 8,
                children: [
                  OutlinedButton.icon(
                    key: Key('routine-edit-button-${routine.id}'),
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Editar'),
                  ),
                  FilledButton.tonalIcon(
                    key: Key('routine-start-${routine.id}'),
                    onPressed: onStart,
                    icon: const Icon(Icons.play_arrow),
                    label: const Text('Iniciar'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
