/// Tests for the activity model and the activity diary list.
///
/// Copyright (C) 2026, Software Innovation Institute, ANU.
///
/// Licensed under the GNU General Public License, Version 3 (the "License").
///
/// License: https://opensource.org/license/gpl-3-0.
//
// This program is free software: you can redistribute it and/or modify it under
// the terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version.
//
// This program is distributed in the hope that it will be useful, but WITHOUT
// ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS
// FOR A PARTICULAR PURPOSE.  See the GNU General Public License for more
// details.
//
// You should have received a copy of the GNU General Public License along with
// this program.  If not, see <https://opensource.org/license/gpl-3-0>.

library;

import 'package:emacs_text_field/emacs_text_field.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:healthpod/features/activity/models/activity.dart';
import 'package:healthpod/features/activity/widgets/activity_edit_dialog.dart';
import 'package:healthpod/features/activity/widgets/activity_list.dart';

void main() {
  group('Activity JSON', () {
    test('reads the fields nested under responses', () {
      final activity = Activity.fromJson(
        {
          'timestamp': '2026-12-08T10:00:00.000',
          'responses': {
            'date': '2026-12-07T09:30:00.000',
            'title': 'Walk',
            'location': 'Lake',
            'notes': 'Sunny',
          },
        },
        sourceFile: 'activity_x.json.enc.ttl',
      );
      expect(activity.date, DateTime(2026, 12, 7, 9, 30));
      expect(activity.title, 'Walk');
      expect(activity.location, 'Lake');
      expect(activity.notes, 'Sunny');
      expect(activity.sourceFile, 'activity_x.json.enc.ttl');
    });

    test('optional fields default to empty and round trip', () {
      final activity = Activity.fromJson({
        'responses': {'date': '2026-12-07T09:30:00.000', 'title': 'Swim'},
      });
      expect(activity.location, '');
      expect(activity.notes, '');
      expect(activity.tags, isEmpty);
      final again = Activity.fromJson(activity.toJson());
      expect(again.date, activity.date);
      expect(again.title, 'Swim');
    });

    test('tags round trip', () {
      final activity = Activity(
        date: DateTime(2026, 12, 7),
        title: 'Physio',
        tags: ['Knee', 'Clinic'],
      );
      expect(Activity.fromJson(activity.toJson()).tags, ['Knee', 'Clinic']);
    });

    test('a missing date throws', () {
      expect(
        () => Activity.fromJson({
          'responses': {'title': 'Swim'},
        }),
        throwsFormatException,
      );
    });
  });

  group('ActivityList', () {
    Future<void> pump(
      WidgetTester tester, {
      DateTime? selectedDay,
      List<Activity> items = const [],
      VoidCallback? onShowMonth,
      ValueChanged<Activity>? onEdit,
    }) =>
        tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ActivityList(
                loading: false,
                monthName: 'December',
                selectedDay: selectedDay,
                items: items,
                onShowMonth: onShowMonth ?? () {},
                onEdit: onEdit ?? (_) {},
              ),
            ),
          ),
        );

    testWidgets('shows the month heading and empty message', (tester) async {
      await pump(tester);
      expect(find.text('Activities in December'), findsOneWidget);
      expect(find.text('No activities in December.'), findsOneWidget);
      expect(find.text('Show month'), findsNothing);
    });

    testWidgets('lists an activity with its time and location', (
      tester,
    ) async {
      await pump(
        tester,
        items: [
          Activity(
            date: DateTime(2026, 12, 7, 9, 30),
            title: 'Walk',
            location: 'Lake',
          ),
        ],
      );
      expect(find.text('Walk'), findsOneWidget);
      expect(find.text('7 Dec, 9:30 AM · Lake'), findsOneWidget);
    });

    testWidgets('a selected day offers Show month', (tester) async {
      var shown = false;
      await pump(
        tester,
        selectedDay: DateTime(2026, 12, 7),
        onShowMonth: () => shown = true,
      );
      expect(find.text('Activities on 7 Dec'), findsOneWidget);
      expect(find.text('No activities on this day.'), findsOneWidget);
      await tester.tap(find.text('Show month'));
      expect(shown, isTrue);
    });

    testWidgets('Edit passes the activity to onEdit', (tester) async {
      final walk = Activity(date: DateTime(2026, 12, 7, 9, 30), title: 'Walk');
      Activity? edited;
      await pump(tester, items: [walk], onEdit: (a) => edited = a);
      await tester.tap(find.byIcon(Icons.edit));
      expect(edited, same(walk));
    });
  });

  group('ActivityEditDialog', () {
    final walk = Activity(
      date: DateTime(2026, 12, 7, 9, 30),
      title: 'Walk',
      location: 'Lake',
      tags: ['Outdoors'],
    );

    // A tall view, so that the whole dialog is on screen to be tapped.

    Future<void> pump(WidgetTester tester) {
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      return tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ActivityEditDialog(
              activity: walk,
              tags: const ['Outdoors', 'Physio'],
            ),
          ),
        ),
      );
    }

    TextButton save(WidgetTester tester) =>
        tester.widget<TextButton>(find.widgetWithText(TextButton, 'Save'));

    testWidgets('Save is disabled until a change is made', (tester) async {
      final notes = find.descendant(
        of: find.byType(EmacsTextField),
        matching: find.byType(TextField),
      );

      await pump(tester);
      expect(save(tester).onPressed, isNull);
      await tester.enterText(notes, 'Good');
      await tester.pump();
      expect(save(tester).onPressed, isNotNull);
      await tester.enterText(notes, '');
      await tester.pump();
      expect(save(tester).onPressed, isNull);
    });

    testWidgets('adding and removing a tag enables then disables Save', (
      tester,
    ) async {
      await pump(tester);
      expect(find.text('Outdoors'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Add a tag'),
        'Gym',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(find.text('Gym'), findsOneWidget);
      expect(save(tester).onPressed, isNotNull);
      await tester.tap(find.byTooltip('Remove "Gym"'));
      await tester.pump();
      expect(find.text('Gym'), findsNothing);
      expect(save(tester).onPressed, isNull);
    });

    testWidgets('an empty title shows an error and disables Save', (
      tester,
    ) async {
      await pump(tester);
      await tester.enterText(find.widgetWithText(TextField, 'What'), ' ');
      await tester.pump();
      expect(find.text('Please name the activity.'), findsOneWidget);
      expect(save(tester).onPressed, isNull);
    });
  });
}
