/// Date labels beneath the charts on the Heart tab.
///
/// Copyright (C) 2025, Software Innovation Institute, ANU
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
/// Authors: Ashley Tang, Tony Chen

library;

import 'package:intl/intl.dart';
import 'package:markdown_tooltip/markdown_tooltip.dart';
import 'package:material_ui/material_ui.dart';

import 'package:healthpod/utils/get_month_abbrev.dart';

/// Builds the date label beneath observation [value] of [surveyData].
///
/// Shared by the charts on the Heart tab, so that their dates read alike.

Widget buildChartDateLabel(
  List<Map<String, dynamic>> surveyData,
  double value,
  ThemeData theme,
) {
  final index = value.toInt();
  if (index >= 0 && index < surveyData.length && value == index.toDouble()) {
    final date = DateTime.parse(surveyData[index]['timestamp']);
    final previous =
        index == 0 ? null : DateTime.parse(surveyData[index - 1]['timestamp']);

    // Show year if this is first data point or if year changed from previous
    // point.

    bool showYear = previous == null || previous.year != date.year;

    // Several observations can be recorded on the one day, so label the
    // later ones with their time rather than repeating the date.

    final sameDay = previous != null &&
        previous.year == date.year &&
        previous.month == date.month &&
        previous.day == date.day;

    /// Date label with hover tooltip showing time.

    return Padding(
      padding: const EdgeInsets.all(4.0),
      child: MarkdownTooltip(
        message: '''

          **Time:** ${DateFormat('HH:mm').format(date)}

        ''',
        child: Text(
          sameDay
              ? DateFormat('HH:mm').format(date)
              : '${date.day} ${getMonthAbbrev(date.month)}${showYear ? " '${(date.year % 100).toString().padLeft(2, '0')}" : ""}',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: sameDay ? Colors.grey[500] : theme.colorScheme.onSurface,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
  return const Text('');
}
