import 'package:cloud_firestore/cloud_firestore.dart';

enum GoalStatus { active, completed, paused }

class Goal {
  const Goal({
    required this.id,
    required this.name,
    required this.weeklySessionsTarget,
    required this.startDate,
    this.endDate,
    this.status = GoalStatus.active,
  });

  final String id;
  final String name;
  final int weeklySessionsTarget;
  final DateTime startDate;
  final DateTime? endDate;
  final GoalStatus status;

  String? get validationError {
    if (name.trim().length < 3 || name.trim().length > 60) {
      return 'El objetivo debe tener entre 3 y 60 caracteres.';
    }
    if (weeklySessionsTarget < 1 || weeklySessionsTarget > 7) {
      return 'La meta semanal debe estar entre 1 y 7 sesiones.';
    }
    if (endDate != null && _day(endDate!).isBefore(_day(startDate))) {
      return 'La fecha de término debe ser igual o posterior al inicio.';
    }
    return null;
  }

  Map<String, Object?> toMap() => {
    'name': name.trim(),
    'weeklySessionsTarget': weeklySessionsTarget,
    'startDate': Timestamp.fromDate(startDate),
    'endDate': endDate == null ? null : Timestamp.fromDate(endDate!),
    'status': status.name,
  };

  factory Goal.fromDocument(String id, Map<String, dynamic> data) {
    final startDate = _readDate(data['startDate']);
    if (startDate == null) {
      throw const FormatException(
        'El objetivo no tiene una fecha de inicio válida.',
      );
    }
    return Goal(
      id: id,
      name: data['name'] is String ? data['name'] as String : '',
      weeklySessionsTarget: data['weeklySessionsTarget'] is num
          ? (data['weeklySessionsTarget'] as num).toInt()
          : 0,
      startDate: startDate,
      endDate: _readDate(data['endDate']),
      status: GoalStatus.values.firstWhere(
        (status) => status.name == data['status'],
        orElse: () => GoalStatus.active,
      ),
    );
  }

  static DateTime? _readDate(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  static DateTime _day(DateTime date) =>
      DateTime(date.year, date.month, date.day);
}

class GoalValidationException implements Exception {
  const GoalValidationException(this.message);

  final String message;

  @override
  String toString() => message;
}
