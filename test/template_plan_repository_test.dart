import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rutina_fitness/features/goals/domain/goal.dart';
import 'package:rutina_fitness/features/goals/domain/goal_templates.dart';
import 'package:rutina_fitness/features/planner/data/template_plan_repository.dart';
import 'package:rutina_fitness/features/planner/domain/plan.dart';
import 'package:rutina_fitness/features/routines/domain/routine.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late FirestoreTemplatePlanRepository repository;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    repository = FirestoreTemplatePlanRepository(
      uid: 'user-a',
      firestore: firestore,
    );
  });

  test(
    'creates an objective, its routines, and all repeated sessions',
    () async {
      final template = goalTemplates.singleWhere(
        (item) => item.id == 'five-sessions',
      );
      final startDate = DateTime(2026, 12, 30);

      final result = await repository.createPlan(
        template: template,
        goalName: '  Fuerza y constancia  ',
        startDate: startDate,
        weeks: 2,
      );

      expect(result.goal.name, 'Fuerza y constancia');
      expect(result.goal.weeklySessionsTarget, 5);
      expect(result.goal.startDate, startDate);
      expect(result.goal.endDate, DateTime(2027, 1, 12));
      expect(result.routines, hasLength(5));
      expect(result.sessions, hasLength(10));
      expect(
        result.routines.every((routine) => routine.goalId == result.goal.id),
        isTrue,
      );
      expect(
        result.sessions.every((session) => session.goalId == result.goal.id),
        isTrue,
      );
      expect(
        result.sessions.every(
          (session) => !session.scheduledDate.isBefore(startDate),
        ),
        isTrue,
      );
      expect(
        result.routines.every((routine) => routine.exercises.isNotEmpty),
        isTrue,
      );

      final goals = await firestore.collection('users/user-a/goals').get();
      final routines = await firestore
          .collection('users/user-a/routines')
          .get();
      final sessions = await firestore.collection('users/user-a/plans').get();
      expect(goals.docs, hasLength(1));
      expect(routines.docs, hasLength(5));
      expect(sessions.docs, hasLength(10));
      expect(
        routines.docs.every(
          (document) =>
              Routine.fromDocument(document.id, document.data()).goalId ==
              result.goal.id,
        ),
        isTrue,
      );
      expect(
        sessions.docs.every(
          (document) =>
              PlanSession.fromDocument(document.id, document.data()).goalId ==
              result.goal.id,
        ),
        isTrue,
      );
      expect(
        Goal.fromDocument(goals.docs.single.id, goals.docs.single.data()).name,
        'Fuerza y constancia',
      );
    },
  );

  test('rejects invalid duration without creating any documents', () async {
    await expectLater(
      repository.createPlan(
        template: goalTemplates.first,
        goalName: 'Rutina inicial',
        startDate: DateTime(2026, 12, 30),
        weeks: 13,
      ),
      throwsA(isA<TemplatePlanValidationException>()),
    );

    expect(
      (await firestore.collection('users/user-a/goals').get()).docs,
      isEmpty,
    );
    expect(
      (await firestore.collection('users/user-a/routines').get()).docs,
      isEmpty,
    );
    expect(
      (await firestore.collection('users/user-a/plans').get()).docs,
      isEmpty,
    );
  });
}
