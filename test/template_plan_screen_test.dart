import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rutina_fitness/features/auth/auth_providers.dart';
import 'package:rutina_fitness/features/auth/domain/app_user.dart';
import 'package:rutina_fitness/features/goals/data/goals_repository.dart';
import 'package:rutina_fitness/features/goals/goals_providers.dart';
import 'package:rutina_fitness/features/goals/presentation/goal_form_screen.dart';
import 'package:rutina_fitness/features/goals/presentation/goals_screen.dart';
import 'package:rutina_fitness/features/planner/data/template_plan_repository.dart';
import 'package:rutina_fitness/features/planner/planner_providers.dart';
import 'package:rutina_fitness/features/planner/presentation/template_plan_screen.dart';
import 'package:rutina_fitness/features/routines/routines_providers.dart';
import 'package:rutina_fitness/features/workout/workout_providers.dart';

void main() {
  testWidgets('template creation keeps back navigation', (tester) async {
    tester.view.physicalSize = const Size(900, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final firestore = FakeFirebaseFirestore();
    final repository = FirestoreTemplatePlanRepository(
      uid: 'user-a',
      firestore: firestore,
    );
    final goalsRepository = FirestoreGoalsRepository(
      uid: 'user-a',
      firestore: firestore,
    );
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, state) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => context.push('/goals'),
                child: const Text('Abrir objetivos'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/goals',
          builder: (context, state) => const GoalsScreen(),
        ),
        GoRoute(
          path: '/goals/new',
          builder: (context, state) => const GoalFormScreen(),
        ),
        GoRoute(
          path: '/planner/templates',
          builder: (context, state) => TemplatePlanScreen(
            initialTemplateId: state.uri.queryParameters['template'],
            initialGoalName: state.uri.queryParameters['goalName'],
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(
            (ref) => Stream.value(
              const AppUser(id: 'user-a', email: 'ana@example.com'),
            ),
          ),
          templatePlanRepositoryProvider.overrideWithValue(repository),
          goalsRepositoryProvider.overrideWithValue(goalsRepository),
          routinesProvider.overrideWith((ref) => Stream.value([])),
          workoutHistoryProvider.overrideWith((ref) => Stream.value([])),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );

    await tester.pumpAndSettle();
    await tester.tap(find.text('Abrir objetivos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nuevo objetivo'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('goal-template-five-sessions')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('goal-name')),
      'Mi plan de fuerza',
    );
    await tester.tap(find.text('Programar objetivo y entrenamientos'));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<ChoiceChip>(
            find.byKey(const Key('goal-template-five-sessions')),
          )
          .selected,
      isTrue,
    );
    expect(
      tester
          .widget<TextFormField>(find.byKey(const Key('template-goal-name')))
          .controller
          ?.text,
      'Mi plan de fuerza',
    );

    expect(find.byType(ListView), findsOneWidget);
    for (
      var attempt = 0;
      attempt < 5 &&
          find.byKey(const Key('create-template-plan')).evaluate().isEmpty;
      attempt++
    ) {
      await tester.drag(find.byType(ListView), const Offset(0, -500));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byKey(const Key('create-template-plan')));
    await tester.pumpAndSettle();

    expect(find.text('Mis objetivos'), findsOneWidget);
    expect(find.text('Mi plan de fuerza'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
    expect(
      (await firestore.collection('users/user-a/goals').get()).docs,
      hasLength(1),
    );
    expect(
      (await firestore.collection('users/user-a/routines').get()).docs,
      hasLength(5),
    );
    expect(
      (await firestore.collection('users/user-a/plans').get()).docs,
      hasLength(20),
    );

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Abrir objetivos'), findsOneWidget);
  });
}
