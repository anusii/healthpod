/// The heart rate part of the Heart tab, beneath the blood pressure chart.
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

import 'package:markdown_tooltip/markdown_tooltip.dart';
import 'package:material_ui/material_ui.dart';

import 'package:healthpod/features/charts/utils/heart_rate.dart';
import 'package:healthpod/features/charts/widgets/heart_rate_chart.dart';
import 'package:healthpod/features/visualise/stat_item.dart';

/// A heading explaining the advisory ranges, the [HeartRateChart], and the
/// average, lowest and highest heart rate with how many readings were in the
/// normal range.

class HeartRateSection extends StatelessWidget {
  const HeartRateSection({
    super.key,
    required this.surveyData,
    required this.chartHeight,
  });

  /// All the blood pressure entries; those without a heart rate are skipped.

  final List<Map<String, dynamic>> surveyData;

  /// The height given to the chart.

  final double chartHeight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final readings = heartRateReadings(surveyData);

    if (readings.isEmpty) return const SizedBox.shrink();

    final rates = readings.map((r) => heartRateOf(r)!).toList();
    final average = rates.reduce((a, b) => a + b) / rates.length;
    final normal = rates.where((r) => heartRateBand(r) == 'Normal').length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: MarkdownTooltip(
            message: '''

**Heart Rate**

Your resting heart rate, in beats per minute, recorded with each blood
pressure reading. The shading shows the advisory ranges for an adult at
rest:

* **High:** above ${heartRateHigh.round()} bpm (tachycardia).

* **Normal:** ${heartRateLow.round()} to ${heartRateHigh.round()} bpm.

* **Low:** below ${heartRateLow.round()} bpm (bradycardia). Common and
healthy in fit people, but worth raising with your doctor if you feel
dizzy, faint or short of breath.

Talk to your doctor about readings that are often outside the normal range.

''',
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Heart Rate',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.info_outline,
                  color: theme.colorScheme.onSurfaceVariant,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
        SizedBox(
          height: chartHeight,
          child: HeartRateChart(readings: readings),
        ),
        const SizedBox(height: 16),
        Card(
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Center(
              child: Wrap(
                alignment: WrapAlignment.center,
                children: [
                  StatItem(label: 'Average', value: '${average.round()} bpm'),
                  StatItem(
                    label: 'Min',
                    value:
                        '${rates.reduce((a, b) => a < b ? a : b).round()} bpm',
                  ),
                  StatItem(
                    label: 'Max',
                    value:
                        '${rates.reduce((a, b) => a > b ? a : b).round()} bpm',
                  ),
                  StatItem(
                    label: 'Normal',
                    value: '$normal of ${rates.length} readings',
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
