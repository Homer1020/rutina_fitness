import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rutina_fitness/features/exercises/data/exercise_repository.dart';
import 'package:rutina_fitness/features/exercises/domain/exercise_catalog.dart';
import 'package:rutina_fitness/features/exercises/domain/exercise_vocabulary.dart';
import 'package:rutina_fitness/features/exercises/exercise_providers.dart';
import 'package:rutina_fitness/features/goals/domain/goal.dart';
import 'package:rutina_fitness/features/goals/goals_providers.dart';
import 'package:rutina_fitness/features/routines/data/routines_repository.dart';
import 'package:rutina_fitness/features/routines/domain/routine.dart';
import 'package:rutina_fitness/features/routines/presentation/routine_builder_screen.dart';
import 'package:rutina_fitness/features/routines/routines_providers.dart';

void main() {
  testWidgets('edits an existing routine without creating a duplicate', (
    tester,
  ) async {
    final firestore = FakeFirebaseFirestore();
    final repository = FirestoreRoutinesRepository(
      uid: 'user-a',
      firestore: firestore,
    );
    final routine = Routine(
      id: 'routine-a',
      name: 'Fuerza inicial',
      exercises: const [
        RoutineExercise(
          exerciseId: 'wger-1',
          order: 0,
          sets: 3,
          repetitions: 8,
          restSeconds: 45,
        ),
      ],
    );
    await repository.save(routine);
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, state) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () =>
                    context.push('/routines/routine-a/edit', extra: routine),
                child: const Text('Editar'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/routines/:routineId/edit',
          builder: (context, state) =>
              RoutineBuilderScreen(routine: state.extra as Routine),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          routinesRepositoryProvider.overrideWithValue(repository),
          goalsProvider.overrideWith((ref) => Stream<List<Goal>>.value([])),
          exerciseCatalogProvider.overrideWith(
            (ref) async => const ExerciseCatalogResult(
              catalog: ExerciseCatalog(
                version: '1.2.0',
                license: 'CC-BY-SA-4.0',
                language: 'es',
                exercises: [],
              ),
              vocabulary: ExerciseVocabulary(),
              isFromCache: true,
            ),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Editar'));
    await tester.pumpAndSettle();

    expect(find.text('Editar rutina'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('routine-name')))
          .controller
          ?.text,
      'Fuerza inicial',
    );
    await tester.tap(find.byKey(const Key('routine-exercise-wger-1-0')));
    await tester.pumpAndSettle();
    expect(find.text('Editar ejercicio'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('routine-repetitions')), '12');
    await tester.tap(find.byKey(const Key('routine-exercise-save')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('routine-name')),
      'Fuerza actualizada',
    );
    await tester.tap(find.byKey(const Key('routine-save')));
    await tester.pumpAndSettle();

    expect(find.text('Editar'), findsOneWidget);
    final savedRoutines = await repository.watchRoutines().first;
    expect(savedRoutines, hasLength(1));
    expect(savedRoutines.single.id, 'routine-a');
    expect(savedRoutines.single.name, 'Fuerza actualizada');
    expect(savedRoutines.single.exercises.single.repetitions, 12);
  });
}
