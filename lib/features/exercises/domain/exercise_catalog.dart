import 'exercise_summary.dart';

class ExerciseCatalog {
  const ExerciseCatalog({
    required this.version,
    required this.license,
    required this.language,
    required this.exercises,
    this.sourceUrl = '',
  });

  factory ExerciseCatalog.fromJson(Object? source) {
    if (source is! Map<String, dynamic> || source['exercises'] is! List) {
      throw const FormatException(
        'El archivo del catálogo no tiene el formato esperado.',
      );
    }

    final exercises = <ExerciseSummary>[];
    for (final item in source['exercises'] as List) {
      if (item is! Map) continue;
      try {
        exercises.add(
          ExerciseSummary.fromJson(Map<String, dynamic>.from(item)),
        );
      } on FormatException {
        continue;
      }
    }

    return ExerciseCatalog(
      version: source['version'] is String ? source['version'] as String : '',
      license: source['license'] is String ? source['license'] as String : '',
      language: source['language'] is String
          ? source['language'] as String
          : 'es',
      sourceUrl: source['url'] is String ? source['url'] as String : '',
      exercises: List.unmodifiable(exercises),
    );
  }

  final String version;
  final String license;
  final String language;
  final String sourceUrl;
  final List<ExerciseSummary> exercises;
}
