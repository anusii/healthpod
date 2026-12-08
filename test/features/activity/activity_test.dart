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

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:healthpod/features/activity/models/activity.dart';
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
      final again = Activity.fromJson(activity.toJson());
      expect(again.date, activity.date);
      expect(again.title, 'Swim');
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
  });
}
