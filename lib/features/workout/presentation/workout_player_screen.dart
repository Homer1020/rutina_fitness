import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../exercises/data/exercise_repository.dart';
import '../../exercises/domain/exercise_summary.dart';
import '../../exercises/exercise_providers.dart';
import '../../exercises/presentation/exercise_attribution.dart';
import '../../planner/planner_providers.dart';
import '../application/workout_engine.dart';
import '../data/workouts_repository.dart';
import '../domain/workout_session.dart';
import '../workout_providers.dart';

class WorkoutPlayerScreen extends ConsumerStatefulWidget {
  const WorkoutPlayerScreen({super.key, required this.launchData});

  final WorkoutLaunchData launchData;

  @override
  ConsumerState<WorkoutPlayerScreen> createState() =>
      _WorkoutPlayerScreenState();
}

class _WorkoutPlayerScreenState extends ConsumerState<WorkoutPlayerScreen> {
  late final WorkoutEngine _engine;
  final _commentController = TextEditingController();
  Timer? _timer;
  String? _workoutId;
  String? _errorMessage;
  int? _rating;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _engine = WorkoutEngine(widget.launchData.routine);
    WidgetsBinding.instance.addPostFrameCallback((_) => _startSession());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _commentController.dispose();
    super.dispose();
  }

  void _startSession() {
    if (_workoutId != null) return;
    try {
      final repository = ref.read(workoutsRepositoryProvider);
      final now = DateTime.now();
      final workoutId = repository.newSessionId();
      final session = WorkoutSession(
        id: workoutId,
        routineId: widget.launchData.routine.id,
        goalId: widget.launchData.routine.goalId,
        planSessionId: widget.launchData.planSession?.id,
        startedAt: now,
        completedExercises: _engine.progress,
      );
      _engine.start(now: now);
      setState(() {
        _workoutId = workoutId;
        _errorMessage = null;
      });
      _timer = Timer.periodic(
        const Duration(seconds: 1),
        (_) => _onTimerTick(),
      );
      unawaited(_persistNewSession(repository, session));
    } catch (error) {
      if (mounted) setState(() => _errorMessage = error.toString());
    }
  }

  Future<void> _persistNewSession(
    WorkoutsRepository repository,
    WorkoutSession session,
  ) async {
    try {
      await repository.start(session);
    } catch (error) {
      if (mounted) {
        setState(() => _errorMessage = 'No se pudo guardar el inicio: $error');
      }
    }
  }

  void _onTimerTick() {
    if (_engine.isCompleted) {
      _timer?.cancel();
      return;
    }
    final previousRevision = _engine.progressRevision;
    _engine.tick(now: DateTime.now());
    if (mounted) setState(() {});
    if (_engine.progressRevision != previousRevision) {
      unawaited(_saveProgress());
    }
    if (_engine.isCompleted) _timer?.cancel();
  }

  Future<void> _completeSet() async {
    try {
      _engine.completeCurrentSet(now: DateTime.now());
      if (mounted) setState(() => _errorMessage = null);
      if (_engine.isCompleted) _timer?.cancel();
      await _saveProgress();
    } catch (error) {
      if (mounted) setState(() => _errorMessage = error.toString());
    }
  }

  Future<void> _saveProgress() async {
    final workoutId = _workoutId;
    if (workoutId == null) return;
    try {
      await ref
          .read(workoutsRepositoryProvider)
          .saveProgress(workoutId, _engine.progress);
    } catch (error) {
      if (mounted) setState(() => _errorMessage = error.toString());
    }
  }

  void _skipRest() {
    _engine.skipRest(now: DateTime.now());
    setState(() {});
  }

  Future<void> _finishSession() async {
    final workoutId = _workoutId;
    if (workoutId == null) return;
    if (_rating == null) {
      setState(() => _errorMessage = 'Selecciona una calificación de 1 a 5.');
      return;
    }
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      final finishedAt = _engine.finishedAt ?? DateTime.now();
      await ref
          .read(workoutsRepositoryProvider)
          .finish(
            workoutId: workoutId,
            progress: _engine.progress,
            finishedAt: finishedAt,
            rating: _rating!,
            comment: _commentController.text,
          );
      final planSession = widget.launchData.planSession;
      if (planSession != null) {
        try {
          await ref
              .read(plannerRepositoryProvider)
              .markCompleted(planSession.id, finishedAt);
        } catch (error) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'El entrenamiento se guardó, pero el calendario no se actualizó: $error',
                ),
              ),
            );
          }
        }
      }
      if (mounted) context.go('/workouts/history');
    } catch (error) {
      if (mounted) setState(() => _errorMessage = error.toString());
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_workoutId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Entrenamiento')),
        body: Center(
          child: _errorMessage == null
              ? const CircularProgressIndicator()
              : Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_errorMessage!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _startSession,
                        child: const Text('Reintentar'),
                      ),
                    ],
                  ),
                ),
        ),
      );
    }

    if (_engine.isCompleted) {
      return Scaffold(
        appBar: AppBar(title: const Text('Sesión completada')),
        body: _WorkoutReview(
          rating: _rating,
          onRatingChanged: (rating) => setState(() {
            _rating = rating;
            _errorMessage = null;
          }),
          commentController: _commentController,
          errorMessage: _errorMessage,
          isSaving: _isSaving,
          onSave: _finishSession,
        ),
      );
    }

    final exercise = _engine.currentExercise;
    final catalog = ref.watch(exerciseCatalogProvider).asData?.value;
    final summaries = catalog?.catalog.exercises ?? const <ExerciseSummary>[];
    final matching = summaries.where((item) => item.id == exercise.exerciseId);
    final summary = matching.isEmpty ? null : matching.first;
    final detail = ref.watch(exerciseDetailsProvider(exercise.exerciseId));
    final details = detail.asData?.value.details;
    final title = details?.name ?? summary?.name ?? exercise.exerciseId;
    final instructions = details?.steps.isNotEmpty == true
        ? details!.steps
        : summary?.steps ?? const <String>[];
    final imagePath =
        details?.imagePaths['animation'] ??
        details?.imagePaths['card'] ??
        details?.imagePaths['thumb'];
    final imageUrl = ExerciseRepository.imageUrlFor(imagePath);

    return Scaffold(
      appBar: AppBar(title: const Text('Entrenamiento guiado')),
      body: _engine.phase == WorkoutPhase.rest
          ? _WorkoutRestPanel(
              exerciseName: title,
              remainingSeconds: _engine.remainingSeconds ?? 0,
              onSkip: _skipRest,
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                LinearProgressIndicator(value: _engine.completionFraction),
                const SizedBox(height: 12),
                Text(
                  'Ejercicio ${_engine.exerciseIndex + 1} de '
                  '${widget.launchData.routine.exercises.length}',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 4),
                Text(title, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 12),
                _WorkoutExerciseImage(imageUrl: imageUrl),
                if (details?.description != null) ...[
                  const SizedBox(height: 12),
                  Text(details!.description!),
                ],
                const SizedBox(height: 16),
                Text(
                  'Serie ${_engine.setNumber} de ${exercise.sets}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                if (exercise.durationSeconds == null)
                  Text(
                    '${exercise.repetitions} repeticiones',
                    style: Theme.of(context).textTheme.headlineMedium,
                  )
                else
                  _WorkoutTimerDisplay(
                    label: 'Tiempo de la serie',
                    remainingSeconds:
                        _engine.remainingSeconds ?? exercise.durationSeconds!,
                  ),
                if (instructions.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(
                    'Instrucciones',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  for (var index = 0; index < instructions.length; index++)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(child: Text('${index + 1}')),
                      title: Text(instructions[index]),
                    ),
                ],
                ExerciseAttribution(
                  imageAuthor: details?.imageAuthor,
                  imageLicense: details?.imageLicense,
                  originSource: details?.originSource,
                  originAuthor: details?.originAuthor,
                  originLicense: details?.originLicense,
                  originUrl: details?.originUrl,
                  translationAuthor: details?.translationAuthor,
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _errorMessage!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
      bottomNavigationBar:
          _engine.phase == WorkoutPhase.work && exercise.durationSeconds == null
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton.icon(
                  key: const Key('workout-complete-set'),
                  onPressed: _completeSet,
                  icon: const Icon(Icons.check),
                  label: const Text('Marcar serie completada'),
                ),
              ),
            )
          : null,
    );
  }
}

class _WorkoutRestPanel extends StatelessWidget {
  const _WorkoutRestPanel({
    required this.exerciseName,
    required this.remainingSeconds,
    required this.onSkip,
  });

  final String exerciseName;
  final int remainingSeconds;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.hourglass_bottom, size: 44),
            const SizedBox(height: 12),
            Text('Descanso', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            _WorkoutTimerDisplay(
              label: 'Siguiente: $exerciseName',
              remainingSeconds: remainingSeconds,
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              key: const Key('workout-skip-rest'),
              onPressed: onSkip,
              child: const Text('Saltar descanso'),
            ),
          ],
        ),
      ),
    );
  }
}

class _WorkoutTimerDisplay extends StatelessWidget {
  const _WorkoutTimerDisplay({
    required this.label,
    required this.remainingSeconds,
  });

  final String label;
  final int remainingSeconds;

  @override
  Widget build(BuildContext context) {
    final minutes = remainingSeconds ~/ 60;
    final seconds = remainingSeconds % 60;
    return Column(
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: 4),
        Text(
          '${minutes.toString().padLeft(2, '0')}:'
          '${seconds.toString().padLeft(2, '0')}',
          style: Theme.of(context).textTheme.displaySmall,
        ),
      ],
    );
  }
}

class _WorkoutExerciseImage extends ConsumerWidget {
  const _WorkoutExerciseImage({required this.imageUrl});

  final String? imageUrl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (imageUrl == null) {
      return const SizedBox(
        height: 220,
        child: Center(
          child: Icon(Icons.image_not_supported_outlined, size: 48),
        ),
      );
    }
    return ref
        .watch(exerciseImageProvider(imageUrl!))
        .when(
          loading: () => const SizedBox(
            height: 220,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, stackTrace) => const SizedBox(
            height: 220,
            child: Center(
              child: Icon(Icons.image_not_supported_outlined, size: 48),
            ),
          ),
          data: (bytes) => ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.memory(
              bytes,
              height: 240,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => const SizedBox(
                height: 220,
                child: Center(child: Icon(Icons.image_not_supported_outlined)),
              ),
            ),
          ),
        );
  }
}

class _WorkoutReview extends StatelessWidget {
  const _WorkoutReview({
    required this.rating,
    required this.onRatingChanged,
    required this.commentController,
    required this.errorMessage,
    required this.isSaving,
    required this.onSave,
  });

  final int? rating;
  final ValueChanged<int> onRatingChanged;
  final TextEditingController commentController;
  final String? errorMessage;
  final bool isSaving;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Icon(Icons.emoji_events_outlined, size: 56),
        const SizedBox(height: 12),
        Text(
          '¡Entrenamiento completado!',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 24),
        Text(
          '¿Cómo te fue?',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var value = 1; value <= 5; value++)
              IconButton(
                key: Key('workout-rating-$value'),
                tooltip: '$value de 5',
                onPressed: isSaving ? null : () => onRatingChanged(value),
                icon: Icon(
                  value <= (rating ?? 0) ? Icons.star : Icons.star_border,
                  color: Theme.of(context).colorScheme.tertiary,
                ),
              ),
          ],
        ),
        TextField(
          key: const Key('workout-comment'),
          controller: commentController,
          enabled: !isSaving,
          maxLength: 1000,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Comentario opcional',
            alignLabelWithHint: true,
          ),
        ),
        if (errorMessage != null) ...[
          const SizedBox(height: 8),
          Text(
            errorMessage!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        const SizedBox(height: 12),
        FilledButton(
          key: const Key('workout-save-rating'),
          onPressed: isSaving ? null : onSave,
          child: isSaving
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Guardar valoración'),
        ),
      ],
    );
  }
}
