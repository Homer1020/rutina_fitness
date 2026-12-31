import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rutina_fitness/features/planner/data/planner_repository.dart';
import 'package:rutina_fitness/features/planner/domain/plan.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late FirestorePlannerRepository repository;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    repository = FirestorePlannerRepository(
      uid: 'user-a',
      firestore: firestore,
    );
  });

  test('monthly and weekly ranges return the same scheduled session', () async {
    final lastDecemberDay = await repository.schedule(
      PlanSession(
        id: '',
        routineId: 'routine-a',
        scheduledDate: DateTime(2026, 12, 31),
      ),
    );
    await repository.schedule(
      PlanSession(
        id: '',
        routineId: 'routine-b',
        scheduledDate: DateTime(2027, 1, 1),
      ),
    );
    await repository.schedule(
      PlanSession(
        id: '',
        routineId: 'routine-c',
        scheduledDate: DateTime(2027, 1, 5),
      ),
    );

    final december = await repository
        .watchPlan(
          PlanRange(start: DateTime(2026, 12, 1), end: DateTime(2027, 1, 1)),
        )
        .first;
    final crossMonthWeek = await repository
        .watchPlan(
          PlanRange(start: DateTime(2026, 12, 28), end: DateTime(2027, 1, 4)),
        )
        .first;

    expect(december.sessions.map((session) => session.routineId), [
      'routine-a',
    ]);
    expect(crossMonthWeek.sessions.map((session) => session.routineId), [
      'routine-a',
      'routine-b',
    ]);
    expect(
      crossMonthWeek.sessions.any(
        (session) => session.id == lastDecemberDay.id,
      ),
      isTrue,
    );
    expect(december.sessionsOn(DateTime(2026, 12, 31)), hasLength(1));
  });

  test('validates, persists, and deletes scheduled sessions', () async {
    await expectLater(
      repository.schedule(
        PlanSession(
          id: '',
          routineId: '../outside',
          scheduledDate: DateTime(2026, 12, 30),
        ),
      ),
      throwsA(isA<PlanSessionValidationException>()),
    );

    final session = await repository.schedule(
      PlanSession(
        id: '',
        routineId: 'routine-a',
        scheduledDate: DateTime(2026, 12, 30, 18, 30),
        goalId: 'goal-a',
      ),
    );
    final plan = await repository
        .watchPlan(
          PlanRange(start: DateTime(2026, 12, 1), end: DateTime(2027, 1, 1)),
        )
        .first;

    expect(plan.sessions, hasLength(1));
    expect(plan.sessions.single.goalId, 'goal-a');
    expect(plan.sessions.single.scheduledDate.hour, 0);

    await repository.delete(session.id);
    expect(
      (await repository
              .watchPlan(
                PlanRange(
                  start: DateTime(2026, 12, 1),
                  end: DateTime(2027, 1, 1),
                ),
              )
              .first)
          .sessions,
      isEmpty,
    );
  });

  test(
    'deletes only orphaned sessions within the requested calendar range',
    () async {
      await repository.schedule(
        PlanSession(
          id: '',
          routineId: 'routine-a',
          scheduledDate: DateTime(2026, 12, 12),
        ),
      );
      await repository.schedule(
        PlanSession(
          id: '',
          routineId: 'deleted-routine',
          scheduledDate: DateTime(2026, 12, 13),
        ),
      );
      await repository.schedule(
        PlanSession(
          id: '',
          routineId: 'deleted-routine',
          scheduledDate: DateTime(2027, 1, 2),
        ),
      );

      final deletedCount = await repository.deleteOrphanedSessions(
        PlanRange(start: DateTime(2026, 12, 1), end: DateTime(2027, 1, 1)),
        {'routine-a'},
      );
      final remaining = await repository
          .watchPlan(
            PlanRange(start: DateTime(2026, 12, 1), end: DateTime(2027, 1, 3)),
          )
          .first;

      expect(deletedCount, 1);
      expect(remaining.sessions.map((session) => session.routineId), [
        'routine-a',
        'deleted-routine',
      ]);
    },
  );
}
