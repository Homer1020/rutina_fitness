import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rutina_fitness/app/rutina_fitness_app.dart';
import 'package:rutina_fitness/features/exercises/domain/exercise_catalog.dart';
import 'package:rutina_fitness/features/exercises/domain/exercise_details.dart';
import 'package:rutina_fitness/features/exercises/domain/exercise_summary.dart';
import 'package:rutina_fitness/features/exercises/domain/exercise_vocabulary.dart';
import 'package:rutina_fitness/features/exercises/data/exercise_repository.dart';
import 'package:rutina_fitness/features/exercises/exercise_providers.dart';

void main() {
  testWidgets('opens the public catalog and filters Spanish exercise names', (
    tester,
  ) async {
    _setLargeTestView(tester);
    await tester.pumpWidget(_app());

    await tester.tap(find.text('Explorar ejercicios sin cuenta'));
    await tester.pumpAndSettle();
    expect(find.text('2 ejercicios'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'sentadilla');
    await tester.pumpAndSettle();

    expect(find.text('1 ejercicio'), findsOneWidget);
    expect(find.byKey(const Key('exercise-wger-1')), findsOneWidget);
    expect(find.byKey(const Key('exercise-everkinetic-33')), findsNothing);
  });

  testWidgets(
    'shows an exercise image placeholder, Spanish muscles, and steps',
    (tester) async {
      _setLargeTestView(tester);
      await tester.pumpWidget(_app());

      await tester.tap(find.text('Explorar ejercicios sin cuenta'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('exercise-everkinetic-33')));
      await tester.pumpAndSettle();

      expect(
        find.text('Flexión y extensión estática del cuello'),
        findsOneWidget,
      );
      expect(find.text('Peso corporal'), findsOneWidget);
      expect(find.text('Trapecios'), findsOneWidget);
      expect(find.text('Mantén la cabeza en posición neutra.'), findsOneWidget);
      expect(find.textContaining('CC BY-SA 4.0'), findsOneWidget);
    },
  );
}

Widget _app() {
  const catalogResult = ExerciseCatalogResult(
    catalog: ExerciseCatalog(
      version: '1.2.0',
      license: 'CC-BY-SA-4.0',
      language: 'es',
      exercises: [
        ExerciseSummary(
          id: 'everkinetic-33',
          name: 'Flexión y extensión estática del cuello',
          description: 'Ejercicio isométrico para el cuello.',
          steps: ['Mantén la cabeza en posición neutra.'],
        ),
        ExerciseSummary(id: 'wger-1', name: 'Sentadilla con peso corporal'),
      ],
    ),
    vocabulary: ExerciseVocabulary(
      muscles: {'traps': 'Trapecios'},
      equipment: {'bodyweight': 'Peso corporal'},
    ),
    isFromCache: true,
  );
  const detailsResult = ExerciseDetailsResult(
    details: ExerciseDetails(
      id: 'everkinetic-33',
      name: 'Flexión y extensión estática del cuello',
      description: 'Ejercicio isométrico para el cuello.',
      steps: ['Mantén la cabeza en posición neutra.'],
      primaryMuscles: ['traps'],
      equipment: ['bodyweight'],
      originSource: 'everkinetic',
      originAuthor: 'Everkinetic (Greg Priday)',
      originLicense: 'CC-BY-SA-4.0',
      translationAuthor: 'open-exercises-3d (AI-assisted)',
    ),
    isFromCache: true,
  );
  return ProviderScope(
    overrides: [
      exerciseCatalogProvider.overrideWith((ref) async => catalogResult),
      exerciseDetailsProvider.overrideWith(
        (ref, exerciseId) async => detailsResult,
      ),
    ],
    child: const RutinaFitnessApp(),
  );
}

void _setLargeTestView(WidgetTester tester) {
  tester.view.physicalSize = const Size(900, 1100);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}
