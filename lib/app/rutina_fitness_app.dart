import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/auth_providers.dart';
import '../features/auth/presentation/auth_screen.dart';
import '../features/exercises/presentation/exercise_catalog_screen.dart';
import '../features/exercises/presentation/exercise_detail_screen.dart';
import '../features/goals/presentation/goal_detail_screen.dart';
import '../features/goals/presentation/goal_form_screen.dart';
import '../features/goals/presentation/goals_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/planner/presentation/planner_screen.dart';
import '../features/planner/presentation/template_plan_screen.dart';
import '../features/routines/domain/routine.dart';
import '../features/routines/presentation/routine_builder_screen.dart';
import '../features/routines/presentation/routines_screen.dart';
import '../features/workout/domain/workout_session.dart';
import '../features/workout/presentation/workout_history_screen.dart';
import '../features/workout/presentation/workout_player_screen.dart';
import 'auth_router_refresh.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authRepository = ref.watch(authRepositoryProvider);
  final authRefresh = AuthRouterRefresh(authRepository.authStateChanges);
  final router = GoRouter(
    initialLocation: authRepository.currentUser == null ? '/auth' : '/home',
    refreshListenable: authRefresh,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final onAuthPage = location == '/auth';
      final onPublicExercisePage =
          location == '/exercises' || location.startsWith('/exercises/');
      if (!authRepository.isConfigured) {
        return onAuthPage || onPublicExercisePage ? null : '/auth';
      }
      if (authRepository.currentUser == null) {
        return onAuthPage || onPublicExercisePage ? null : '/auth';
      }
      return onAuthPage ? '/home' : null;
    },
    routes: [
      GoRoute(path: '/auth', builder: (context, state) => const AuthScreen()),
      GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
      GoRoute(
        path: '/exercises',
        builder: (context, state) => const ExerciseCatalogScreen(),
      ),
      GoRoute(
        path: '/exercises/:exerciseId',
        builder: (context, state) => ExerciseDetailScreen(
          exerciseId: state.pathParameters['exerciseId']!,
        ),
      ),
      GoRoute(path: '/goals', builder: (context, state) => const GoalsScreen()),
      GoRoute(
        path: '/goals/new',
        builder: (context, state) => const GoalFormScreen(),
      ),
      GoRoute(
        path: '/goals/:goalId',
        builder: (context, state) =>
            GoalDetailScreen(goalId: state.pathParameters['goalId']!),
      ),
      GoRoute(
        path: '/routines',
        builder: (context, state) => const RoutinesScreen(),
      ),
      GoRoute(
        path: '/routines/new',
        builder: (context, state) => const RoutineBuilderScreen(),
      ),
      GoRoute(
        path: '/routines/:routineId/edit',
        builder: (context, state) => RoutineBuilderScreen(
          routine: state.extra is Routine ? state.extra as Routine : null,
        ),
      ),
      GoRoute(
        path: '/planner',
        builder: (context, state) => const PlannerScreen(),
      ),
      GoRoute(
        path: '/planner/templates',
        builder: (context, state) => TemplatePlanScreen(
          initialTemplateId: state.uri.queryParameters['template'],
          initialGoalName: state.uri.queryParameters['goalName'],
        ),
      ),
      GoRoute(
        path: '/workout',
        builder: (context, state) {
          final launchData = state.extra;
          if (launchData is! WorkoutLaunchData) {
            return const Scaffold(
              body: Center(child: Text('No se encontró la sesión programada.')),
            );
          }
          return WorkoutPlayerScreen(launchData: launchData);
        },
      ),
      GoRoute(
        path: '/workouts/history',
        builder: (context, state) => const WorkoutHistoryScreen(),
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    authRefresh.dispose();
  });
  return router;
});

class RutinaFitnessApp extends ConsumerWidget {
  const RutinaFitnessApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF176B50),
    );
    return MaterialApp.router(
      title: 'Rutina Fitness',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: colorScheme,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF6F8F5),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}
