import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/plan.dart';

abstract interface class PlannerRepository {
  Stream<Plan> watchPlan(PlanRange range);

  Future<PlanSession> schedule(PlanSession session);

  Future<void> markCompleted(String sessionId, DateTime completedAt);

  Future<void> delete(String sessionId);

  Future<int> deleteOrphanedSessions(PlanRange range, Set<String> routineIds);
}

class FirestorePlannerRepository implements PlannerRepository {
  FirestorePlannerRepository({required this.uid, required this.firestore});

  final String uid;
  final FirebaseFirestore firestore;

  CollectionReference<Map<String, dynamic>> get _sessions =>
      firestore.collection('users').doc(uid).collection('plans');

  @override
  Stream<Plan> watchPlan(PlanRange range) => _sessions
      .where(
        'scheduledDate',
        isGreaterThanOrEqualTo: Timestamp.fromDate(range.start),
      )
      .where('scheduledDate', isLessThan: Timestamp.fromDate(range.end))
      .orderBy('scheduledDate')
      .snapshots()
      .map(
        (snapshot) => Plan(
          range: range,
          sessions: snapshot.docs
              .map(
                (document) =>
                    PlanSession.fromDocument(document.id, document.data()),
              )
              .toList(),
        ),
      );

  @override
  Future<PlanSession> schedule(PlanSession session) async {
    final validationError = session.validationError;
    if (validationError != null) {
      throw PlanSessionValidationException(validationError);
    }
    final reference = session.id.isEmpty
        ? _sessions.doc()
        : _sessions.doc(session.id);
    final data = session.toMap()..['updatedAt'] = FieldValue.serverTimestamp();
    if (session.id.isEmpty) data['createdAt'] = FieldValue.serverTimestamp();
    await reference.set(data, SetOptions(merge: true));
    return PlanSession(
      id: reference.id,
      routineId: session.routineId,
      scheduledDate: session.scheduledDate,
      goalId: session.goalId,
      completedAt: session.completedAt,
    );
  }

  @override
  Future<void> markCompleted(String sessionId, DateTime completedAt) =>
      _sessions.doc(sessionId).update({
        'completedAt': Timestamp.fromDate(completedAt),
        'updatedAt': FieldValue.serverTimestamp(),
      });

  @override
  Future<void> delete(String sessionId) => _sessions.doc(sessionId).delete();

  @override
  Future<int> deleteOrphanedSessions(
    PlanRange range,
    Set<String> routineIds,
  ) async {
    final snapshot = await _sessions
        .where(
          'scheduledDate',
          isGreaterThanOrEqualTo: Timestamp.fromDate(range.start),
        )
        .where('scheduledDate', isLessThan: Timestamp.fromDate(range.end))
        .get();
    final orphanedSessions = snapshot.docs
        .where((document) => !routineIds.contains(document.data()['routineId']))
        .toList();
    for (var start = 0; start < orphanedSessions.length; start += 450) {
      final batch = firestore.batch();
      for (final session in orphanedSessions.skip(start).take(450)) {
        batch.delete(session.reference);
      }
      await batch.commit();
    }
    return orphanedSessions.length;
  }
}
