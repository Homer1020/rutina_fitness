import 'package:cloud_firestore/cloud_firestore.dart';

class PlanRange {
  const PlanRange({required this.start, required this.end});

  final DateTime start;
  final DateTime end;

  @override
  bool operator ==(Object other) =>
      other is PlanRange && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);
}

class PlanSession {
  const PlanSession({
    required this.id,
    required this.routineId,
    required this.scheduledDate,
    this.goalId,
    this.completedAt,
  });

  final String id;
  final String routineId;
  final DateTime scheduledDate;
  final String? goalId;
  final DateTime? completedAt;

  String? get validationError {
    if (!RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(routineId)) {
      return 'Selecciona una rutina válida.';
    }
    if (scheduledDate.year < 2000 || scheduledDate.year > 2100) {
      return 'La fecha de entrenamiento no es válida.';
    }
    return null;
  }

  Map<String, Object?> toMap() => {
    'routineId': routineId,
    'scheduledDate': Timestamp.fromDate(
      DateTime(scheduledDate.year, scheduledDate.month, scheduledDate.day),
    ),
    'goalId': goalId,
    'completedAt': completedAt == null
        ? null
        : Timestamp.fromDate(completedAt!),
  };

  factory PlanSession.fromDocument(String id, Map<String, dynamic> data) {
    final date = data['scheduledDate'];
    final scheduledDate = date is Timestamp
        ? date.toDate()
        : date is DateTime
        ? date
        : date is String
        ? DateTime.tryParse(date)
        : null;
    if (scheduledDate == null) {
      throw const FormatException('La sesión no tiene una fecha válida.');
    }
    final completed = data['completedAt'];
    return PlanSession(
      id: id,
      routineId: data['routineId'] is String ? data['routineId'] as String : '',
      scheduledDate: scheduledDate,
      goalId: data['goalId'] is String ? data['goalId'] as String : null,
      completedAt: completed is Timestamp
          ? completed.toDate()
          : completed is DateTime
          ? completed
          : null,
    );
  }
}

class Plan {
  Plan({required this.range, required List<PlanSession> sessions})
    : sessions = List.unmodifiable(
        [...sessions]..sort(
          (first, second) =>
              first.scheduledDate.compareTo(second.scheduledDate),
        ),
      );

  final PlanRange range;
  final List<PlanSession> sessions;

  List<PlanSession> sessionsOn(DateTime day) => sessions
      .where((session) => _sameDay(session.scheduledDate, day))
      .toList(growable: false);

  static bool _sameDay(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;
}

class PlanSessionValidationException implements Exception {
  const PlanSessionValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}
