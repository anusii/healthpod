/// Tests for local blood pressure statistics.
///
/// Copyright (C) 2026, Software Innovation Institute, ANU
///
/// Licensed under the GNU General Public License, Version 3 (the "License");
///
/// License: https://opensource.org/license/gpl-3-0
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

import 'package:test/test.dart';

import 'package:healthpod/features/bp/analyser/local_statistics.dart';

void main() {
  group('local blood pressure statistics', () {
    test('simple float accumulation can change a displayed result', () {
      final values = [40.0, 120.35, 300.0];
      final result = summariseLocalBP(
        values.map((v) => {'systolic': v, 'diastolic': 80}),
      );
      final ordinary = values.reduce((a, b) => a + b) / values.length;
      expect(ordinary, 153.45000000000002);
      expect(result.systolic.average, 153.45);
      expect(ordinary.toStringAsFixed(1), '153.5');
      expect(result.systolic.displayAverage, 153.4);
    });
    test('supports nested, flat, numeric strings and missing heart rate', () {
      final result = summariseLocalBP([
        {
          'timestamp': 'not a date',
          'responses': {'systolic': 120, 'diastolic': 80, 'heart_rate': 60},
        },
        '{"timestamp":"2026-01-02","responses":{"systolic":"130","diastolic":"90"}}',
        {'systolic': '1_40', 'diastolic': 85, 'heart_rate': 80},
      ]);
      expect(result.observationCount, 3);
      expect(result.skippedCount, 0);
      expect(result.systolic.average, 130);
      expect(result.systolic.count, 3);
      expect(result.diastolic.average, 85);
      expect(result.diastolic.count, 3);
      expect(result.heartRate.count, 2);
      expect(result.heartRate.average, 70);
    });

    test('empty and invalid records are counted and have no averages', () {
      final empty = summariseLocalBP([]);
      expect(empty.observationCount, 0);
      expect(empty.skippedCount, 0);
      expect(empty.systolic.average, isNull);
      expect(empty.systolic.displayAverage, isNull);
      expect(empty.systolic.sum, 0);
      expect(empty.heartRate.count, 0);
      final invalid = summariseLocalBP([
        null,
        '{bad',
        '[]',
        [],
        {'systolic': true, 'diastolic': 80},
        {'systolic': 39.9, 'diastolic': 80},
        {'systolic': 120, 'diastolic': 200.1},
        {'systolic': 'NaN', 'diastolic': 80},
      ]);
      expect(invalid.observationCount, 0);
      expect(invalid.skippedCount, 8);
      final unicode = summariseLocalBP([
        {'systolic': '١٢٠', 'diastolic': 80},
      ]);
      expect(unicode.skippedCount, 1);
    });

    test('bounds are inclusive and invalid heart rate is excluded alone', () {
      final result = summariseLocalBP([
        {'systolic': 40, 'diastolic': 20, 'heart_rate': 20},
        {'systolic': 300, 'diastolic': 200, 'heart_rate': 250},
        {'systolic': 120, 'diastolic': 80, 'heart_rate': 250.01},
        {'systolic': 120, 'diastolic': 80, 'heart_rate': 'invalid'},
      ]);
      expect(result.observationCount, 4);
      expect(result.systolic.count, 4);
      expect(result.diastolic.count, 4);
      expect(result.systolic.average, 145);
      expect(result.diastolic.average, 95);
      expect(result.heartRate.count, 2);
      expect(result.heartRate.average, 135);
    });

    test('rounds the binary mean like Python round(value, 1)', () {
      LocalBPSummary single(double value) => summariseLocalBP([
            {'systolic': value, 'diastolic': 80},
          ]);
      expect(single(125.25).systolic.average, 125.25);
      expect(single(125.25).systolic.sum, 125.25);
      expect(single(125.25).systolic.displayAverage, 125.2);
      expect(single(125.75).systolic.displayAverage, 125.8);
      expect(single(125.35).systolic.displayAverage, 125.3);
      expect(single(125.15).systolic.displayAverage, 125.2);
      final mean = summariseLocalBP([
        {'systolic': 120.1, 'diastolic': 80},
        {'systolic': 120.4, 'diastolic': 80},
      ]);
      expect(mean.systolic.average, 120.25);
      expect(mean.systolic.sum, 240.5);
      expect(mean.systolic.displayAverage, 120.2);
    });

    test('Python-compatible display differs from ordinary Dart formatting', () {
      final values = [
        120.15,
        125.75,
        120.15,
        125.25,
        40.0,
        40.0,
        120.25,
        120.35,
        120.05,
      ];
      final records =
          values.map((value) => {'systolic': value, 'diastolic': 80});
      final result = summariseLocalBP(records);
      expect(125.25.toStringAsFixed(1), '125.3');
      expect(
        summariseLocalBP([
          {'systolic': 125.25, 'diastolic': 80},
        ]).systolic.displayAverage,
        125.2,
      );
      expect(result.systolic.displayAverage, 103.5);
    });
  });
}
