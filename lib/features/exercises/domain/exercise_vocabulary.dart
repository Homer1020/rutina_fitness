class ExerciseVocabulary {
  const ExerciseVocabulary({
    this.muscles = const {},
    this.equipment = const {},
  });

  factory ExerciseVocabulary.fromJson(Object? source) {
    if (source is! Map) return const ExerciseVocabulary();
    return ExerciseVocabulary(
      muscles: _readSpanishLabels(source['muscles']),
      equipment: _readSpanishLabels(source['equipment']),
    );
  }

  final Map<String, String> muscles;
  final Map<String, String> equipment;

  String muscleLabel(String id) => muscles[id] ?? _humanize(id);

  String equipmentLabel(String id) => equipment[id] ?? _humanize(id);

  static Map<String, String> _readSpanishLabels(Object? source) {
    if (source is! Map) return const {};
    return Map.unmodifiable({
      for (final entry in source.entries)
        if (entry.value is Map && (entry.value as Map)['es'] is String)
          entry.key.toString(): (entry.value as Map)['es'] as String,
    });
  }

  static String _humanize(String id) {
    final words = id.replaceAll('_', ' ').split(' ');
    return words
        .where((word) => word.isNotEmpty)
        .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
  }
}
