import '../../routines/domain/routine.dart';

class GoalTemplateExercise {
  const GoalTemplateExercise({
    required this.exerciseId,
    required this.name,
    this.sets = 3,
    this.repetitions = 10,
    this.durationSeconds,
    this.restSeconds = 60,
  });

  final String exerciseId;
  final String name;
  final int sets;
  final int? repetitions;
  final int? durationSeconds;
  final int restSeconds;

  RoutineExercise toRoutineExercise(int order) => RoutineExercise(
    exerciseId: exerciseId,
    order: order,
    sets: sets,
    repetitions: repetitions,
    durationSeconds: durationSeconds,
    restSeconds: restSeconds,
  );
}

class GoalTemplateWorkout {
  const GoalTemplateWorkout({
    required this.name,
    required this.weekday,
    required this.exercises,
  });

  final String name;
  final int weekday;
  final List<GoalTemplateExercise> exercises;

  String get weekdayName => switch (weekday) {
    DateTime.monday => 'Lunes',
    DateTime.tuesday => 'Martes',
    DateTime.wednesday => 'Miércoles',
    DateTime.thursday => 'Jueves',
    DateTime.friday => 'Viernes',
    DateTime.saturday => 'Sábado',
    DateTime.sunday => 'Domingo',
    _ => 'Día de entrenamiento',
  };
}

class GoalTemplate {
  const GoalTemplate({
    required this.id,
    required this.name,
    required this.description,
    required this.weeklySessionsTarget,
    required this.workouts,
  });

  final String id;
  final String name;
  final String description;
  final int weeklySessionsTarget;
  final List<GoalTemplateWorkout> workouts;
}

const _squat = GoalTemplateExercise(
  exerciseId: 'wger-1951',
  name: 'Sentadilla lenta',
);
const _pushUp = GoalTemplateExercise(
  exerciseId: 'everkinetic-340',
  name: 'Flexiones',
);
const _row = GoalTemplateExercise(
  exerciseId: 'everkinetic-371',
  name: 'Remo con el peso corporal',
);
const _walkingLunge = GoalTemplateExercise(
  exerciseId: 'everkinetic-480',
  name: 'Zancadas caminando',
);
const _bridge = GoalTemplateExercise(
  exerciseId: 'wger-265',
  name: 'Puente de glúteos',
);
const _plank = GoalTemplateExercise(
  exerciseId: 'wger-458',
  name: 'Plancha de antebrazo',
  repetitions: null,
  durationSeconds: 30,
);
const _abs = GoalTemplateExercise(exerciseId: 'wger-167', name: 'Abdominales');
const _quadrupedRaise = GoalTemplateExercise(
  exerciseId: 'wger-957',
  name: 'Elevación de brazo y pierna en cuadrupedia',
);
const _benchPress = GoalTemplateExercise(
  exerciseId: 'wger-73',
  name: 'Press de banca',
);
const _bicepCurl = GoalTemplateExercise(
  exerciseId: 'wger-92',
  name: 'Curl de bíceps con mancuerna',
);
const _lateralRaise = GoalTemplateExercise(
  exerciseId: 'wger-348',
  name: 'Elevación lateral con mancuernas',
);
const _tricepsExtension = GoalTemplateExercise(
  exerciseId: 'wger-803',
  name: 'Extensión de tríceps a una mano en polea',
);
const _deadlift = GoalTemplateExercise(
  exerciseId: 'wger-184',
  name: 'Peso muerto convencional',
);

const goalTemplates = [
  GoalTemplate(
    id: 'start-gently',
    name: 'Empezar con calma',
    description: 'Dos sesiones de cuerpo completo con descanso entre ellas.',
    weeklySessionsTarget: 2,
    workouts: [
      GoalTemplateWorkout(
        name: 'Cuerpo completo A',
        weekday: DateTime.tuesday,
        exercises: [_squat, _pushUp, _row, _plank],
      ),
      GoalTemplateWorkout(
        name: 'Cuerpo completo B',
        weekday: DateTime.friday,
        exercises: [_walkingLunge, _bridge, _quadrupedRaise, _abs],
      ),
    ],
  ),
  GoalTemplate(
    id: 'build-consistency',
    name: 'Crear constancia',
    description: 'Alterna tren superior, piernas y cuerpo completo.',
    weeklySessionsTarget: 3,
    workouts: [
      GoalTemplateWorkout(
        name: 'Tren superior',
        weekday: DateTime.monday,
        exercises: [_pushUp, _row, _bicepCurl, _plank],
      ),
      GoalTemplateWorkout(
        name: 'Piernas y glúteos',
        weekday: DateTime.wednesday,
        exercises: [_squat, _walkingLunge, _bridge, _plank],
      ),
      GoalTemplateWorkout(
        name: 'Cuerpo completo',
        weekday: DateTime.friday,
        exercises: [_pushUp, _row, _bridge, _abs],
      ),
    ],
  ),
  GoalTemplate(
    id: 'four-sessions',
    name: '4 sesiones por semana',
    description: 'Divide el trabajo entre tren superior y piernas.',
    weeklySessionsTarget: 4,
    workouts: [
      GoalTemplateWorkout(
        name: 'Tren superior A',
        weekday: DateTime.monday,
        exercises: [_benchPress, _row, _bicepCurl, _plank],
      ),
      GoalTemplateWorkout(
        name: 'Piernas A',
        weekday: DateTime.tuesday,
        exercises: [_squat, _walkingLunge, _bridge, _abs],
      ),
      GoalTemplateWorkout(
        name: 'Tren superior B',
        weekday: DateTime.thursday,
        exercises: [_pushUp, _lateralRaise, _tricepsExtension, _row],
      ),
      GoalTemplateWorkout(
        name: 'Piernas y core',
        weekday: DateTime.friday,
        exercises: [_squat, _walkingLunge, _bridge, _plank],
      ),
    ],
  ),
  GoalTemplate(
    id: 'five-sessions',
    name: '5 sesiones por semana',
    description: 'Una división semanal de empuje, tirón, piernas y core.',
    weeklySessionsTarget: 5,
    workouts: [
      GoalTemplateWorkout(
        name: 'Pecho y tríceps',
        weekday: DateTime.monday,
        exercises: [_benchPress, _pushUp, _tricepsExtension, _plank],
      ),
      GoalTemplateWorkout(
        name: 'Espalda y bíceps',
        weekday: DateTime.tuesday,
        exercises: [_row, _deadlift, _bicepCurl, _quadrupedRaise],
      ),
      GoalTemplateWorkout(
        name: 'Piernas y glúteos',
        weekday: DateTime.wednesday,
        exercises: [_squat, _walkingLunge, _bridge, _plank],
      ),
      GoalTemplateWorkout(
        name: 'Hombros y core',
        weekday: DateTime.thursday,
        exercises: [_lateralRaise, _plank, _abs, _quadrupedRaise],
      ),
      GoalTemplateWorkout(
        name: 'Cuerpo completo',
        weekday: DateTime.friday,
        exercises: [_pushUp, _row, _bridge, _abs],
      ),
    ],
  ),
];
