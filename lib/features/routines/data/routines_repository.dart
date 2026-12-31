import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/routine.dart';

abstract interface class RoutinesRepository {
  Stream<List<Routine>> watchRoutines();

  Future<Routine> save(Routine routine);

  Future<void> delete(String routineId);
}

class FirestoreRoutinesRepository implements RoutinesRepository {
  FirestoreRoutinesRepository({required this.uid, required this.firestore});

  final String uid;
  final FirebaseFirestore firestore;

  CollectionReference<Map<String, dynamic>> get _routines =>
      firestore.collection('users').doc(uid).collection('routines');

  @override
  Stream<List<Routine>> watchRoutines() => _routines
      .orderBy('name')
      .snapshots()
      .map(
        (snapshot) => snapshot.docs
            .map(
              (document) => Routine.fromDocument(document.id, document.data()),
            )
            .toList(),
      );

  @override
  Future<Routine> save(Routine routine) async {
    final validationError = routine.validationError;
    if (validationError != null) {
      throw RoutineValidationException(validationError);
    }

    final reference = routine.id.isEmpty
        ? _routines.doc()
        : _routines.doc(routine.id);
    final data = routine.toMap()..['updatedAt'] = FieldValue.serverTimestamp();
    if (routine.id.isEmpty) data['createdAt'] = FieldValue.serverTimestamp();
    await reference.set(data, SetOptions(merge: true));
    return Routine(
      id: reference.id,
      name: routine.name.trim(),
      goalId: routine.goalId,
      exercises: routine.exercises,
    );
  }

  @override
  Future<void> delete(String routineId) => _routines.doc(routineId).delete();
}
