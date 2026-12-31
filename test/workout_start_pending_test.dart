import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rutina_fitness/features/exercises/domain/exercise_catalog.dart';
import 'package:rutina_fitness/features/exercises/domain/exercise_details.dart';
import 'package:rutina_fitness/features/exercises/domain/exercise_summary.dart';
import 'package:rutina_fitness/features/exercises/domain/exercise_vocabulary.dart';
import 'package:rutina_fitness/features/exercises/data/exercise_repository.dart';
import 'package:rutina_fitness/features/exercises/exercise_providers.dart';
import 'package:rutina_fitness/features/goals/domain/goal.dart';
import 'package:rutina_fitness/features/goals/goals_providers.dart';
import 'package:rutina_fitness/features/planner/domain/plan.dart';
import 'package:rutina_fitness/features/routines/data/routines_repository.dart';
import 'package:rutina_fitness/features/routines/domain/routine.dart';
import 'package:rutina_fitness/features/routines/presentation/routines_screen.dart';
import 'package:rutina_fitness/features/routines/routines_providers.dart';
import 'package:rutina_fitness/features/workout/data/workouts_repository.dart';
import 'package:rutina_fitness/features/workout/domain/workout_session.dart';
import 'package:rutina_fitness/features/workout/presentation/workout_player_screen.dart';
import 'package:rutina_fitness/features/workout/workout_providers.dart';

void main() {
  testWidgets(
    'shows the workout while Firestore start acknowledgement is pending',
    (tester) async {
      final workoutsRepository = _PendingStartWorkoutsRepository();
      addTearDown(workoutsRepository.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workoutsRepositoryProvider.overrideWithValue(workoutsRepository),
            exerciseCatalogProvider.overrideWith((ref) async => _catalogResult),
            exerciseDetailsProvider.overrideWith(
              (ref, exerciseId) async => const ExerciseDetailsResult(
                details: ExerciseDetails(
                  id: 'squat-1',
                  steps: ['Mantén la espalda recta.'],
                ),
                isFromCache: true,
              ),
            ),
          ],
          child: MaterialApp(
            home: WorkoutPlayerScreen(launchData: _launchData),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('8 repeticiones'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      workoutsRepository.completeStart();
      await tester.pump();
    },
  );

  testWidgets('starts a routine directly from the routines list', (
    tester,
  ) async {
    final routinesRepository = _SingleRoutineRepository();
    final workoutsRepository = _PendingStartWorkoutsRepository();
    final router = GoRouter(
      initialLocation: '/routines',
      routes: [
        GoRoute(
          path: '/routines',
          builder: (context, state) => const RoutinesScreen(),
        ),
        GoRoute(
          path: '/workout',
          builder: (context, state) => WorkoutPlayerScreen(
            launchData: state.extra! as WorkoutLaunchData,
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    addTearDown(workoutsRepository.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          routinesRepositoryProvider.overrideWithValue(routinesRepository),
          goalsProvider.overrideWith((ref) => Stream.value(const <Goal>[])),
          workoutsRepositoryProvider.overrideWithValue(workoutsRepository),
          exerciseCatalogProvider.overrideWith((ref) async => _catalogResult),
          exerciseDetailsProvider.overrideWith(
            (ref, exerciseId) async => const ExerciseDetailsResult(
              details: ExerciseDetails(
                id: 'squat-1',
                steps: ['Mantén la espalda recta.'],
              ),
              isFromCache: true,
            ),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Iniciar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('8 repeticiones'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    workoutsRepository.completeStart();
    await tester.pump();
  });
}

final _routine = Routine(
  id: 'routine-1',
  name: 'Fuerza inicial',
  exercises: [
    RoutineExercise(
      exerciseId: 'squat-1',
      order: 0,
      sets: 1,
      repetitions: 8,
      restSeconds: 0,
    ),
  ],
);

final _launchData = WorkoutLaunchData(
  planSession: PlanSession(
    id: 'plan-1',
    routineId: 'routine-1',
    scheduledDate: DateTime(2026, 12, 30),
  ),
  routine: _routine,
);

const _catalogResult = ExerciseCatalogResult(
  catalog: ExerciseCatalog(
    version: '1.2.0',
    license: 'CC-BY-SA-4.0',
    language: 'es',
    exercises: [ExerciseSummary(id: 'squat-1', name: 'Sentadilla')],
  ),
  vocabulary: ExerciseVocabulary(),
  isFromCache: true,
);

class _SingleRoutineRepository implements RoutinesRepository {
  @override
  Stream<List<Routine>> watchRoutines() => Stream.value([_routine]);

  @override
  Future<Routine> save(Routine routine) async => routine;

  @override
  Future<void> delete(String routineId) async {}
}

class _PendingStartWorkoutsRepository implements WorkoutsRepository {
  final _start = Completer<WorkoutSession>();
  WorkoutSession? _pendingSession;

  @override
  String newSessionId() => 'workout-1';

  @override
  Stream<List<WorkoutSession>> watchHistory() => const Stream.empty();

  @override
  Future<WorkoutSession> start(WorkoutSession session) {
    _pendingSession = session;
    return _start.future;
  }

  void completeStart() {
    if (_start.isCompleted) return;
    _start.complete(
      WorkoutSession(
        id: 'workout-1',
        routineId: _pendingSession!.routineId,
        startedAt: DateTime(2026, 12, 30),
        completedExercises: _pendingSession!.completedExercises
            .map(
              (exercise) => WorkoutExerciseProgress(
                exerciseId: exercise.exerciseId,
                completedSets: exercise.completedSets,
                totalSets: exercise.totalSets,
              ),
            )
            .toList(),
      ),
    );
  }

  @override
  Future<void> saveProgress(
    String workoutId,
    List<WorkoutExerciseProgress> progress,
  ) async {}

  @override
  Future<void> finish({
    required String workoutId,
    required List<WorkoutExerciseProgress> progress,
    required DateTime finishedAt,
    required int rating,
    required String comment,
  }) async {}

  Future<void> dispose() async {
    if (!_start.isCompleted && _pendingSession != null) completeStart();
  }
}
