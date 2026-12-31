class RoutineExercise {
  const RoutineExercise({
    required this.exerciseId,
    required this.order,
    required this.sets,
    required this.restSeconds,
    this.repetitions,
    this.durationSeconds,
  });

  final String exerciseId;
  final int order;
  final int sets;
  final int? repetitions;
  final int? durationSeconds;
  final int restSeconds;

  String? get validationError {
    if (!RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(exerciseId)) {
      return 'Selecciona un ejercicio válido.';
    }
    if (order < 0 || sets < 1 || sets > 99) {
      return 'Las series o el orden del ejercicio no son válidos.';
    }
    final hasRepetitions = repetitions != null;
    final hasDuration = durationSeconds != null;
    if (hasRepetitions == hasDuration) {
      return 'Configura repeticiones o duración, pero no ambas.';
    }
    if (repetitions != null && (repetitions! < 1 || repetitions! > 999)) {
      return 'Las repeticiones deben estar entre 1 y 999.';
    }
    if (durationSeconds != null &&
        (durationSeconds! < 1 || durationSeconds! > 7200)) {
      return 'La duración debe estar entre 1 y 7200 segundos.';
    }
    if (restSeconds < 0 || restSeconds > 900) {
      return 'El descanso debe estar entre 0 y 900 segundos.';
    }
    return null;
  }

  Map<String, Object?> toMap() => {
    'exerciseId': exerciseId,
    'order': order,
    'sets': sets,
    'repetitions': repetitions,
    'durationSeconds': durationSeconds,
    'restSeconds': restSeconds,
  };

  factory RoutineExercise.fromMap(Map<String, dynamic> data) => RoutineExercise(
    exerciseId: data['exerciseId'] is String
        ? data['exerciseId'] as String
        : '',
    order: data['order'] is num ? (data['order'] as num).toInt() : -1,
    sets: data['sets'] is num ? (data['sets'] as num).toInt() : 0,
    repetitions: data['repetitions'] is num
        ? (data['repetitions'] as num).toInt()
        : null,
    durationSeconds: data['durationSeconds'] is num
        ? (data['durationSeconds'] as num).toInt()
        : null,
    restSeconds: data['restSeconds'] is num
        ? (data['restSeconds'] as num).toInt()
        : 0,
  );
}

class Routine {
  Routine({
    required this.id,
    required this.name,
    required List<RoutineExercise> exercises,
    this.goalId,
  }) : exercises = List.unmodifiable(
         [...exercises]
           ..sort((first, second) => first.order.compareTo(second.order)),
       );

  final String id;
  final String name;
  final String? goalId;
  final List<RoutineExercise> exercises;

  String? get validationError {
    if (name.trim().length < 3 || name.trim().length > 60) {
      return 'La rutina debe tener entre 3 y 60 caracteres.';
    }
    if (exercises.isEmpty) return 'Añade al menos un ejercicio a la rutina.';
    if (exercises.length > 50) {
      return 'Una rutina no puede superar 50 ejercicios.';
    }
    final orders = exercises.map((exercise) => exercise.order).toSet();
    if (orders.length != exercises.length) {
      return 'Cada ejercicio debe tener una posición distinta.';
    }
    for (final exercise in exercises) {
      if (exercise.validationError != null) return exercise.validationError;
    }
    return null;
  }

  Map<String, Object?> toMap() => {
    'name': name.trim(),
    'goalId': goalId,
    'exercises': exercises.map((exercise) => exercise.toMap()).toList(),
  };

  factory Routine.fromDocument(String id, Map<String, dynamic> data) {
    final rawExercises = data['exercises'];
    final exercises = rawExercises is List
        ? rawExercises
              .whereType<Map>()
              .map(
                (exercise) => RoutineExercise.fromMap(
                  Map<String, dynamic>.from(exercise),
                ),
              )
              .toList()
        : <RoutineExercise>[];
    return Routine(
      id: id,
      name: data['name'] is String ? data['name'] as String : '',
      goalId: data['goalId'] is String ? data['goalId'] as String : null,
      exercises: exercises,
    );
  }
}

class RoutineValidationException implements Exception {
  const RoutineValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}
