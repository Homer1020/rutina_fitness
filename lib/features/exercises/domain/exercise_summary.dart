class ExerciseSummary {
  const ExerciseSummary({
    required this.id,
    required this.name,
    this.description,
    this.steps = const [],
  });

  factory ExerciseSummary.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    if (id is! String ||
        id.trim().isEmpty ||
        name is! String ||
        name.trim().isEmpty) {
      throw const FormatException(
        'El ejercicio debe tener identificador y nombre.',
      );
    }
    return ExerciseSummary(
      id: id,
      name: name,
      description: json['description'] is String
          ? (json['description'] as String).trim()
          : null,
      steps: _readStrings(json['steps']),
    );
  }

  final String id;
  final String name;
  final String? description;
  final List<String> steps;

  static List<String> _readStrings(Object? value) {
    if (value is! List) return const [];
    return value
        .whereType<String>()
        .map((step) => step.trim())
        .where((step) => step.isNotEmpty)
        .toList();
  }
}
