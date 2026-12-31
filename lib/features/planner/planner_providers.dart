import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_providers.dart';
import 'data/template_plan_repository.dart';
import 'data/planner_repository.dart';
import 'domain/plan.dart';

final plannerRepositoryProvider = Provider<PlannerRepository>((ref) {
  final user = ref.watch(authStateProvider).asData?.value;
  if (user == null) throw StateError('Inicia sesión para ver tu calendario.');
  return FirestorePlannerRepository(
    uid: user.id,
    firestore: FirebaseFirestore.instance,
  );
});

final templatePlanRepositoryProvider = Provider<TemplatePlanRepository>((ref) {
  final user = ref.watch(authStateProvider).asData?.value;
  if (user == null) {
    throw StateError('Inicia sesión para crear un plan de entrenamiento.');
  }
  return FirestoreTemplatePlanRepository(
    uid: user.id,
    firestore: FirebaseFirestore.instance,
  );
});

final planProvider = StreamProvider.family<Plan, PlanRange>((ref, range) {
  return ref.watch(plannerRepositoryProvider).watchPlan(range);
});
