/// Tests for local statistics using the repository sample.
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

import 'dart:io';

import 'package:csv/csv.dart';
import 'package:test/test.dart';

import 'package:healthpod/features/bp/analyser/local_statistics.dart';

void main() {
  test('matches the repository sample export', () {
    final csv = File('integration_test_archive/data/sample_blood_pressure.csv')
        .readAsStringSync();
    final rows = const CsvToListConverter(eol: '\n').convert(csv);
    final records = rows.skip(1).where((row) => row.length >= 4).map(
          (row) => {
            'timestamp': row[0],
            'responses': {
              'systolic': row[1],
              'diastolic': row[2],
              'heart_rate': row[3],
            },
          },
        );
    final result = summariseLocalBP(records);
    expect(result.observationCount, 10);
    expect(result.skippedCount, 0);
    expect(result.systolic.displayAverage, 119.4);
    expect(result.diastolic.displayAverage, 75.9);
    expect(result.heartRate.displayAverage, 72.4);
    final ordinaryMean = records
            .map(
              (record) => ((record['responses']
                      as Map<String, dynamic>)['systolic'] as num)
                  .toDouble(),
            )
            .reduce((a, b) => a + b) /
        result.observationCount;
    expect(ordinaryMean.toStringAsFixed(1), '119.4');
  });
}
