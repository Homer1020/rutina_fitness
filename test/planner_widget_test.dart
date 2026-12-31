import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rutina_fitness/app/rutina_fitness_app.dart';
import 'package:rutina_fitness/features/auth/auth_providers.dart';
import 'package:rutina_fitness/features/auth/data/auth_repository.dart';
import 'package:rutina_fitness/features/auth/domain/app_user.dart';
import 'package:rutina_fitness/features/exercises/data/exercise_repository.dart';
import 'package:rutina_fitness/features/exercises/domain/exercise_catalog.dart';
import 'package:rutina_fitness/features/exercises/domain/exercise_summary.dart';
import 'package:rutina_fitness/features/exercises/domain/exercise_vocabulary.dart';
import 'package:rutina_fitness/features/exercises/exercise_providers.dart';
import 'package:rutina_fitness/features/goals/data/goals_repository.dart';
import 'package:rutina_fitness/features/goals/domain/goal.dart';
import 'package:rutina_fitness/features/goals/goals_providers.dart';
import 'package:rutina_fitness/features/planner/data/planner_repository.dart';
import 'package:rutina_fitness/features/planner/domain/plan.dart';
import 'package:rutina_fitness/features/planner/planner_providers.dart';
import 'package:rutina_fitness/features/routines/data/routines_repository.dart';
import 'package:rutina_fitness/features/routines/domain/routine.dart';
import 'package:rutina_fitness/features/routines/routines_providers.dart';

void main() {
  testWidgets('schedules a routine and shows it in both calendar views', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final firestore = FakeFirebaseFirestore();
    final goalsRepository = FirestoreGoalsRepository(
      uid: 'test-user',
      firestore: firestore,
    );
    final routinesRepository = FirestoreRoutinesRepository(
      uid: 'test-user',
      firestore: firestore,
    );
    final plannerRepository = FirestorePlannerRepository(
      uid: 'test-user',
      firestore: firestore,
    );
    final goal = await goalsRepository.save(
      Goal(
        id: '',
        name: 'Entrenar con constancia',
        weeklySessionsTarget: 3,
        startDate: DateTime(2026, 12, 1),
      ),
    );
    await routinesRepository.save(
      Routine(
        id: 'routine-calendar-test',
        name: 'Rutina de calendario',
        goalId: goal.id,
        exercises: const [
          RoutineExercise(
            exerciseId: 'wger-1',
            order: 0,
            sets: 3,
            repetitions: 10,
            restSeconds: 45,
          ),
        ],
      ),
    );
    await plannerRepository.schedule(
      PlanSession(
        id: '',
        routineId: 'deleted-routine',
        scheduledDate: DateTime.now(),
      ),
    );
    const catalogResult = ExerciseCatalogResult(
      catalog: ExerciseCatalog(
        version: '1.2.0',
        license: 'CC-BY-SA-4.0',
        language: 'es',
        exercises: [
          ExerciseSummary(id: 'wger-1', name: 'Sentadilla con peso corporal'),
        ],
      ),
      vocabulary: ExerciseVocabulary(),
      isFromCache: true,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_SignedInAuthRepository()),
          goalsRepositoryProvider.overrideWithValue(goalsRepository),
          routinesRepositoryProvider.overrideWithValue(routinesRepository),
          plannerRepositoryProvider.overrideWithValue(plannerRepository),
          exerciseCatalogProvider.overrideWith((ref) async => catalogResult),
        ],
        child: const RutinaFitnessApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Calendario de entrenamiento'));
    await tester.pumpAndSettle();
    expect(find.text('Mes'), findsOneWidget);
    expect(find.text('Rutina no disponible'), findsNothing);
    expect(find.byKey(const Key('delete-orphaned-sessions')), findsOneWidget);
    await tester.tap(find.byKey(const Key('delete-orphaned-sessions')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-delete-orphaned-sessions')));
    await tester.pumpAndSettle();
    expect(
      (await firestore
              .collection('users')
              .doc('test-user')
              .collection('plans')
              .get())
          .docs,
      isEmpty,
    );

    await tester.tap(find.text('Programar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rutina de calendario'));
    await tester.pumpAndSettle();
    expect(find.text('Rutina de calendario'), findsOneWidget);
    expect(
      find.textContaining('Objetivo: Entrenar con constancia'),
      findsOneWidget,
    );

    await tester.tap(find.text('Semana'));
    await tester.pumpAndSettle();
    expect(find.text('Rutina de calendario'), findsOneWidget);
    expect(find.text('Sentadilla con peso corporal'), findsNothing);

    await tester.tap(find.text('Rutina de calendario'));
    await tester.pumpAndSettle();
    expect(find.text('Sentadilla con peso corporal'), findsOneWidget);
  });
}

class _SignedInAuthRepository implements AuthRepository {
  static const _user = AppUser(
    id: 'test-user',
    email: 'ana@example.com',
    displayName: 'Ana',
  );

  @override
  bool get isConfigured => true;

  @override
  AppUser? get currentUser => _user;

  @override
  Stream<AppUser?> get authStateChanges => Stream.value(_user);

  @override
  Future<AppUser> signInWithEmail(String email, String password) async => _user;

  @override
  Future<AppUser> createAccount(String email, String password) async => _user;

  @override
  Future<void> sendPasswordResetEmail(String email) async {}

  @override
  Future<AppUser> signInWithGoogle() async => _user;

  @override
  Future<void> signOut() async {}
}
