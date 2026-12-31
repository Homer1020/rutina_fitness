import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_providers.dart';
import 'data/routines_repository.dart';
import 'domain/routine.dart';

final routinesRepositoryProvider = Provider<RoutinesRepository>((ref) {
  final user = ref.watch(authStateProvider).asData?.value;
  if (user == null) throw StateError('Inicia sesión para ver tus rutinas.');
  return FirestoreRoutinesRepository(
    uid: user.id,
    firestore: FirebaseFirestore.instance,
  );
});

final routinesProvider = StreamProvider<List<Routine>>((ref) {
  return ref.watch(routinesRepositoryProvider).watchRoutines();
});
