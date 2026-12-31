import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rutina_fitness/features/auth/auth_providers.dart';
import 'package:rutina_fitness/features/auth/domain/app_user.dart';
import 'package:rutina_fitness/features/goals/data/goals_repository.dart';
import 'package:rutina_fitness/features/goals/domain/goal.dart';
import 'package:rutina_fitness/features/goals/goals_providers.dart';
import 'package:rutina_fitness/features/goals/presentation/goal_detail_screen.dart';
import 'package:rutina_fitness/features/goals/presentation/goal_form_screen.dart';
import 'package:rutina_fitness/features/goals/presentation/goals_screen.dart';
import 'package:rutina_fitness/features/routines/routines_providers.dart';
import 'package:rutina_fitness/features/workout/workout_providers.dart';

void main() {
  testWidgets(
    'keeps loading while the initial authentication event is pending',
    (tester) async {
      final authChanges = StreamController<AppUser?>();
      final repository = _PendingGoalsRepository(initialGoals: [_goal()]);
      final router = _goalRouter(initialLocation: '/goals');
      addTearDown(authChanges.close);
      addTearDown(router.dispose);
      addTearDown(repository.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith((ref) => authChanges.stream),
            goalsRepositoryProvider.overrideWithValue(repository),
            routinesProvider.overrideWith((ref) => Stream.value([])),
            workoutHistoryProvider.overrideWith((ref) => Stream.value([])),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(
        find.textContaining('No se pudieron cargar los objetivos'),
        findsNothing,
      );

      authChanges.add(
        const AppUser(
          id: 'test-user',
          email: 'ana@example.com',
          displayName: 'Ana',
        ),
      );
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.text('Ganar fuerza'), findsOneWidget);
    },
  );

  testWidgets('a goal template fills editable name and weekly target', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: GoalFormScreen())),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('goal-template-start-gently')));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<TextFormField>(find.byKey(const Key('goal-name')))
          .controller
          ?.text,
      'Empezar con calma',
    );
    final targetField = tester.widget<DropdownButtonFormField<int>>(
      find.byKey(const Key('goal-weekly-target-2')),
    );
    expect(targetField.initialValue, 2);
    expect(
      find.text('Dos sesiones de cuerpo completo con descanso entre ellas.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'returns to the goal list if Firestore acknowledgement is pending',
    (tester) async {
      final repository = _PendingGoalsRepository();
      final router = GoRouter(
        initialLocation: '/goals',
        routes: [
          GoRoute(
            path: '/goals',
            builder: (context, state) => const GoalsScreen(),
          ),
          GoRoute(
            path: '/goals/new',
            builder: (context, state) => const GoalFormScreen(),
          ),
        ],
      );
      addTearDown(router.dispose);
      addTearDown(repository.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith(
              (ref) => Stream.value(
                const AppUser(id: 'test-user', email: 'ana@example.com'),
              ),
            ),
            goalsRepositoryProvider.overrideWithValue(repository),
            routinesProvider.overrideWith((ref) => Stream.value([])),
            workoutHistoryProvider.overrideWith((ref) => Stream.value([])),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nuevo objetivo'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('goal-name')),
        'Ganar fuerza',
      );
      await tester.tap(find.byKey(const Key('goal-save')));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pump(const Duration(seconds: 8));
      await tester.pumpAndSettle();

      expect(find.text('Ganar fuerza'), findsOneWidget);
      expect(
        find.textContaining('Se sincronizará con Firebase'),
        findsOneWidget,
      );
    },
  );

  testWidgets('a goal can be deleted from the list after confirmation', (
    tester,
  ) async {
    final goal = _goal();
    final repository = _PendingGoalsRepository(initialGoals: [goal]);
    final router = _goalRouter(initialLocation: '/goals');
    addTearDown(router.dispose);
    addTearDown(repository.dispose);

    await tester.pumpWidget(_goalsApp(router, repository));
    await tester.pumpAndSettle();

    expect(find.text('Eliminar objetivo'), findsOneWidget);
    await tester.tap(find.byKey(const Key('delete-goal-goal-a')));
    await tester.pumpAndSettle();
    expect(find.text('¿Eliminar objetivo?'), findsOneWidget);

    await tester.tap(find.byKey(const Key('delete-goal-with-routines')));
    await tester.pumpAndSettle();

    expect(
      find.text('Todavía no tienes objetivos. Crea uno para empezar.'),
      findsOneWidget,
    );
    expect(repository.goals, isEmpty);
    expect(repository.deletedRelatedRoutines, isTrue);
  });

  testWidgets(
    'a goal can be deleted from its details and returns to the list',
    (tester) async {
      final goal = _goal();
      final repository = _PendingGoalsRepository(initialGoals: [goal]);
      final router = _goalRouter(initialLocation: '/goals/goal-a');
      addTearDown(router.dispose);
      addTearDown(repository.dispose);

      await tester.pumpWidget(_goalsApp(router, repository));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('delete-goal-detail')));
      await tester.pumpAndSettle();
      expect(find.text('¿Eliminar objetivo?'), findsOneWidget);

      await tester.tap(find.byKey(const Key('delete-goal-only')));
      await tester.pumpAndSettle();

      expect(find.text('Mis objetivos'), findsOneWidget);
      expect(
        find.text('Todavía no tienes objetivos. Crea uno para empezar.'),
        findsOneWidget,
      );
      expect(repository.deletedRelatedRoutines, isFalse);
    },
  );
}

class _PendingGoalsRepository implements GoalsRepository {
  _PendingGoalsRepository({List<Goal> initialGoals = const []})
    : _goals = initialGoals.toList();

  final List<Goal> _goals;
  final _changes = StreamController<List<Goal>>.broadcast();
  bool? deletedRelatedRoutines;

  List<Goal> get goals => List.unmodifiable(_goals);

  @override
  Stream<List<Goal>> watchGoals() => Stream.multi((controller) {
    controller.add(List<Goal>.unmodifiable(_goals));
    final subscription = _changes.stream.listen(controller.add);
    controller.onCancel = subscription.cancel;
  });

  @override
  Future<Goal> save(Goal goal) {
    final saved = Goal(
      id: 'pending-goal',
      name: goal.name,
      weeklySessionsTarget: goal.weeklySessionsTarget,
      startDate: goal.startDate,
      endDate: goal.endDate,
    );
    _goals.add(saved);
    _changes.add(List<Goal>.unmodifiable(_goals));
    return Completer<Goal>().future;
  }

  @override
  Future<void> delete(
    String goalId, {
    bool deleteRelatedRoutines = false,
  }) async {
    deletedRelatedRoutines = deleteRelatedRoutines;
    _goals.removeWhere((goal) => goal.id == goalId);
    _changes.add(List<Goal>.unmodifiable(_goals));
  }

  Future<void> dispose() => _changes.close();
}

Goal _goal() => Goal(
  id: 'goal-a',
  name: 'Ganar fuerza',
  weeklySessionsTarget: 3,
  startDate: DateTime(2026, 1, 1),
);

GoRouter _goalRouter({required String initialLocation}) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    GoRoute(path: '/goals', builder: (context, state) => const GoalsScreen()),
    GoRoute(
      path: '/goals/:goalId',
      builder: (context, state) =>
          GoalDetailScreen(goalId: state.pathParameters['goalId']!),
    ),
  ],
);

Widget _goalsApp(GoRouter router, GoalsRepository repository) => ProviderScope(
  overrides: [
    authStateProvider.overrideWith(
      (ref) => Stream.value(
        const AppUser(id: 'test-user', email: 'ana@example.com'),
      ),
    ),
    goalsRepositoryProvider.overrideWithValue(repository),
    routinesProvider.overrideWith((ref) => Stream.value([])),
    workoutHistoryProvider.overrideWith((ref) => Stream.value([])),
  ],
  child: MaterialApp.router(routerConfig: router),
);
