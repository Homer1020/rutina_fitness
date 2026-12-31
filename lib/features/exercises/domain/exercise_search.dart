import 'exercise_summary.dart';

List<ExerciseSummary> filterExercises(
  Iterable<ExerciseSummary> exercises,
  String query,
) {
  final normalized = query.trim().toLowerCase();
  if (normalized.isEmpty) return List.unmodifiable(exercises);
  return List.unmodifiable(
    exercises.where((exercise) {
      final searchable = '${exercise.name} ${exercise.description ?? ''}'
          .toLowerCase();
      return searchable.contains(normalized);
    }),
  );
}
