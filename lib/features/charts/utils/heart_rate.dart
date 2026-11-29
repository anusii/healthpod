/// Heart rate readings and their advisory ranges.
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

import 'package:healthpod/constants/blood_pressure_survey.dart';

/// Below this resting heart rate, in beats per minute, is low (bradycardia).

const double heartRateLow = 60;

/// Above this resting heart rate, in beats per minute, is high (tachycardia).

const double heartRateHigh = 100;

/// The heart rate recorded with [entry], or null when there is none.

double? heartRateOf(Map<String, dynamic> entry) {
  final responses = entry['responses'];
  if (responses is! Map) return null;

  final value = num.tryParse(
    '${responses[HealthSurveyConstants.fieldHeartRate]}'.trim(),
  );

  return value != null && value > 0 ? value.toDouble() : null;
}

/// The entries of [surveyData] that record a heart rate, in the same order.

List<Map<String, dynamic>> heartRateReadings(
  List<Map<String, dynamic>> surveyData,
) =>
    surveyData.where((entry) => heartRateOf(entry) != null).toList();

/// The advisory range a resting heart rate of [bpm] falls in.
///
/// 20261130 gjw The adult resting ranges used by the American Heart
/// Association and the Heart Foundation. A fit adult's resting rate is often
/// below 60, so Low is not in itself a concern.

String heartRateBand(double bpm) => bpm < heartRateLow
    ? 'Low'
    : bpm > heartRateHigh
        ? 'High'
        : 'Normal';
