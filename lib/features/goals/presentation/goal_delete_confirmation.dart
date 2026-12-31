import 'package:flutter/material.dart';

import '../domain/goal.dart';

enum GoalDeletionChoice { cancel, goalOnly, goalAndRoutines }

Future<GoalDeletionChoice> confirmGoalDeletion(
  BuildContext context,
  Goal goal,
) async =>
    await showDialog<GoalDeletionChoice>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar objetivo?'),
        content: Text(
          'Se eliminará “${goal.name}”. ¿También quieres eliminar las rutinas '
          'relacionadas? Si las eliminas, sus sesiones programadas se quitarán '
          'del calendario. El historial de entrenamientos se conservará.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, GoalDeletionChoice.cancel),
            child: const Text('Cancelar'),
          ),
          OutlinedButton(
            key: const Key('delete-goal-only'),
            onPressed: () =>
                Navigator.pop(context, GoalDeletionChoice.goalOnly),
            child: const Text('Solo objetivo'),
          ),
          FilledButton(
            key: const Key('delete-goal-with-routines'),
            onPressed: () =>
                Navigator.pop(context, GoalDeletionChoice.goalAndRoutines),
            child: const Text('Objetivo y rutinas'),
          ),
        ],
      ),
    ) ??
    GoalDeletionChoice.cancel;
