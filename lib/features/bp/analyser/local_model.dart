/// Local analysis snapshots and lifecycle support.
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
// FOR A PARTICULAR PURPOSE. See the GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License along with
// this program. If not, see <https://opensource.org/license/gpl-3-0>.

library;

import 'dart:convert';

import 'package:healthpod/features/bp/analyser/local_statistics.dart';

/// A summary document, not a machine-learning model or a raw observation.
class LocalModel {
  LocalModel({
    required DateTime createdAt,
    required this.summary,
    required this.inputCount,
    required this.unreadableCount,
  }) : createdAt = createdAt.toUtc();

  static const kind = 'healthpod-local-bp-summary';
  static const schemaVersion = 1;
  static const algorithmVersion = 'local-bp-statistics-v1';
  static final _utcStamp = RegExp(
    r'^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(?:\.[0-9]{1,6})?Z$',
  );
  final DateTime createdAt;

  /// Here skippedCount includes both read/JSON failures and invalid BP.
  final LocalBPSummary summary;
  final int inputCount;
  final int unreadableCount;

  factory LocalModel.fromAnalysis({
    required DateTime createdAt,
    required LocalBPSummary summary,
    required int readSkipped,
    required int unreadable,
  }) =>
      LocalModel(
        createdAt: createdAt,
        inputCount:
            summary.observationCount + summary.skippedCount + readSkipped,
        unreadableCount: unreadable,
        summary: LocalBPSummary(
          observationCount: summary.observationCount,
          skippedCount: summary.skippedCount + readSkipped,
          systolic: summary.systolic,
          diastolic: summary.diastolic,
          heartRate: summary.heartRate,
        ),
      );

  Map<String, Object?> toJson() => {
        'kind': kind,
        'schema_version': schemaVersion,
        'algorithm_version': algorithmVersion,
        'created_at': createdAt.toIso8601String(),
        'data_source': 'solid-pod',
        'scope': 'all-readable-pod-blood-pressure-records',
        'input_record_count': inputCount,
        'valid_observation_count': summary.observationCount,
        'skipped_record_count': summary.skippedCount,
        'unreadable_record_count': unreadableCount,
        'systolic': _encodeMeasure(summary.systolic, 'mmHg'),
        'diastolic': _encodeMeasure(summary.diastolic, 'mmHg'),
        'heart_rate': _encodeMeasure(summary.heartRate, 'bpm'),
      };

  static Map<String, Object?> _encodeMeasure(LocalMeasure value, String unit) =>
      {
        'count': value.count,
        'sum': value.sum,
        'average': value.average,
        'unit': unit,
      };

  String encode() => jsonEncode(toJson());

  factory LocalModel.decode(String content) {
    final json = jsonDecode(content);
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Invalid local model document');
    }
    return LocalModel.fromJson(json);
  }

  factory LocalModel.fromJson(Map<String, dynamic> json) {
    if (json['kind'] != kind ||
        json['schema_version'] != schemaVersion ||
        json['algorithm_version'] != algorithmVersion) {
      throw UnsupportedError('Unsupported local model kind or version');
    }
    final stamp = json['created_at'];
    final created =
        stamp is String && stamp.endsWith('Z') && _utcStamp.hasMatch(stamp)
            ? DateTime.tryParse(stamp)
            : null;
    if (created == null ||
        created.toIso8601String().substring(0, 19) !=
            (stamp as String).substring(0, 19) ||
        json['data_source'] != 'solid-pod' ||
        json['scope'] != 'all-readable-pod-blood-pressure-records') {
      throw const FormatException('Invalid model metadata');
    }
    final input = _count(json['input_record_count']);
    final valid = _count(json['valid_observation_count']);
    final skipped = _count(json['skipped_record_count']);
    final unreadable = _count(json['unreadable_record_count']);
    final systolic = _measure(json['systolic'], 'mmHg', 40, 300);
    final diastolic = _measure(json['diastolic'], 'mmHg', 20, 200);
    final heartRate = _measure(json['heart_rate'], 'bpm', 20, 250);
    if (input != valid + skipped ||
        unreadable > skipped ||
        systolic.count != valid ||
        diastolic.count != valid ||
        heartRate.count > valid) {
      throw const FormatException('Inconsistent model counts');
    }
    return LocalModel(
      createdAt: created,
      inputCount: input,
      unreadableCount: unreadable,
      summary: LocalBPSummary(
        observationCount: valid,
        skippedCount: skipped,
        systolic: systolic,
        diastolic: diastolic,
        heartRate: heartRate,
      ),
    );
  }

  static int _count(Object? value) {
    if (value is! int || value < 0 || value > 9007199254740991) {
      throw const FormatException('Invalid model count');
    }
    return value;
  }

  static LocalMeasure _measure(Object? value, String unit, int min, int max) {
    if (value is! Map || value['unit'] != unit) {
      throw const FormatException('Invalid measurement unit');
    }
    final count = _count(value['count']);
    final sum = value['sum'];
    final average = value['average'];
    if (sum is! num ||
        !sum.isFinite ||
        (count == 0
            ? sum != 0 || average != null
            : average is! num ||
                !average.isFinite ||
                average < min ||
                average > max ||
                (sum / count - average).abs() > 1e-10 * max)) {
      throw const FormatException('Invalid measurement values');
    }
    return LocalMeasure(
      count: count,
      sum: sum.toDouble(),
      average: (average as num?)?.toDouble(),
    );
  }

  String describe() {
    String line(String name, LocalMeasure value, String unit) =>
        '$name: ${value.displayAverage == null ? 'No valid values' : '${value.displayAverage!.toStringAsFixed(1)} $unit'} (${value.count} valid)';
    return [
      'Created: ${createdAt.toLocal()}',
      'Source: your Solid Pod only. Device-only records are not included.',
      'Input records: $inputCount',
      'Valid blood pressure records: ${summary.observationCount}',
      'Unreadable or invalid records skipped: ${summary.skippedCount}',
      'Unreadable records: $unreadableCount',
      line('Systolic', summary.systolic, 'mmHg'),
      line('Diastolic', summary.diastolic, 'mmHg'),
      line('Heart rate', summary.heartRate, 'bpm'),
    ].join('\n\n');
  }
}
