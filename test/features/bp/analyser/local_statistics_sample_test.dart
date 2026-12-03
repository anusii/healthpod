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
