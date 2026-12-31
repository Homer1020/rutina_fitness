class ExerciseDetails {
  const ExerciseDetails({
    required this.id,
    this.name,
    this.description,
    this.steps = const [],
    this.primaryMuscles = const [],
    this.secondaryMuscles = const [],
    this.equipment = const [],
    this.imagePaths = const {},
    this.imageAuthor,
    this.imageLicense,
    this.originSource,
    this.originAuthor,
    this.originLicense,
    this.originUrl,
    this.translationAuthor,
  });

  factory ExerciseDetails.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    if (id is! String || id.trim().isEmpty) {
      throw const FormatException(
        'La ficha no contiene un identificador válido.',
      );
    }
    final muscles = _asMap(json['muscles']);
    final images = _asMap(json['images']);
    final imageCredit = _asMap(images['credit']);
    final origin = _asMap(json['origin']);
    final provenance = _asMap(json['provenance']);
    final nameCredit = _asMap(_asMap(provenance['name'])['es']);
    final stepsCredit = _asMap(_asMap(provenance['steps'])['es']);
    return ExerciseDetails(
      id: id,
      name: _localizedText(json['name']),
      description: _localizedText(json['description']),
      steps: _localizedList(json['steps']),
      primaryMuscles: _stringList(muscles['primary']),
      secondaryMuscles: _stringList(muscles['secondary']),
      equipment: _stringList(json['equipment']),
      imagePaths: {
        for (final entry in images.entries)
          if (entry.value is String && _isSafeImagePath(entry.value as String))
            entry.key: entry.value as String,
      },
      imageAuthor: imageCredit['author'] is String
          ? imageCredit['author'] as String
          : null,
      imageLicense: imageCredit['license'] is String
          ? imageCredit['license'] as String
          : null,
      originSource: origin['source'] is String
          ? origin['source'] as String
          : null,
      originAuthor: origin['author'] is String
          ? origin['author'] as String
          : null,
      originLicense: origin['license'] is String
          ? origin['license'] as String
          : null,
      originUrl: origin['url'] is String ? origin['url'] as String : null,
      translationAuthor: nameCredit['author'] is String
          ? nameCredit['author'] as String
          : stepsCredit['author'] is String
          ? stepsCredit['author'] as String
          : null,
    );
  }

  final String id;
  final String? name;
  final String? description;
  final List<String> steps;
  final List<String> primaryMuscles;
  final List<String> secondaryMuscles;
  final List<String> equipment;
  final Map<String, String> imagePaths;
  final String? imageAuthor;
  final String? imageLicense;
  final String? originSource;
  final String? originAuthor;
  final String? originLicense;
  final String? originUrl;
  final String? translationAuthor;

  static Map<String, dynamic> _asMap(Object? value) =>
      value is Map ? Map<String, dynamic>.from(value) : const {};

  static String? _localizedText(Object? value) {
    if (value is String) return value.trim().isEmpty ? null : value.trim();
    final translations = _asMap(value);
    final spanish = translations['es'];
    return spanish is String && spanish.trim().isNotEmpty
        ? spanish.trim()
        : null;
  }

  static List<String> _localizedList(Object? value) {
    if (value is Map) value = _asMap(value)['es'];
    return _stringList(value);
  }

  static List<String> _stringList(Object? value) {
    if (value is String) {
      final item = value.trim();
      return item.isEmpty ? const [] : [item];
    }
    if (value is! List) return const [];
    return List.unmodifiable(
      value
          .whereType<String>()
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty),
    );
  }

  static bool _isSafeImagePath(String path) =>
      path.startsWith('images/') &&
      !path.startsWith('/') &&
      !path.split('/').contains('..');
}
