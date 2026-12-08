/// Platform-independent statistics for one user's decrypted BP records.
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

///
/// The validation bounds and one-decimal presentation match the default
/// Python bp_analyser configuration. This module does not read a Pod.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:healthpod/constants/blood_pressure_survey.dart';

/// Valid count, sum and unrounded mean. An empty measure has a null mean.
class LocalMeasure {
  const LocalMeasure({
    required this.count,
    required this.sum,
    required this.average,
  });

  final int count;

  /// The sum represented as a double; zero for an empty measure.
  final double sum;

  /// The binary64 mean, without presentation rounding.
  final double? average;

  /// One-decimal presentation matching the Python local analyser.
  double? get displayAverage =>
      average == null ? null : _roundOneDecimal(average!);
}

/// Summary of accepted and rejected records for one user.
class LocalBPSummary {
  const LocalBPSummary({
    required this.observationCount,
    required this.skippedCount,
    required this.systolic,
    required this.diastolic,
    required this.heartRate,
  });

  final int observationCount;
  final int skippedCount;
  final LocalMeasure systolic;
  final LocalMeasure diastolic;
  final LocalMeasure heartRate;
}

/// Summarise decoded JSON objects or decrypted JSON strings, one per record.
///
/// Invalid BP records are skipped. Missing or invalid heart rate affects only
/// its own count. Timestamps do not filter records: Python's default window is
/// disabled and its local summary does not return timestamps.
/// Numeric strings accept ASCII digits (including exponents and separators);
/// unlike Python's float(), Unicode decimal digits are not currently parsed.
LocalBPSummary summariseLocalBP(Iterable<Object?> records) {
  final systolic = _Accumulator();
  final diastolic = _Accumulator();
  final heartRate = _Accumulator();
  var skipped = 0;

  for (final record in records) {
    Object? decoded = record;
    if (record is String) {
      try {
        decoded = jsonDecode(record);
      } on FormatException {
        skipped++;
        continue;
      }
    }
    if (decoded is! Map) {
      skipped++;
      continue;
    }
    final nested = decoded['responses'];
    final fields = nested is Map ? nested : decoded;
    final upper = _number(fields[HealthSurveyConstants.fieldSystolic]);
    final lower = _number(fields[HealthSurveyConstants.fieldDiastolic]);
    if (!_inRange(upper, 40, 300) || !_inRange(lower, 20, 200)) {
      skipped++;
      continue;
    }
    systolic.add(upper!);
    diastolic.add(lower!);
    final pulse = _number(fields[HealthSurveyConstants.fieldHeartRate]);
    if (_inRange(pulse, 20, 250)) heartRate.add(pulse!);
  }

  return LocalBPSummary(
    observationCount: systolic.count,
    skippedCount: skipped,
    systolic: systolic.measure(),
    diastolic: diastolic.measure(),
    heartRate: heartRate.measure(),
  );
}

final _numberPattern = RegExp(
  r'^[+-]?(?:(?:[0-9](?:_?[0-9])*(?:\.(?:[0-9](?:_?[0-9])*)?)?)|(?:\.[0-9](?:_?[0-9])*))(?:[eE][+-]?[0-9](?:_?[0-9])*)?$',
);

double? _number(Object? value) {
  if (value is num) return value.toDouble();
  if (value is! String) return null;
  final text = value.trim();
  if (!_numberPattern.hasMatch(text)) return null;
  return double.tryParse(text.replaceAll('_', ''));
}

bool _inRange(double? value, double minimum, double maximum) =>
    value != null && value.isFinite && value >= minimum && value <= maximum;

/// Python statistics.mean sums exact binary float values before dividing.
/// Every accepted value is between 20 and 300, so multiplying it by 2^48
/// yields an exact integer. Accumulation uses BigInt to avoid order-dependent
/// floating-point error at display rounding boundaries.
class _Accumulator {
  static const _scale = 281474976710656.0; // 2^48
  BigInt _sum = BigInt.zero;
  int count = 0;

  void add(double value) {
    _sum += BigInt.from(value * _scale);
    count++;
  }

  LocalMeasure measure() {
    if (count == 0) {
      return const LocalMeasure(count: 0, sum: 0, average: null);
    }
    final divisor = BigInt.from(count);
    // Quantise the exact mean to a binary64 value, using ties-to-even.
    var exponent = _sum.bitLength - divisor.bitLength - 48;
    if (_sum < (divisor << (48 + exponent))) exponent--;
    final shift = exponent - 4;
    final unit = divisor << shift;
    final quotient = _roundRatio(_sum, unit);
    final mean = quotient.toDouble() * (1 << shift) / _scale;
    return LocalMeasure(
      count: count,
      sum: _sum.toDouble() / _scale,
      average: mean,
    );
  }
}

BigInt _roundRatio(BigInt numerator, BigInt denominator) {
  var quotient = numerator ~/ denominator;
  final twiceRemainder = (numerator % denominator) * BigInt.two;
  if (twiceRemainder > denominator ||
      (twiceRemainder == denominator && quotient.isOdd)) {
    quotient += BigInt.one;
  }
  return quotient;
}

/// Round the exact binary64 value to one decimal like Python's round(x, 1).
double _roundOneDecimal(double value) {
  final bytes = ByteData(8)..setFloat64(0, value);
  final high = bytes.getUint32(0);
  final low = bytes.getUint32(4);
  final exponent = ((high >> 20) & 0x7ff) - 1023 - 52;
  final significand = (BigInt.one << 52) |
      (BigInt.from(high & 0xfffff) << 32) |
      BigInt.from(low);
  final scaled = significand * BigInt.from(10);
  final rounded = exponent >= 0
      ? scaled << exponent
      : _roundRatio(scaled, BigInt.one << -exponent);
  return rounded.toDouble() / 10;
}
