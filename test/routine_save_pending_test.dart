import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rutina_fitness/features/exercises/domain/exercise_catalog.dart';
import 'package:rutina_fitness/features/exercises/domain/exercise_summary.dart';
import 'package:rutina_fitness/features/exercises/domain/exercise_vocabulary.dart';
import 'package:rutina_fitness/features/exercises/data/exercise_repository.dart';
import 'package:rutina_fitness/features/exercises/exercise_providers.dart';
import 'package:rutina_fitness/features/goals/domain/goal.dart';
import 'package:rutina_fitness/features/goals/goals_providers.dart';
import 'package:rutina_fitness/features/routines/data/routines_repository.dart';
import 'package:rutina_fitness/features/routines/domain/routine.dart';
import 'package:rutina_fitness/features/routines/presentation/routine_builder_screen.dart';
import 'package:rutina_fitness/features/routines/presentation/routines_screen.dart';
import 'package:rutina_fitness/features/routines/routines_providers.dart';

void main() {
  testWidgets(
    'returns to the routine list when Firebase acknowledgement is pending',
    (tester) async {
      final repository = _PendingRoutinesRepository();
      const catalogResult = ExerciseCatalogResult(
        catalog: ExerciseCatalog(
          version: '1.2.0',
          license: 'CC-BY-SA-4.0',
          language: 'es',
          exercises: [ExerciseSummary(id: 'test-exercise', name: 'Sentadilla')],
        ),
        vocabulary: ExerciseVocabulary(),
        isFromCache: true,
      );
      final router = GoRouter(
        initialLocation: '/routines',
        routes: [
          GoRoute(
            path: '/routines',
            builder: (context, state) => const RoutinesScreen(),
            routes: [
              GoRoute(
                path: 'new',
                builder: (context, state) => const RoutineBuilderScreen(),
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);
      addTearDown(repository.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            routinesRepositoryProvider.overrideWithValue(repository),
            goalsProvider.overrideWith((ref) => Stream.value(const <Goal>[])),
            exerciseCatalogProvider.overrideWith((ref) async => catalogResult),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nueva rutina'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('routine-name')),
        'Fuerza en casa',
      );
      await tester.tap(find.byKey(const Key('routine-add-exercise')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('routine-picker-test-exercise')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Añadir').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('routine-save')));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pump(const Duration(seconds: 8));
      await tester.pump();

      expect(find.text('Mis rutinas'), findsOneWidget);
      expect(find.text('Fuerza en casa'), findsOneWidget);
      expect(find.textContaining('guardada localmente'), findsOneWidget);
    },
  );
}

class _PendingRoutinesRepository implements RoutinesRepository {
  final _routines = <Routine>[];
  final _changes = StreamController<List<Routine>>.broadcast();

  @override
  Stream<List<Routine>> watchRoutines() => Stream.multi((controller) {
    controller.add(List<Routine>.unmodifiable(_routines));
    final subscription = _changes.stream.listen(controller.add);
    controller.onCancel = subscription.cancel;
  });

  @override
  Future<Routine> save(Routine routine) {
    final saved = Routine(
      id: 'pending-routine',
      name: routine.name,
      goalId: routine.goalId,
      exercises: routine.exercises,
    );
    _routines.add(saved);
    _changes.add(List<Routine>.unmodifiable(_routines));
    return Completer<Routine>().future;
  }

  @override
  Future<void> delete(String routineId) async {
    _routines.removeWhere((routine) => routine.id == routineId);
    _changes.add(List<Routine>.unmodifiable(_routines));
  }

  Future<void> dispose() => _changes.close();
}
