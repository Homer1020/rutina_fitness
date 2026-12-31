import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_providers.dart';
import 'data/workouts_repository.dart';
import 'domain/workout_session.dart';

final workoutsRepositoryProvider = Provider<WorkoutsRepository>((ref) {
  final user = ref.watch(authStateProvider).asData?.value;
  if (user == null) {
    throw StateError('Inicia sesión para ver tus entrenamientos.');
  }
  return FirestoreWorkoutsRepository(
    uid: user.id,
    firestore: FirebaseFirestore.instance,
  );
});

final workoutHistoryProvider = StreamProvider<List<WorkoutSession>>((ref) {
  return ref.watch(workoutsRepositoryProvider).watchHistory();
});
