import 'package:cloud_firestore/cloud_firestore.dart';

import '../../planner/domain/plan.dart';
import '../../routines/domain/routine.dart';

enum WorkoutPhase { work, rest, completed }

class WorkoutExerciseProgress {
  const WorkoutExerciseProgress({
    required this.exerciseId,
    required this.completedSets,
    required this.totalSets,
    this.completedAt,
  });

  final String exerciseId;
  final int completedSets;
  final int totalSets;
  final DateTime? completedAt;

  bool get isComplete => completedSets >= totalSets;

  Map<String, Object?> toMap() => {
    'exerciseId': exerciseId,
    'completedSets': completedSets,
    'totalSets': totalSets,
    'completedAt': completedAt == null
        ? null
        : Timestamp.fromDate(completedAt!),
  };

  factory WorkoutExerciseProgress.fromMap(Map<String, dynamic> data) =>
      WorkoutExerciseProgress(
        exerciseId: data['exerciseId'] is String
            ? data['exerciseId'] as String
            : '',
        completedSets: data['completedSets'] is num
            ? (data['completedSets'] as num).toInt()
            : 0,
        totalSets: data['totalSets'] is num
            ? (data['totalSets'] as num).toInt()
            : 0,
        completedAt: _readDate(data['completedAt']),
      );
}

class WorkoutSession {
  const WorkoutSession({
    required this.id,
    required this.routineId,
    required this.startedAt,
    required this.completedExercises,
    this.goalId,
    this.planSessionId,
    this.finishedAt,
    this.rating,
    this.comment,
  });

  final String id;
  final String routineId;
  final String? goalId;
  final String? planSessionId;
  final DateTime startedAt;
  final DateTime? finishedAt;
  final List<WorkoutExerciseProgress> completedExercises;
  final int? rating;
  final String? comment;

  bool get isFinished => finishedAt != null;

  factory WorkoutSession.fromDocument(String id, Map<String, dynamic> data) {
    final startedAt = _readDate(data['startedAt']);
    if (startedAt == null) {
      throw const FormatException(
        'La sesión no tiene una fecha de inicio válida.',
      );
    }
    final rawProgress = data['completedExercises'];
    return WorkoutSession(
      id: id,
      routineId: data['routineId'] is String ? data['routineId'] as String : '',
      goalId: data['goalId'] is String ? data['goalId'] as String : null,
      planSessionId: data['planSessionId'] is String
          ? data['planSessionId'] as String
          : null,
      startedAt: startedAt,
      finishedAt: _readDate(data['finishedAt']),
      completedExercises: List.unmodifiable(
        rawProgress is List
            ? rawProgress
                  .whereType<Map>()
                  .map(
                    (item) => WorkoutExerciseProgress.fromMap(
                      Map<String, dynamic>.from(item),
                    ),
                  )
                  .toList()
            : <WorkoutExerciseProgress>[],
      ),
      rating: data['rating'] is num ? (data['rating'] as num).toInt() : null,
      comment: data['comment'] is String ? data['comment'] as String : null,
    );
  }
}

class WorkoutLaunchData {
  const WorkoutLaunchData({this.planSession, required this.routine});

  final PlanSession? planSession;
  final Routine routine;
}

DateTime? _readDate(Object? value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value);
  return null;
}
