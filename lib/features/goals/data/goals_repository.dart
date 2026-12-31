import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/goal.dart';

abstract interface class GoalsRepository {
  Stream<List<Goal>> watchGoals();

  Future<Goal> save(Goal goal);

  Future<void> delete(String goalId, {bool deleteRelatedRoutines = false});
}

class FirestoreGoalsRepository implements GoalsRepository {
  FirestoreGoalsRepository({required this.uid, required this.firestore});

  final String uid;
  final FirebaseFirestore firestore;

  CollectionReference<Map<String, dynamic>> get _goals =>
      firestore.collection('users').doc(uid).collection('goals');

  @override
  Stream<List<Goal>> watchGoals() => _goals
      .orderBy('startDate', descending: true)
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map((document) => Goal.fromDocument(document.id, document.data()))
            .toList(),
      );

  @override
  Future<Goal> save(Goal goal) async {
    final validationError = goal.validationError;
    if (validationError != null) throw GoalValidationException(validationError);

    final reference = goal.id.isEmpty ? _goals.doc() : _goals.doc(goal.id);
    final data = goal.toMap()..['updatedAt'] = FieldValue.serverTimestamp();
    if (goal.id.isEmpty) data['createdAt'] = FieldValue.serverTimestamp();
    await reference.set(data, SetOptions(merge: true));
    return Goal(
      id: reference.id,
      name: goal.name.trim(),
      weeklySessionsTarget: goal.weeklySessionsTarget,
      startDate: goal.startDate,
      endDate: goal.endDate,
      status: goal.status,
    );
  }

  @override
  Future<void> delete(
    String goalId, {
    bool deleteRelatedRoutines = false,
  }) async {
    final goalReference = _goals.doc(goalId);
    if (!deleteRelatedRoutines) {
      await goalReference.delete();
      return;
    }

    final user = firestore.collection('users').doc(uid);
    final routines = await user
        .collection('routines')
        .where('goalId', isEqualTo: goalId)
        .get();
    final routineIds = routines.docs.map((routine) => routine.id).toList();
    final planReferences = <String, DocumentReference<Map<String, dynamic>>>{};
    final plans = user.collection('plans');

    final goalSessions = await plans.where('goalId', isEqualTo: goalId).get();
    for (final session in goalSessions.docs) {
      planReferences[session.reference.path] = session.reference;
    }
    for (var start = 0; start < routineIds.length; start += 30) {
      final routineIdChunk = routineIds.skip(start).take(30).toList();
      final routineSessions = await plans
          .where('routineId', whereIn: routineIdChunk)
          .get();
      for (final session in routineSessions.docs) {
        planReferences[session.reference.path] = session.reference;
      }
    }

    final references = <DocumentReference<Map<String, dynamic>>>[
      ...routines.docs.map((routine) => routine.reference),
      ...planReferences.values,
      goalReference,
    ];
    for (var start = 0; start < references.length; start += 450) {
      final batch = firestore.batch();
      for (final reference in references.skip(start).take(450)) {
        batch.delete(reference);
      }
      await batch.commit();
    }
  }
}
