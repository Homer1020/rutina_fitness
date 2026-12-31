import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/exercise_summary.dart';
import '../domain/exercise_vocabulary.dart';
import '../exercise_providers.dart';
import '../data/exercise_repository.dart';
import 'exercise_attribution.dart';

class ExerciseDetailScreen extends ConsumerWidget {
  const ExerciseDetailScreen({super.key, required this.exerciseId});

  final String exerciseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogState = ref.watch(exerciseCatalogProvider);
    return catalogState.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, stackTrace) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(error.toString())),
      ),
      data: (catalogResult) {
        final matching = catalogResult.catalog.exercises.where(
          (exercise) => exercise.id == exerciseId,
        );
        if (matching.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('Ejercicio')),
            body: const Center(child: Text('No se encontró este ejercicio.')),
          );
        }
        final summary = matching.first;
        final detailState = ref.watch(exerciseDetailsProvider(exerciseId));
        return detailState.when(
          loading: () => _ExerciseDetailContent(
            summary: summary,
            vocabulary: catalogResult.vocabulary,
            isLoading: true,
          ),
          error: (error, stackTrace) => _ExerciseDetailContent(
            summary: summary,
            vocabulary: catalogResult.vocabulary,
            detailsError: error.toString(),
          ),
          data: (result) => _ExerciseDetailContent(
            summary: summary,
            detailsResult: result,
            vocabulary: catalogResult.vocabulary,
          ),
        );
      },
    );
  }
}

class _ExerciseDetailContent extends StatelessWidget {
  const _ExerciseDetailContent({
    required this.summary,
    required this.vocabulary,
    this.detailsResult,
    this.detailsError,
    this.isLoading = false,
  });

  final ExerciseSummary summary;
  final ExerciseVocabulary vocabulary;
  final ExerciseDetailsResult? detailsResult;
  final String? detailsError;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final details = detailsResult?.details;
    final title = details?.name ?? summary.name;
    final description = details?.description ?? summary.description;
    final steps = details?.steps.isNotEmpty == true
        ? details!.steps
        : summary.steps;
    final imagePath =
        details?.imagePaths['animation'] ??
        details?.imagePaths['card'] ??
        details?.imagePaths['thumb'];
    final imageUrl = ExerciseRepository.imageUrlFor(imagePath);
    final muscleIds = <String>{
      ...?details?.primaryMuscles,
      ...?details?.secondaryMuscles,
    };

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (isLoading)
            const LinearProgressIndicator()
          else if (detailsResult?.isFromCache == true)
            const _DetailsBanner(message: 'Ficha disponible en caché local.'),
          const SizedBox(height: 12),
          _ExerciseImage(imageUrl: imageUrl),
          if (description != null) ...[
            const SizedBox(height: 16),
            Text(description, style: Theme.of(context).textTheme.bodyLarge),
          ],
          if (detailsError != null) ...[
            const SizedBox(height: 16),
            _DetailsBanner(
              message:
                  'No se pudieron cargar los datos visuales: $detailsError',
            ),
          ],
          if (details?.equipment.isNotEmpty == true) ...[
            const SizedBox(height: 20),
            Text('Equipo', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: details!.equipment
                  .map((id) => Chip(label: Text(vocabulary.equipmentLabel(id))))
                  .toList(),
            ),
          ],
          if (muscleIds.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('Músculos', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: muscleIds
                  .map((id) => Chip(label: Text(vocabulary.muscleLabel(id))))
                  .toList(),
            ),
          ],
          const SizedBox(height: 20),
          Text('Instrucciones', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          if (steps.isEmpty)
            const Text('No hay instrucciones disponibles para este ejercicio.')
          else
            ...steps.asMap().entries.map(
              (entry) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(child: Text('${entry.key + 1}')),
                title: Text(entry.value),
              ),
            ),
          const SizedBox(height: 16),
          ExerciseAttribution(
            imageAuthor: details?.imageAuthor,
            imageLicense: details?.imageLicense,
            originSource: details?.originSource,
            originAuthor: details?.originAuthor,
            originLicense: details?.originLicense,
            originUrl: details?.originUrl,
            translationAuthor: details?.translationAuthor,
          ),
        ],
      ),
    );
  }
}

class _ExerciseImage extends ConsumerWidget {
  const _ExerciseImage({required this.imageUrl});

  final String? imageUrl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final placeholder = Container(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: const Icon(Icons.image_not_supported_outlined, size: 48),
    );
    if (imageUrl == null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(height: 240, child: placeholder),
      );
    }
    return ref
        .watch(exerciseImageProvider(imageUrl!))
        .when(
          loading: () => const SizedBox(
            height: 300,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (error, stackTrace) => ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(height: 240, child: placeholder),
          ),
          data: (bytes) => ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.memory(
              bytes,
              height: 300,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) =>
                  SizedBox(height: 240, child: placeholder),
            ),
          ),
        );
  }
}

class _DetailsBanner extends StatelessWidget {
  const _DetailsBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(message),
    );
  }
}
