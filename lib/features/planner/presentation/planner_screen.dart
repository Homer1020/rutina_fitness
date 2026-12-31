import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/date_format.dart';
import '../../exercises/domain/exercise_summary.dart';
import '../../exercises/exercise_providers.dart';
import '../../goals/goals_providers.dart';
import '../../routines/domain/routine.dart';
import '../../routines/routines_providers.dart';
import '../../workout/domain/workout_session.dart';
import '../domain/plan.dart';
import '../planner_providers.dart';

enum CalendarViewMode { month, week }

class PlannerScreen extends ConsumerStatefulWidget {
  const PlannerScreen({super.key});

  @override
  ConsumerState<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends ConsumerState<PlannerScreen> {
  DateTime _selectedDate = _dateOnly(DateTime.now());
  CalendarViewMode _viewMode = CalendarViewMode.month;

  DateTime get _rangeStart {
    final firstVisibleDay = _viewMode == CalendarViewMode.month
        ? DateTime(_selectedDate.year, _selectedDate.month, 1)
        : _selectedDate;
    return firstVisibleDay.subtract(
      Duration(days: firstVisibleDay.weekday - DateTime.monday),
    );
  }

  DateTime get _rangeEnd => _rangeStart.add(
    Duration(days: _viewMode == CalendarViewMode.month ? 42 : 7),
  );

  PlanRange get _currentRange => PlanRange(start: _rangeStart, end: _rangeEnd);

  List<DateTime> get _visibleDays => List.generate(
    _viewMode == CalendarViewMode.month ? 42 : 7,
    (index) => _rangeStart.add(Duration(days: index)),
  );

  void _movePeriod(int offset) {
    setState(() {
      _selectedDate = _viewMode == CalendarViewMode.month
          ? DateTime(_selectedDate.year, _selectedDate.month + offset, 1)
          : _selectedDate.add(Duration(days: 7 * offset));
    });
  }

  Future<void> _scheduleSession(List<Routine> routines) async {
    if (routines.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Crea una rutina antes de programar una sesión.'),
          action: SnackBarAction(
            label: 'Crear rutina',
            onPressed: () => context.push('/routines/new'),
          ),
        ),
      );
      return;
    }
    final routine = await showModalBottomSheet<Routine>(
      context: context,
      builder: (context) => _RoutinePickerSheet(routines: routines),
    );
    if (routine == null || !mounted) return;
    try {
      await ref
          .read(plannerRepositoryProvider)
          .schedule(
            PlanSession(
              id: '',
              routineId: routine.id,
              scheduledDate: _selectedDate,
              goalId: routine.goalId,
            ),
          );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    }
  }

  Future<void> _deleteSession(PlanSession session) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Quitar sesión'),
        content: const Text('¿Quieres quitar esta sesión del calendario?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Quitar'),
          ),
        ],
      ),
    );
    if (shouldDelete != true || !mounted) return;
    await ref.read(plannerRepositoryProvider).delete(session.id);
  }

  Future<void> _deleteOrphanedSessions(
    int count,
    Set<String> routineIds,
  ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar sesiones huérfanas'),
        content: Text(
          'Se quitarán del calendario $count sesiones que apuntan a rutinas '
          'que ya no existen. El historial de entrenamientos no se modifica.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const Key('confirm-delete-orphaned-sessions'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (shouldDelete != true || !mounted) return;

    try {
      final deletedCount = await ref
          .read(plannerRepositoryProvider)
          .deleteOrphanedSessions(_currentRange, routineIds);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Se eliminaron $deletedCount sesiones.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudieron eliminar las sesiones: $error')),
      );
    }
  }

  Future<void> _showSessionRoutine(
    PlanSession session,
    Routine routine,
    Map<String, String> exerciseNames,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _PlannedRoutineSheet(
        routine: routine,
        session: session,
        exerciseNames: exerciseNames,
        onStart: () {
          Navigator.of(context).pop();
          context.push(
            '/workout',
            extra: WorkoutLaunchData(planSession: session, routine: routine),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final planState = ref.watch(planProvider(_currentRange));
    final routinesState = ref.watch(routinesProvider);
    final routines = routinesState.asData?.value ?? const <Routine>[];
    final routinesLoaded = routinesState.asData != null;
    final goals = ref.watch(goalsProvider).asData?.value ?? const [];
    final catalog = ref.watch(exerciseCatalogProvider).asData?.value;
    final routineNames = {for (final routine in routines) routine.id: routine};
    final exerciseNames = {
      for (final exercise
          in catalog?.catalog.exercises ?? const <ExerciseSummary>[])
        exercise.id: exercise.name,
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendario'),
        actions: [
          IconButton(
            tooltip: 'Planificar con plantilla',
            onPressed: () => context.push('/planner/templates'),
            icon: const Icon(Icons.auto_awesome_outlined),
          ),
          IconButton(
            tooltip: 'Programar sesión',
            onPressed: () => _scheduleSession(routines),
            icon: const Icon(Icons.add_task),
          ),
        ],
      ),
      body: Column(
        children: [
          _CalendarToolbar(
            selectedDate: _selectedDate,
            viewMode: _viewMode,
            onPrevious: () => _movePeriod(-1),
            onNext: () => _movePeriod(1),
            onViewModeChanged: (mode) => setState(() => _viewMode = mode),
          ),
          const _WeekdayHeader(),
          GridView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _visibleDays.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: 1.2,
            ),
            itemBuilder: (context, index) {
              final day = _visibleDays[index];
              final sessions = (planState.asData?.value.sessionsOn(day) ?? [])
                  .where(
                    (session) => routineNames.containsKey(session.routineId),
                  )
                  .toList();
              final isCurrentMonth = day.month == _selectedDate.month;
              return _CalendarDay(
                day: day,
                selected: _isSameDay(day, _selectedDate),
                inCurrentMonth:
                    _viewMode == CalendarViewMode.week || isCurrentMonth,
                sessionCount: sessions.length,
                onTap: () => setState(() => _selectedDate = day),
              );
            },
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Sesiones · ${formatDate(_selectedDate)}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _scheduleSession(routines),
                  icon: const Icon(Icons.add),
                  label: const Text('Programar'),
                ),
              ],
            ),
          ),
          Expanded(
            child: planState.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'No se pudo cargar el calendario: $error',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              data: (plan) {
                final orphanedCount = routinesLoaded
                    ? plan.sessions
                          .where(
                            (session) =>
                                !routineNames.containsKey(session.routineId),
                          )
                          .length
                    : 0;
                final sessions = plan
                    .sessionsOn(_selectedDate)
                    .where(
                      (session) => routineNames.containsKey(session.routineId),
                    )
                    .toList();
                return Column(
                  children: [
                    if (orphanedCount > 0)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          key: const Key('delete-orphaned-sessions'),
                          onPressed: () => _deleteOrphanedSessions(
                            orphanedCount,
                            routineNames.keys.toSet(),
                          ),
                          icon: const Icon(Icons.cleaning_services_outlined),
                          label: Text(
                            'Quitar sesiones huérfanas ($orphanedCount)',
                          ),
                        ),
                      ),
                    Expanded(
                      child: sessions.isEmpty
                          ? const Center(
                              child: Text('No hay sesiones para este día.'),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                              itemCount: sessions.length,
                              itemBuilder: (context, index) {
                                final session = sessions[index];
                                final routine =
                                    routineNames[session.routineId]!;
                                final matchingGoals = goals.where(
                                  (goal) => goal.id == session.goalId,
                                );
                                final goalName = matchingGoals.isEmpty
                                    ? null
                                    : matchingGoals.first.name;
                                return _PlanSessionCard(
                                  session: session,
                                  routine: routine,
                                  goalName: goalName,
                                  onTap: () => _showSessionRoutine(
                                    session,
                                    routine,
                                    exerciseNames,
                                  ),
                                  onDelete: () => _deleteSession(session),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CalendarToolbar extends StatelessWidget {
  const _CalendarToolbar({
    required this.selectedDate,
    required this.viewMode,
    required this.onPrevious,
    required this.onNext,
    required this.onViewModeChanged,
  });

  final DateTime selectedDate;
  final CalendarViewMode viewMode;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final ValueChanged<CalendarViewMode> onViewModeChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Período anterior',
            onPressed: onPrevious,
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: Text(
              viewMode == CalendarViewMode.month
                  ? '${_monthNames[selectedDate.month - 1]} ${selectedDate.year}'
                  : 'Semana del ${formatDate(_weekStart(selectedDate))}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          IconButton(
            tooltip: 'Período siguiente',
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right),
          ),
          const SizedBox(width: 8),
          SegmentedButton<CalendarViewMode>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: CalendarViewMode.month, label: Text('Mes')),
              ButtonSegment(
                value: CalendarViewMode.week,
                label: Text('Semana'),
              ),
            ],
            selected: {viewMode},
            onSelectionChanged: (selection) =>
                onViewModeChanged(selection.first),
          ),
        ],
      ),
    );
  }
}

class _WeekdayHeader extends StatelessWidget {
  const _WeekdayHeader();

  static const _days = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final day in _days)
          Expanded(
            child: Center(
              child: Text(day, style: Theme.of(context).textTheme.labelMedium),
            ),
          ),
      ],
    );
  }
}

class _CalendarDay extends StatelessWidget {
  const _CalendarDay({
    required this.day,
    required this.selected,
    required this.inCurrentMonth,
    required this.sessionCount,
    required this.onTap,
  });

  final DateTime day;
  final bool selected;
  final bool inCurrentMonth;
  final int sessionCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isToday = _isSameDay(day, DateTime.now());
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(2),
      child: Material(
        color: selected ? colorScheme.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: isToday ? Border.all(color: colorScheme.primary) : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${day.day}',
                  style: TextStyle(
                    color: inCurrentMonth
                        ? null
                        : colorScheme.onSurface.withValues(alpha: 0.4),
                    fontWeight: selected ? FontWeight.bold : null,
                  ),
                ),
                if (sessionCount > 0) ...[
                  const SizedBox(height: 2),
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: selected
                          ? colorScheme.primary
                          : colorScheme.tertiary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlanSessionCard extends StatelessWidget {
  const _PlanSessionCard({
    required this.session,
    required this.routine,
    required this.goalName,
    required this.onTap,
    required this.onDelete,
  });

  final PlanSession session;
  final Routine routine;
  final String? goalName;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(
          session.completedAt == null
              ? Icons.event_note_outlined
              : Icons.task_alt,
        ),
        title: Text(routine.name),
        subtitle: Text(
          '${routine.exercises.length} ejercicios'
          '${goalName == null ? '' : '\nObjetivo: $goalName'}'
          '${session.completedAt == null ? '' : '\nSesión completada'}',
        ),
        isThreeLine: goalName != null || session.completedAt != null,
        trailing: IconButton(
          tooltip: 'Quitar sesión',
          onPressed: onDelete,
          icon: const Icon(Icons.delete_outline),
        ),
        onTap: onTap,
      ),
    );
  }
}

class _RoutinePickerSheet extends StatelessWidget {
  const _RoutinePickerSheet({required this.routines});

  final List<Routine> routines;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Elige una rutina',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: routines.length,
              itemBuilder: (context, index) {
                final routine = routines[index];
                return ListTile(
                  title: Text(routine.name),
                  subtitle: Text('${routine.exercises.length} ejercicios'),
                  onTap: () => Navigator.pop(context, routine),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PlannedRoutineSheet extends StatelessWidget {
  const _PlannedRoutineSheet({
    required this.routine,
    required this.session,
    required this.exerciseNames,
    required this.onStart,
  });

  final Routine routine;
  final PlanSession session;
  final Map<String, String> exerciseNames;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.7,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(routine.name, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text('Programada para ${formatDate(session.scheduledDate)}'),
            const SizedBox(height: 16),
            for (final exercise in routine.exercises)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(child: Text('${exercise.order + 1}')),
                title: Text(
                  exerciseNames[exercise.exerciseId] ?? exercise.exerciseId,
                ),
                subtitle: Text(
                  '${exercise.sets} series · '
                  '${exercise.durationSeconds == null ? '${exercise.repetitions} repeticiones' : '${exercise.durationSeconds}s'} · '
                  '${exercise.restSeconds}s de descanso',
                ),
              ),
            const SizedBox(height: 16),
            const Text(
              'Esta sesión está programada. El reproductor guiado estará disponible al iniciar el entrenamiento.',
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('workout-start'),
              onPressed: onStart,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Iniciar entrenamiento'),
            ),
          ],
        ),
      ),
    );
  }
}

const _monthNames = [
  'Enero',
  'Febrero',
  'Marzo',
  'Abril',
  'Mayo',
  'Junio',
  'Julio',
  'Agosto',
  'Septiembre',
  'Octubre',
  'Noviembre',
  'Diciembre',
];

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

DateTime _weekStart(DateTime date) =>
    _dateOnly(date).subtract(Duration(days: date.weekday - DateTime.monday));

bool _isSameDay(DateTime first, DateTime second) =>
    first.year == second.year &&
    first.month == second.month &&
    first.day == second.day;
