import '../../routines/domain/routine.dart';
import '../../workout/domain/workout_session.dart';
import 'goal.dart';

class GoalProgress {
  const GoalProgress({
    required this.completedSessions,
    required this.weeklyTarget,
  });

  final int completedSessions;
  final int weeklyTarget;

  int get remainingSessions =>
      (weeklyTarget - completedSessions).clamp(0, 7).toInt();

  double get fraction =>
      (completedSessions / weeklyTarget).clamp(0.0, 1.0).toDouble();

  bool get isTargetReached => completedSessions >= weeklyTarget;
}

GoalProgress calculateGoalProgress({
  required Goal goal,
  required Iterable<Routine> routines,
  required Iterable<WorkoutSession> sessions,
  required DateTime now,
}) {
  final routineGoalIds = {
    for (final routine in routines) routine.id: routine.goalId,
  };
  final today = DateTime(now.year, now.month, now.day);
  final weekStart = today.subtract(
    Duration(days: today.weekday - DateTime.monday),
  );
  final weekEnd = weekStart.add(const Duration(days: 7));
  final goalStart = _day(goal.startDate);
  final goalEnd = goal.endDate == null ? null : _day(goal.endDate!);

  final completedSessions = sessions.where((session) {
    final finishedAt = session.finishedAt;
    if (finishedAt == null) return false;
    if (session.goalId != goal.id &&
        (session.goalId != null ||
            routineGoalIds[session.routineId] != goal.id)) {
      return false;
    }
    final finishedDay = _day(finishedAt);
    return !finishedAt.isBefore(weekStart) &&
        finishedAt.isBefore(weekEnd) &&
        !finishedDay.isBefore(goalStart) &&
        (goalEnd == null || !finishedDay.isAfter(goalEnd));
  }).length;

  return GoalProgress(
    completedSessions: completedSessions,
    weeklyTarget: goal.weeklySessionsTarget,
  );
}

DateTime _day(DateTime date) => DateTime(date.year, date.month, date.day);
