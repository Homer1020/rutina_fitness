import 'package:cloud_firestore/cloud_firestore.dart';

import '../../goals/domain/goal.dart';
import '../../goals/domain/goal_templates.dart';
import '../../routines/domain/routine.dart';
import '../domain/plan.dart';

abstract interface class TemplatePlanRepository {
  Future<TemplatePlanResult> createPlan({
    required GoalTemplate template,
    required String goalName,
    required DateTime startDate,
    required int weeks,
  });
}

class TemplatePlanResult {
  const TemplatePlanResult({
    required this.goal,
    required this.routines,
    required this.sessions,
  });

  final Goal goal;
  final List<Routine> routines;
  final List<PlanSession> sessions;
}

class FirestoreTemplatePlanRepository implements TemplatePlanRepository {
  FirestoreTemplatePlanRepository({required this.uid, required this.firestore});

  final String uid;
  final FirebaseFirestore firestore;

  CollectionReference<Map<String, dynamic>> get _goals =>
      firestore.collection('users').doc(uid).collection('goals');

  CollectionReference<Map<String, dynamic>> get _routines =>
      firestore.collection('users').doc(uid).collection('routines');

  CollectionReference<Map<String, dynamic>> get _sessions =>
      firestore.collection('users').doc(uid).collection('plans');

  @override
  Future<TemplatePlanResult> createPlan({
    required GoalTemplate template,
    required String goalName,
    required DateTime startDate,
    required int weeks,
  }) async {
    if (weeks < 1 || weeks > 12) {
      throw const TemplatePlanValidationException(
        'El plan debe durar entre 1 y 12 semanas.',
      );
    }
    if (template.workouts.length != template.weeklySessionsTarget ||
        template.workouts.isEmpty) {
      throw const TemplatePlanValidationException(
        'La plantilla no tiene una distribución semanal válida.',
      );
    }
    final weekdays = template.workouts.map((workout) => workout.weekday);
    if (weekdays.toSet().length != template.workouts.length ||
        weekdays.any(
          (weekday) => weekday < DateTime.monday || weekday > DateTime.sunday,
        )) {
      throw const TemplatePlanValidationException(
        'La plantilla contiene días de entrenamiento no válidos.',
      );
    }

    final firstDay = DateTime(startDate.year, startDate.month, startDate.day);
    final endDate = firstDay.add(Duration(days: weeks * 7 - 1));
    final goalReference = _goals.doc();
    final goal = Goal(
      id: goalReference.id,
      name: goalName.trim(),
      weeklySessionsTarget: template.weeklySessionsTarget,
      startDate: firstDay,
      endDate: endDate,
    );
    if (goal.validationError case final error?) {
      throw TemplatePlanValidationException(error);
    }

    final routines = <Routine>[];
    final routineReferences =
        <GoalTemplateWorkout, DocumentReference<Map<String, dynamic>>>{};
    for (final workout in template.workouts) {
      final routineReference = _routines.doc();
      final routine = Routine(
        id: routineReference.id,
        name: workout.name,
        goalId: goal.id,
        exercises: [
          for (var index = 0; index < workout.exercises.length; index++)
            workout.exercises[index].toRoutineExercise(index),
        ],
      );
      if (routine.validationError case final error?) {
        throw TemplatePlanValidationException(error);
      }
      routines.add(routine);
      routineReferences[workout] = routineReference;
    }

    final sessions = <PlanSession>[];
    for (var week = 0; week < weeks; week++) {
      for (final workout in template.workouts) {
        final daysUntilWorkout =
            (workout.weekday - firstDay.weekday + DateTime.daysPerWeek) %
            DateTime.daysPerWeek;
        final scheduledDate = firstDay.add(
          Duration(days: week * DateTime.daysPerWeek + daysUntilWorkout),
        );
        final session = PlanSession(
          id: _sessions.doc().id,
          routineId: routineReferences[workout]!.id,
          scheduledDate: scheduledDate,
          goalId: goal.id,
        );
        if (session.validationError case final error?) {
          throw TemplatePlanValidationException(error);
        }
        sessions.add(session);
      }
    }

    final batch = firestore.batch();
    batch.set(goalReference, {
      ...goal.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    for (var index = 0; index < routines.length; index++) {
      final routine = routines[index];
      batch.set(routineReferences[template.workouts[index]]!, {
        ...routine.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    for (final session in sessions) {
      batch.set(_sessions.doc(session.id), {
        ...session.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();

    return TemplatePlanResult(
      goal: goal,
      routines: List.unmodifiable(routines),
      sessions: List.unmodifiable(sessions),
    );
  }
}

class TemplatePlanValidationException implements Exception {
  const TemplatePlanValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}
