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
import 'package:rutina_fitness/features/goals/goals_providers.dart';
import 'package:rutina_fitness/features/routines/data/routines_repository.dart';
import 'package:rutina_fitness/features/routines/routines_providers.dart';
import 'package:rutina_fitness/features/workout/workout_providers.dart';

void main() {
  testWidgets('creates a goal and associates a routine with it', (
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
    const catalogResult = ExerciseCatalogResult(
      catalog: ExerciseCatalog(
        version: '1.2.0',
        license: 'CC-BY-SA-4.0',
        language: 'es',
        exercises: [
          ExerciseSummary(
            id: 'everkinetic-33',
            name: 'Flexión estática del cuello',
          ),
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
          workoutHistoryProvider.overrideWith((ref) => Stream.value([])),
          exerciseCatalogProvider.overrideWith((ref) async => catalogResult),
        ],
        child: const RutinaFitnessApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mis objetivos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nuevo objetivo'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('goal-name')), 'Ganar fuerza');
    await tester.tap(find.byKey(const Key('goal-save')));
    await tester.pumpAndSettle();
    expect(find.text('Ganar fuerza'), findsOneWidget);

    await tester.tap(find.text('Ganar fuerza'));
    await tester.pumpAndSettle();
    expect(find.text('Detalles del objetivo'), findsOneWidget);
    expect(find.text('3 sesiones'), findsOneWidget);
    expect(find.text('0 de 3 sesiones'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mis rutinas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nueva rutina'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('routine-name')),
      'Fuerza inicial',
    );
    await tester.tap(find.byKey(const Key('routine-goal')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ganar fuerza').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('routine-add-exercise')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('routine-picker-everkinetic-33')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Añadir').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('routine-save')));
    await tester.pumpAndSettle();

    final savedRoutines = await routinesRepository.watchRoutines().first;
    expect(find.text('Fuerza inicial'), findsOneWidget);
    expect(savedRoutines, hasLength(1));
    expect(savedRoutines.single.goalId, isNotEmpty);
    expect(savedRoutines.single.exercises.single.exerciseId, 'everkinetic-33');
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
