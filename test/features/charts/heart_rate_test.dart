/// Tests for heart rate readings, their ranges, and the Heart tab section.
//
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
///
/// Authors: Graham Williams

library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:healthpod/features/charts/utils/heart_rate.dart';
import 'package:healthpod/features/charts/widgets/heart_rate_section.dart';

Map<String, dynamic> entry(int day, Object? heartRate) => {
      'timestamp': DateTime(2026, 11, day, 9).toIso8601String(),
      'responses': {'systolic': 120, 'diastolic': 80, 'heart_rate': heartRate},
    };

void main() {
  test('reads a heart rate given as a number or a numeric string', () {
    expect(heartRateOf(entry(1, 72)), 72);
    expect(heartRateOf(entry(1, ' 65 ')), 65);
    expect(heartRateOf(entry(1, null)), isNull);
    expect(heartRateOf(entry(1, 0)), isNull);
    expect(heartRateOf(entry(1, 'fast')), isNull);
  });

  test('keeps only the entries with a heart rate, in order', () {
    final kept =
        heartRateReadings([entry(1, 70), entry(2, null), entry(3, 90)]);

    expect(kept.map(heartRateOf), [70, 90]);
  });

  test('places a reading in its advisory range', () {
    expect(heartRateBand(45), 'Low');
    expect(heartRateBand(59), 'Low');
    expect(heartRateBand(60), 'Normal');
    expect(heartRateBand(100), 'Normal');
    expect(heartRateBand(101), 'High');
  });

  testWidgets('summarises the readings beneath the chart', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: HeartRateSection(
              surveyData: [entry(1, 50), entry(2, 70), entry(3, 110)],
              chartHeight: 300,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Heart Rate'), findsOneWidget);
    expect(find.text('77 bpm'), findsOneWidget);
    expect(find.text('50 bpm'), findsOneWidget);
    expect(find.text('110 bpm'), findsOneWidget);
    expect(find.text('1 of 3 readings'), findsOneWidget);
  });

  testWidgets('shows nothing when no reading has a heart rate', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HeartRateSection(
            surveyData: [entry(1, null)],
            chartHeight: 300,
          ),
        ),
      ),
    );

    expect(find.text('Heart Rate'), findsNothing);
  });
}
