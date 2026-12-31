import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_providers.dart';
import 'data/goals_repository.dart';
import 'domain/goal.dart';

final goalsRepositoryProvider = Provider<GoalsRepository>((ref) {
  final user = ref.watch(authStateProvider).asData?.value;
  if (user == null) throw StateError('Inicia sesión para ver tus objetivos.');
  return FirestoreGoalsRepository(
    uid: user.id,
    firestore: FirebaseFirestore.instance,
  );
});

final goalsProvider = StreamProvider<List<Goal>>((ref) {
  final authState = ref.watch(authStateProvider);
  if (authState.isLoading) return const Stream<List<Goal>>.empty();
  if (authState.hasError) {
    return Stream<List<Goal>>.error(authState.error!, authState.stackTrace!);
  }
  if (authState.value == null) {
    return Stream<List<Goal>>.error(
      StateError('Inicia sesión para ver tus objetivos.'),
    );
  }
  return ref.watch(goalsRepositoryProvider).watchGoals();
});
