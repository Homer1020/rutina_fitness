import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/workout_session.dart';

abstract interface class WorkoutsRepository {
  Stream<List<WorkoutSession>> watchHistory();

  String newSessionId();

  Future<WorkoutSession> start(WorkoutSession session);

  Future<void> saveProgress(
    String workoutId,
    List<WorkoutExerciseProgress> progress,
  );

  Future<void> finish({
    required String workoutId,
    required List<WorkoutExerciseProgress> progress,
    required DateTime finishedAt,
    required int rating,
    required String comment,
  });
}

class FirestoreWorkoutsRepository implements WorkoutsRepository {
  FirestoreWorkoutsRepository({required this.uid, required this.firestore});

  final String uid;
  final FirebaseFirestore firestore;

  CollectionReference<Map<String, dynamic>> get _workouts =>
      firestore.collection('users').doc(uid).collection('workouts');

  @override
  String newSessionId() => _workouts.doc().id;

  @override
  Stream<List<WorkoutSession>> watchHistory() => _workouts
      .orderBy('startedAt', descending: true)
      .limit(100)
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map(
              (document) =>
                  WorkoutSession.fromDocument(document.id, document.data()),
            )
            .toList(),
      );

  @override
  Future<WorkoutSession> start(WorkoutSession session) async {
    if (session.routineId.isEmpty || session.startedAt.year < 2000) {
      throw const WorkoutRepositoryException(
        'No se puede iniciar esta sesión.',
      );
    }
    final reference = session.id.isEmpty
        ? _workouts.doc()
        : _workouts.doc(session.id);
    await reference.set({
      'routineId': session.routineId,
      'goalId': session.goalId,
      'planSessionId': session.planSessionId,
      'startedAt': Timestamp.fromDate(session.startedAt),
      'finishedAt': null,
      'completedExercises': session.completedExercises
          .map((exercise) => exercise.toMap())
          .toList(),
      'rating': null,
      'comment': null,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return WorkoutSession(
      id: reference.id,
      routineId: session.routineId,
      goalId: session.goalId,
      planSessionId: session.planSessionId,
      startedAt: session.startedAt,
      completedExercises: session.completedExercises,
    );
  }

  @override
  Future<void> saveProgress(
    String workoutId,
    List<WorkoutExerciseProgress> progress,
  ) => _workouts.doc(workoutId).update({
    'completedExercises': progress.map((exercise) => exercise.toMap()).toList(),
    'updatedAt': FieldValue.serverTimestamp(),
  });

  @override
  Future<void> finish({
    required String workoutId,
    required List<WorkoutExerciseProgress> progress,
    required DateTime finishedAt,
    required int rating,
    required String comment,
  }) async {
    if (rating < 1 || rating > 5) {
      throw const WorkoutRepositoryException(
        'La calificación debe estar entre 1 y 5.',
      );
    }
    if (comment.trim().length > 1000) {
      throw const WorkoutRepositoryException(
        'El comentario no puede superar 1000 caracteres.',
      );
    }
    await _workouts.doc(workoutId).update({
      'finishedAt': Timestamp.fromDate(finishedAt),
      'completedExercises': progress
          .map((exercise) => exercise.toMap())
          .toList(),
      'rating': rating,
      'comment': comment.trim().isEmpty ? null : comment.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}

class WorkoutRepositoryException implements Exception {
  const WorkoutRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}
