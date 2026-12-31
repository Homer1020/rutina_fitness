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
import 'package:rutina_fitness/features/exercises/domain/exercise_details.dart';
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
import 'package:rutina_fitness/features/workout/data/workouts_repository.dart';
import 'package:rutina_fitness/features/workout/workout_providers.dart';

void main() {
  testWidgets('plays, rates, and stores a planned workout', (tester) async {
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
    final workoutsRepository = FirestoreWorkoutsRepository(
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
    final routine = await routinesRepository.save(
      Routine(
        id: '',
        name: 'Rutina para iniciar',
        goalId: goal.id,
        exercises: const [
          RoutineExercise(
            exerciseId: 'wger-1',
            order: 0,
            sets: 1,
            repetitions: 8,
            restSeconds: 30,
          ),
        ],
      ),
    );
    final now = DateTime.now();
    final planned = await plannerRepository.schedule(
      PlanSession(
        id: '',
        routineId: routine.id,
        scheduledDate: now,
        goalId: goal.id,
      ),
    );
    const catalogResult = ExerciseCatalogResult(
      catalog: ExerciseCatalog(
        version: '1.2.0',
        license: 'CC-BY-SA-4.0',
        language: 'es',
        exercises: [
          ExerciseSummary(
            id: 'wger-1',
            name: 'Sentadilla con peso corporal',
            steps: ['Mantén la espalda recta.'],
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
          plannerRepositoryProvider.overrideWithValue(plannerRepository),
          workoutsRepositoryProvider.overrideWithValue(workoutsRepository),
          exerciseCatalogProvider.overrideWith((ref) async => catalogResult),
          exerciseDetailsProvider.overrideWith(
            (ref, exerciseId) async => const ExerciseDetailsResult(
              details: ExerciseDetails(id: 'wger-1'),
              isFromCache: true,
            ),
          ),
        ],
        child: const RutinaFitnessApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Calendario de entrenamiento'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rutina para iniciar'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('workout-start')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();

    expect(find.text('8 repeticiones'), findsOneWidget);
    expect(find.text('Mantén la espalda recta.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('workout-complete-set')));
    await tester.pumpAndSettle();

    expect(find.text('¡Entrenamiento completado!'), findsOneWidget);
    await tester.tap(find.byKey(const Key('workout-rating-5')));
    await tester.enterText(
      find.byKey(const Key('workout-comment')),
      'Me sentí con energía.',
    );
    await tester.tap(find.byKey(const Key('workout-save-rating')));
    await tester.pumpAndSettle();

    expect(find.text('Historial de entrenamientos'), findsOneWidget);
    final history = await workoutsRepository.watchHistory().first;
    final date = DateTime(now.year, now.month, now.day);
    final plan = await plannerRepository
        .watchPlan(
          PlanRange(start: date, end: date.add(const Duration(days: 1))),
        )
        .first;
    expect(history.single.comment, 'Me sentí con energía.');
    expect(history.single.rating, 5);
    expect(history.single.goalId, goal.id);
    expect(find.textContaining('5/5'), findsOneWidget);
    expect(plan.sessions.single.completedAt, isNotNull);
    expect(plan.sessions.single.id, planned.id);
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
