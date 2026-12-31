import '../../routines/domain/routine.dart';
import '../domain/workout_session.dart';

class WorkoutEngine {
  WorkoutEngine(this.routine)
    : _completedSets = List.filled(routine.exercises.length, 0),
      _exerciseCompletedAt = List<DateTime?>.filled(
        routine.exercises.length,
        null,
      );

  final Routine routine;
  final List<int> _completedSets;
  final List<DateTime?> _exerciseCompletedAt;
  int _exerciseIndex = 0;
  int _setIndex = 0;
  int _progressRevision = 0;
  DateTime? _deadline;
  DateTime? _now;
  DateTime? startedAt;
  DateTime? finishedAt;
  WorkoutPhase phase = WorkoutPhase.work;
  bool _started = false;

  int get exerciseIndex => _exerciseIndex;

  int get setIndex => _setIndex;

  int get setNumber => _setIndex + 1;

  int get progressRevision => _progressRevision;

  bool get isStarted => _started;

  bool get isCompleted => phase == WorkoutPhase.completed;

  RoutineExercise get currentExercise => routine.exercises[_exerciseIndex];

  int? get remainingSeconds {
    final deadline = _deadline;
    final now = _now;
    if (deadline == null || now == null) return null;
    final remaining = deadline.difference(now).inMilliseconds;
    return remaining <= 0 ? 0 : (remaining + 999) ~/ 1000;
  }

  double get completionFraction {
    final total = routine.exercises.fold<int>(
      0,
      (sum, exercise) => sum + exercise.sets,
    );
    if (total == 0) return 0;
    return _completedSets.fold<int>(0, (sum, count) => sum + count) / total;
  }

  List<WorkoutExerciseProgress> get progress => List.unmodifiable([
    for (var index = 0; index < routine.exercises.length; index++)
      WorkoutExerciseProgress(
        exerciseId: routine.exercises[index].exerciseId,
        completedSets: _completedSets[index],
        totalSets: routine.exercises[index].sets,
        completedAt: _exerciseCompletedAt[index],
      ),
  ]);

  void start({required DateTime now}) {
    if (_started) throw StateError('El entrenamiento ya comenzó.');
    if (routine.validationError != null) {
      throw StateError(routine.validationError!);
    }
    _started = true;
    startedAt = now;
    _beginWork(now);
  }

  bool tick({required DateTime now}) {
    _now = now;
    if (!_started || _deadline == null || now.isBefore(_deadline!)) {
      return false;
    }
    if (phase == WorkoutPhase.rest) {
      _deadline = null;
      phase = WorkoutPhase.work;
      _beginTimedSet(now);
      return true;
    }
    if (phase == WorkoutPhase.work && currentExercise.durationSeconds != null) {
      _completeSet(now);
      return true;
    }
    return false;
  }

  void completeCurrentSet({required DateTime now}) {
    if (!_started || phase != WorkoutPhase.work) {
      throw StateError('No hay una serie activa para completar.');
    }
    if (currentExercise.durationSeconds != null) {
      throw StateError('La serie temporizada termina al llegar a cero.');
    }
    _completeSet(now);
  }

  void skipRest({required DateTime now}) {
    if (phase != WorkoutPhase.rest) {
      throw StateError('No hay un descanso activo.');
    }
    _deadline = null;
    phase = WorkoutPhase.work;
    _beginTimedSet(now);
  }

  void _completeSet(DateTime now) {
    _deadline = null;
    final restSeconds = currentExercise.restSeconds;
    _completedSets[_exerciseIndex]++;
    _progressRevision++;
    final finishedExercise =
        _completedSets[_exerciseIndex] >= currentExercise.sets;
    if (finishedExercise) _exerciseCompletedAt[_exerciseIndex] = now;

    final isLastExercise = _exerciseIndex == routine.exercises.length - 1;
    if (finishedExercise && isLastExercise) {
      phase = WorkoutPhase.completed;
      finishedAt = now;
      return;
    }
    if (finishedExercise) {
      _exerciseIndex++;
      _setIndex = 0;
    } else {
      _setIndex++;
    }

    if (restSeconds > 0) {
      phase = WorkoutPhase.rest;
      _deadline = now.add(Duration(seconds: restSeconds));
      _now = now;
    } else {
      phase = WorkoutPhase.work;
      _beginTimedSet(now);
    }
  }

  void _beginWork(DateTime now) {
    phase = WorkoutPhase.work;
    _beginTimedSet(now);
  }

  void _beginTimedSet(DateTime now) {
    _now = now;
    final duration = currentExercise.durationSeconds;
    _deadline = duration == null ? null : now.add(Duration(seconds: duration));
  }
}
