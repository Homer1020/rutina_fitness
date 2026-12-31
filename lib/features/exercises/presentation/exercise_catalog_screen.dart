import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../domain/exercise_summary.dart';
import '../domain/exercise_search.dart';
import '../exercise_providers.dart';
import 'exercise_attribution.dart';

class ExerciseCatalogScreen extends ConsumerStatefulWidget {
  const ExerciseCatalogScreen({super.key});

  @override
  ConsumerState<ExerciseCatalogScreen> createState() =>
      _ExerciseCatalogScreenState();
}

class _ExerciseCatalogScreenState extends ConsumerState<ExerciseCatalogScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final catalogState = ref.watch(exerciseCatalogProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Ejercicios')),
      body: catalogState.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => _CatalogError(
          message: error is Exception
              ? error.toString()
              : 'No se pudo cargar el catálogo.',
          onRetry: () => ref.invalidate(exerciseCatalogProvider),
        ),
        data: (result) {
          final exercises = filterExercises(result.catalog.exercises, _query);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  labelText: 'Buscar ejercicio',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Limpiar búsqueda',
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                          icon: const Icon(Icons.close),
                        ),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              if (result.isFromCache)
                const _InfoBanner(
                  icon: Icons.offline_pin_outlined,
                  message: 'Catálogo disponible desde la caché local.',
                ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  '${exercises.length} ${exercises.length == 1 ? 'ejercicio' : 'ejercicios'}',
                ),
              ),
              if (exercises.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: Text('No se encontraron ejercicios.')),
                )
              else
                ...exercises.map(
                  (exercise) => _ExerciseTile(exercise: exercise),
                ),
              const SizedBox(height: 16),
              const ExerciseAttribution(),
            ],
          );
        },
      ),
    );
  }
}

class _ExerciseTile extends StatelessWidget {
  const _ExerciseTile({required this.exercise});

  final ExerciseSummary exercise;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        key: Key('exercise-${exercise.id}'),
        leading: const CircleAvatar(child: Icon(Icons.fitness_center)),
        title: Text(exercise.name),
        subtitle: Text(
          exercise.description?.isNotEmpty == true
              ? exercise.description!
              : exercise.steps.isNotEmpty
              ? exercise.steps.first
              : 'Instrucciones no disponibles.',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push('/exercises/${exercise.id}'),
      ),
    );
  }
}

class _CatalogError extends StatelessWidget {
  const _CatalogError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 40),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
            const SizedBox(height: 16),
            const ExerciseAttribution(),
          ],
        ),
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon),
          const SizedBox(width: 8),
          Expanded(child: Text(message)),
        ],
      ),
    );
  }
}
