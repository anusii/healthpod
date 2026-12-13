/// Line chart of heart rate, shaded by its advisory ranges.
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

import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:healthpod/features/charts/utils/heart_rate.dart';
import 'package:healthpod/features/charts/widgets/bp_chart_y_axis.dart';
import 'package:healthpod/features/charts/widgets/chart_date_label.dart';

/// Plots the heart rate of each of [readings] over a background shaded Low,
/// Normal and High, scrolling sideways like the blood pressure chart.

class HeartRateChart extends StatefulWidget {
  const HeartRateChart({super.key, required this.readings});

  /// Survey entries that each record a heart rate, oldest first.

  final List<Map<String, dynamic>> readings;

  @override
  State<HeartRateChart> createState() => _HeartRateChartState();
}

class _HeartRateChartState extends State<HeartRateChart> {
  /// Horizontal room given to each reading before the plot scrolls.

  static const double _readingWidth = 80;

  /// Strip left beneath the plot for the horizontal scrollbar.

  static const double _scrollbarHeight = 12;

  /// Spacing between gridlines and labels, in beats per minute.

  static const double _step = 20;

  final ScrollController _scrollController = ScrollController();

  List<Map<String, dynamic>> get readings => widget.readings;

  List<double> get _rates => readings.map((r) => heartRateOf(r)!).toList();

  /// The scale, from 40 to 140 unless a reading falls outside it.

  double get _bottom => min(40, (_rates.reduce(min) / _step).floor() * _step);
  double get _top => max(140, (_rates.reduce(max) / _step).ceil() * _step);

  @override
  void initState() {
    super.initState();

    // Open on the latest readings, as the blood pressure chart does.

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final plotWidth = max(
              constraints.maxWidth - BPChartYAxis.width,
              readings.length * _readingWidth,
            );

            return Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: _scrollbarHeight),
                  child: BPChartYAxis(
                    builder: _yLabel,
                    bottom: _bottom,
                    top: _top,
                    step: _step,
                  ),
                ),
                Expanded(
                  child: Scrollbar(
                    controller: _scrollController,
                    thumbVisibility: true,
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.only(bottom: _scrollbarHeight),
                      child: SizedBox(
                        width: plotWidth,
                        child: LineChart(_chartData(theme)),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// A dashed boundary between two ranges, named on the side of [label].

  HorizontalLine _boundary(double y, Color colour, String label, bool above) =>
      HorizontalLine(
        y: y,
        color: colour,
        strokeWidth: 1.5,
        dashArray: [5, 5],
        label: HorizontalLineLabel(
          show: true,
          alignment: above ? Alignment.topRight : Alignment.bottomRight,
          style: TextStyle(color: colour, fontWeight: FontWeight.bold),
          labelResolver: (_) => label,
        ),
      );

  LineChartData _chartData(ThemeData theme) {
    final colours = theme.colorScheme;
    final low = colours.tertiary;
    final normal = Colors.green;
    final high = colours.error;

    return LineChartData(
      backgroundColor: colours.surface,

      // 20261130 gjw The advisory ranges are shaded behind the line, so each
      // reading is seen against where it falls.

      rangeAnnotations: RangeAnnotations(
        horizontalRangeAnnotations: [
          HorizontalRangeAnnotation(
            y1: _bottom,
            y2: heartRateLow,
            color: low.withValues(alpha: 0.08),
          ),
          HorizontalRangeAnnotation(
            y1: heartRateLow,
            y2: heartRateHigh,
            color: normal.withValues(alpha: 0.08),
          ),
          HorizontalRangeAnnotation(
            y1: heartRateHigh,
            y2: _top,
            color: high.withValues(alpha: 0.08),
          ),
        ],
      ),
      extraLinesData: ExtraLinesData(
        horizontalLines: [
          _boundary(heartRateHigh, high, 'High', true),
          _boundary(heartRateLow, low, 'Low', false),
        ],
      ),
      lineTouchData: LineTouchData(
        touchTooltipData: LineTouchTooltipData(
          getTooltipColor: (_) => colours.surfaceContainerHighest,
          tooltipBorder: BorderSide(color: colours.outline),
          fitInsideHorizontally: true,
          fitInsideVertically: true,
          getTooltipItems: (spots) => spots.map((spot) {
            final when = DateTime.parse(readings[spot.x.toInt()]['timestamp']);
            return LineTooltipItem(
              'HEART RATE: ${spot.y.round()} bpm (${heartRateBand(spot.y)})\n'
              '🕒 ${DateFormat('dd MMMM y h:mm a').format(when)}',
              TextStyle(
                color: colours.onSurfaceVariant,
                fontWeight: FontWeight.w500,
                height: 1.8,
              ),
              textAlign: TextAlign.left,
            );
          }).toList(),
        ),
      ),
      gridData: FlGridData(
        horizontalInterval: _step,
        verticalInterval: 1,
        getDrawingHorizontalLine: (_) => _gridLine(theme),
        getDrawingVerticalLine: (_) => _gridLine(theme),
      ),
      titlesData: FlTitlesData(
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: BPChartYAxis.dateHeight,
            interval: 1,
            getTitlesWidget: (value, meta) =>
                buildChartDateLabel(readings, value, theme),
          ),
        ),
        leftTitles: const AxisTitles(),
        rightTitles: const AxisTitles(),
        topTitles: const AxisTitles(),
      ),
      borderData: FlBorderData(
        show: true,
        border: Border.all(color: theme.dividerColor),
      ),
      minX: -0.5,
      maxX: max(1, readings.length - 1) + 0.5,
      minY: _bottom,
      maxY: _top,
      lineBarsData: [
        LineChartBarData(
          spots: [
            for (var i = 0; i < readings.length; i++)
              FlSpot(i.toDouble(), _rates[i]),
          ],
          isCurved: true,
          preventCurveOverShooting: true,
          color: Colors.red.shade400,
          barWidth: 3,
          dotData: FlDotData(
            getDotPainter: (spot, percent, bar, index) => FlDotCirclePainter(
              radius: 6,
              color: colours.surface,
              strokeWidth: 3,
              strokeColor: Colors.red.shade400,
            ),
          ),
        ),
      ],
    );
  }

  FlLine _gridLine(ThemeData theme) => FlLine(
        color: theme.colorScheme.outline.withValues(alpha: 0.3),
        strokeWidth: 0.5,
        dashArray: [5, 5],
      );

  Widget _yLabel(double value, ThemeData theme) => Padding(
        padding: const EdgeInsets.only(right: 8.0),
        child: Text(
          value.toInt().toString(),
          style: theme.textTheme.bodyMedium?.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      );
}
