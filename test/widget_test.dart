import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:routinemate/data/models/routine_completion_model.dart';
import 'package:routinemate/data/models/routine_item_model.dart';
import 'package:routinemate/data/schemas/firestore_schema.dart';
import 'package:routinemate/main.dart';

void main() {
  testWidgets('RoutineMate welcome screen renders', (tester) async {
    await tester.pumpWidget(const Lab11App());

    expect(find.text('RoutineMate'), findsOneWidget);
    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
  });

  testWidgets('Sign in opens navigable Today screen', (tester) async {
    await tester.pumpWidget(const Lab11App());

    await tester.enterText(
      find.byKey(const Key('emailField')),
      'student@uetpeshawar.edu.pk',
    );
    await tester.enterText(
      find.byKey(const Key('passwordField')),
      'student123',
    );
    await tester.tap(find.text('Sign In'));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Today'), findsWidgets);
    expect(find.text('All Routines'), findsOneWidget);
    expect(find.text('Progress'), findsOneWidget);
  });

  testWidgets('Empty sign-in fields show validation feedback', (tester) async {
    await tester.pumpWidget(const Lab11App());

    await tester.enterText(find.byKey(const Key('emailField')), '');
    await tester.enterText(find.byKey(const Key('passwordField')), '');
    await tester.tap(find.text('Sign In'));
    await tester.pump();

    expect(find.text('University email is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
  });

  test('RoutineItemModel round-trips with FirestoreSchema', () {
    const item = RoutineItemModel(
      id: 'r1',
      userId: 'u1',
      title: 'CS-314 Lecture',
      time: '08:30 AM',
      repeatDays: ['Mon', 'Wed'],
      category: 'Study',
    );

    final map = item.toMap();
    expect(map[FirestoreSchema.routineTitle], 'CS-314 Lecture');

    final decoded = RoutineItemModel.fromMap('r1', map);
    expect(decoded.userId, 'u1');
    expect(decoded.repeatDays, ['Mon', 'Wed']);
    expect(decoded.isActive, true);
  });

  test('RoutineCompletionModel round-trips with FirestoreSchema', () {
    const record = RoutineCompletionModel(
      id: 'c1',
      routineId: 'r1',
      userId: 'u1',
      date: '2026-12-01',
      isDone: true,
    );

    final map = record.toMap();
    expect(map[FirestoreSchema.completionIsDone], true);

    final decoded = RoutineCompletionModel.fromMap('c1', map);
    expect(decoded.routineId, 'r1');
    expect(decoded.date, '2026-12-01');
  });
}
