import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../exercises/domain/exercise_summary.dart';
import '../../exercises/domain/exercise_search.dart';
import '../../exercises/exercise_providers.dart';
import '../../goals/domain/goal.dart';
import '../../goals/goals_providers.dart';
import '../domain/routine.dart';
import '../routines_providers.dart';

class RoutineBuilderScreen extends ConsumerStatefulWidget {
  const RoutineBuilderScreen({this.routine, super.key});

  final Routine? routine;

  @override
  ConsumerState<RoutineBuilderScreen> createState() =>
      _RoutineBuilderScreenState();
}

class _RoutineBuilderScreenState extends ConsumerState<RoutineBuilderScreen> {
  static const _saveTimeout = Duration(seconds: 8);
  final _nameController = TextEditingController();
  List<RoutineExercise> _exercises = [];
  String? _goalId;
  String? _errorMessage;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final routine = widget.routine;
    if (routine == null) return;
    _nameController.text = routine.name;
    _goalId = routine.goalId;
    _exercises = [...routine.exercises];
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _addExercise() async {
    try {
      final result = await ref.read(exerciseCatalogProvider.future);
      if (!mounted) return;
      final selectedExercise = await showModalBottomSheet<ExerciseSummary>(
        context: context,
        isScrollControlled: true,
        builder: (context) =>
            _ExercisePicker(exercises: result.catalog.exercises),
      );
      if (selectedExercise == null || !mounted) return;
      final exercise = await showDialog<RoutineExercise>(
        context: context,
        builder: (context) => _ExerciseConfigurationDialog(
          exerciseId: selectedExercise.id,
          order: _exercises.length,
        ),
      );
      if (exercise == null || !mounted) return;
      setState(() {
        _exercises = [..._exercises, exercise];
        _errorMessage = null;
      });
    } catch (error) {
      if (mounted) setState(() => _errorMessage = error.toString());
    }
  }

  void _reorder(int oldIndex, int newIndex) {
    final reordered = [..._exercises];
    final exercise = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, exercise);
    setState(() {
      _exercises = [
        for (var index = 0; index < reordered.length; index++)
          _withOrder(reordered[index], index),
      ];
    });
  }

  void _removeExercise(int index) {
    final remaining = [..._exercises]..removeAt(index);
    setState(() {
      _exercises = [
        for (var position = 0; position < remaining.length; position++)
          _withOrder(remaining[position], position),
      ];
    });
  }

  Future<void> _editExercise(int index) async {
    final existing = _exercises[index];
    final exercise = await showDialog<RoutineExercise>(
      context: context,
      builder: (context) => _ExerciseConfigurationDialog(
        exerciseId: existing.exerciseId,
        order: existing.order,
        initialExercise: existing,
      ),
    );
    if (exercise == null || !mounted) return;
    setState(() {
      _exercises[index] = exercise;
      _errorMessage = null;
    });
  }

  Future<void> _save() async {
    final routine = Routine(
      id: widget.routine?.id ?? '',
      name: _nameController.text,
      goalId: _goalId,
      exercises: _exercises,
    );
    if (routine.validationError case final error?) {
      setState(() => _errorMessage = error);
      return;
    }
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    var timedOut = false;
    final save = ref.read(routinesRepositoryProvider).save(routine);
    save.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {
        if (timedOut) {
          messenger.showSnackBar(
            SnackBar(content: Text('No se pudo sincronizar la rutina: $error')),
          );
        }
      },
    );
    try {
      await save.timeout(_saveTimeout);
      if (mounted) context.pop();
    } on TimeoutException {
      timedOut = true;
      if (mounted) {
        context.pop();
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'La rutina quedó guardada localmente. Se sincronizará con '
              'Firebase cuando la conexión esté disponible.',
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) setState(() => _errorMessage = error.toString());
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final goals = ref.watch(goalsProvider).asData?.value ?? const <Goal>[];
    final catalog = ref.watch(exerciseCatalogProvider).asData?.value;
    final exerciseNames = {
      for (final exercise
          in catalog?.catalog.exercises ?? const <ExerciseSummary>[])
        exercise.id: exercise.name,
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.routine == null ? 'Nueva rutina' : 'Editar rutina'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                children: [
                  TextField(
                    key: const Key('routine-name'),
                    controller: _nameController,
                    maxLength: 60,
                    decoration: const InputDecoration(
                      labelText: 'Nombre de la rutina',
                      hintText: 'Ej. Fuerza de tren superior',
                    ),
                  ),
                  DropdownButtonFormField<String?>(
                    key: const Key('routine-goal'),
                    initialValue: _goalId,
                    decoration: const InputDecoration(labelText: 'Objetivo'),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Sin objetivo'),
                      ),
                      for (final goal in goals)
                        DropdownMenuItem<String?>(
                          value: goal.id,
                          child: Text(goal.name),
                        ),
                    ],
                    onChanged: _isSaving
                        ? null
                        : (value) => setState(() => _goalId = value),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const Key('routine-add-exercise'),
                  onPressed: _isSaving ? null : _addExercise,
                  icon: const Icon(Icons.add),
                  label: const Text('Añadir ejercicio'),
                ),
              ),
            ),
            if (_errorMessage != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  _errorMessage!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            Expanded(
              child: _exercises.isEmpty
                  ? const Center(child: Text('Añade ejercicios a la rutina.'))
                  : ReorderableListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                      itemCount: _exercises.length,
                      onReorderItem: _reorder,
                      itemBuilder: (context, index) {
                        final exercise = _exercises[index];
                        return _RoutineExerciseTile(
                          key: Key(
                            'routine-exercise-${exercise.exerciseId}-${exercise.order}',
                          ),
                          exercise: exercise,
                          name:
                              exerciseNames[exercise.exerciseId] ??
                              exercise.exerciseId,
                          onEdit: () => _editExercise(index),
                          onRemove: () => _removeExercise(index),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            key: const Key('routine-save'),
            onPressed: _isSaving ? null : _save,
            child: _isSaving
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    widget.routine == null
                        ? 'Guardar rutina'
                        : 'Guardar cambios',
                  ),
          ),
        ),
      ),
    );
  }
}

class _RoutineExerciseTile extends StatelessWidget {
  const _RoutineExerciseTile({
    super.key,
    required this.exercise,
    required this.name,
    required this.onEdit,
    required this.onRemove,
  });

  final RoutineExercise exercise;
  final String name;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final target = exercise.durationSeconds == null
        ? '${exercise.repetitions} repeticiones'
        : '${exercise.durationSeconds} segundos';
    return Card(
      child: ListTile(
        leading: const Icon(Icons.drag_handle),
        title: Text(name),
        subtitle: Text(
          '${exercise.sets} series · $target · ${exercise.restSeconds}s de descanso',
        ),
        onTap: onEdit,
        trailing: IconButton(
          tooltip: 'Quitar ejercicio',
          onPressed: onRemove,
          icon: const Icon(Icons.delete_outline),
        ),
      ),
    );
  }
}

class _ExercisePicker extends StatefulWidget {
  const _ExercisePicker({required this.exercises});

  final List<ExerciseSummary> exercises;

  @override
  State<_ExercisePicker> createState() => _ExercisePickerState();
}

class _ExercisePickerState extends State<_ExercisePicker> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = filterExercises(widget.exercises, _query);
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.8,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _searchController,
                autofocus: true,
                onChanged: (value) => setState(() => _query = value),
                decoration: const InputDecoration(
                  labelText: 'Buscar ejercicio',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final exercise = filtered[index];
                  return ListTile(
                    key: Key('routine-picker-${exercise.id}'),
                    title: Text(exercise.name),
                    onTap: () => Navigator.pop(context, exercise),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExerciseConfigurationDialog extends StatefulWidget {
  const _ExerciseConfigurationDialog({
    required this.exerciseId,
    required this.order,
    this.initialExercise,
  });

  final String exerciseId;
  final int order;
  final RoutineExercise? initialExercise;

  @override
  State<_ExerciseConfigurationDialog> createState() =>
      _ExerciseConfigurationDialogState();
}

class _ExerciseConfigurationDialogState
    extends State<_ExerciseConfigurationDialog> {
  late final TextEditingController _setsController;
  late final TextEditingController _repetitionsController;
  late final TextEditingController _durationController;
  late final TextEditingController _restController;
  late bool _useDuration;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final exercise = widget.initialExercise;
    _setsController = TextEditingController(text: '${exercise?.sets ?? 3}');
    _repetitionsController = TextEditingController(
      text: '${exercise?.repetitions ?? 10}',
    );
    _durationController = TextEditingController(
      text: '${exercise?.durationSeconds ?? 30}',
    );
    _restController = TextEditingController(
      text: '${exercise?.restSeconds ?? 60}',
    );
    _useDuration = exercise?.durationSeconds != null;
  }

  @override
  void dispose() {
    _setsController.dispose();
    _repetitionsController.dispose();
    _durationController.dispose();
    _restController.dispose();
    super.dispose();
  }

  void _save() {
    final exercise = RoutineExercise(
      exerciseId: widget.exerciseId,
      order: widget.order,
      sets: int.tryParse(_setsController.text) ?? 0,
      repetitions: _useDuration
          ? null
          : int.tryParse(_repetitionsController.text),
      durationSeconds: _useDuration
          ? int.tryParse(_durationController.text)
          : null,
      restSeconds: int.tryParse(_restController.text) ?? -1,
    );
    final validationError = exercise.validationError;
    if (validationError != null) {
      setState(() => _errorMessage = validationError);
      return;
    }
    Navigator.pop(context, exercise);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.initialExercise == null
            ? 'Configurar ejercicio'
            : 'Editar ejercicio',
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('routine-sets'),
              controller: _setsController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Series'),
            ),
            const SizedBox(height: 12),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Repeticiones')),
                ButtonSegment(value: true, label: Text('Duración')),
              ],
              selected: {_useDuration},
              onSelectionChanged: (selection) {
                setState(() => _useDuration = selection.first);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              key: Key(
                _useDuration ? 'routine-duration' : 'routine-repetitions',
              ),
              controller: _useDuration
                  ? _durationController
                  : _repetitionsController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: _useDuration ? 'Segundos por serie' : 'Repeticiones',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('routine-rest'),
              controller: _restController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Descanso en segundos',
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const Key('routine-exercise-save'),
          onPressed: _save,
          child: const Text('Añadir'),
        ),
      ],
    );
  }
}

RoutineExercise _withOrder(RoutineExercise exercise, int order) =>
    RoutineExercise(
      exerciseId: exercise.exerciseId,
      order: order,
      sets: exercise.sets,
      repetitions: exercise.repetitions,
      durationSeconds: exercise.durationSeconds,
      restSeconds: exercise.restSeconds,
    );
