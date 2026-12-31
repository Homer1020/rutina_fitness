import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/auth_providers.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authRepositoryProvider).currentUser;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rutina Fitness'),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            onPressed: () => ref.read(authRepositoryProvider).signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                'Hola${user?.displayName == null ? '' : ', ${user!.displayName}'}',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Text(
                user?.email ?? '',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.flag_outlined, size: 30),
                      const SizedBox(height: 12),
                      Text(
                        'Empieza por un objetivo',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Define una meta semanal, prepara una rutina y consulta el catálogo de ejercicios.',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => context.push('/exercises'),
                icon: const Icon(Icons.search),
                label: const Text('Explorar ejercicios'),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: () => context.push('/goals'),
                icon: const Icon(Icons.flag_outlined),
                label: const Text('Mis objetivos'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => context.push('/routines'),
                icon: const Icon(Icons.fitness_center),
                label: const Text('Mis rutinas'),
              ),
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                onPressed: () => context.push('/planner'),
                icon: const Icon(Icons.calendar_month_outlined),
                label: const Text('Calendario de entrenamiento'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => context.push('/workouts/history'),
                icon: const Icon(Icons.history),
                label: const Text('Historial de entrenamientos'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
