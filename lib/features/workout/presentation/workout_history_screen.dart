import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/date_format.dart';
import '../../routines/domain/routine.dart';
import '../../routines/routines_providers.dart';
import '../domain/workout_session.dart';
import '../workout_providers.dart';

class WorkoutHistoryScreen extends ConsumerWidget {
  const WorkoutHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyState = ref.watch(workoutHistoryProvider);
    final routines =
        ref.watch(routinesProvider).asData?.value ?? const <Routine>[];
    final routineNames = {
      for (final routine in routines) routine.id: routine.name,
    };
    return Scaffold(
      appBar: AppBar(title: const Text('Historial de entrenamientos')),
      body: historyState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'No se pudo cargar el historial: $error',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (sessions) => sessions.isEmpty
            ? const Center(
                child: Text('Todavía no hay entrenamientos registrados.'),
              )
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: sessions.length,
                itemBuilder: (context, index) => _WorkoutHistoryCard(
                  session: sessions[index],
                  routineName: routineNames[sessions[index].routineId],
                ),
              ),
      ),
    );
  }
}

class _WorkoutHistoryCard extends StatelessWidget {
  const _WorkoutHistoryCard({required this.session, required this.routineName});

  final WorkoutSession session;
  final String? routineName;

  @override
  Widget build(BuildContext context) {
    final completed = session.completedExercises
        .where((exercise) => exercise.isComplete)
        .length;
    final status = session.isFinished
        ? 'Completado'
        : 'Entrenamiento iniciado, aún sin finalizar';
    return Card(
      child: ListTile(
        leading: Icon(
          session.isFinished ? Icons.task_alt : Icons.play_circle_outline,
        ),
        title: Text(routineName ?? 'Rutina no disponible'),
        subtitle: Text(
          '${formatDate(session.startedAt)} · $status\n'
          '$completed de ${session.completedExercises.length} ejercicios completados'
          '${session.rating == null ? '' : '\nCalificación: ${session.rating}/5'}'
          '${session.comment == null ? '' : '\n${session.comment}'}',
        ),
        isThreeLine: true,
      ),
    );
  }
}
