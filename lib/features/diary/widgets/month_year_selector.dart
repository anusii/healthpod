/// Month and year selector bar for the appointments calendar.
///
/// Copyright (C) 2024-2026, Software Innovation Institute, ANU.
///
/// Licensed under the GNU General Public License, Version 3 (the "License").
///
/// License: https://opensource.org/license/gpl-3-0.

library;

import 'package:intl/intl.dart';
import 'package:markdown_tooltip/markdown_tooltip.dart';
import 'package:material_ui/material_ui.dart';

/// A compact bar with previous/next month arrows, month and year dropdowns
/// plus a Today button. Reports changes via callbacks so the parent owns the
/// focused-day state.

class MonthYearSelector extends StatelessWidget {
  const MonthYearSelector({
    super.key,
    required this.focusedDay,
    required this.onMonthChanged,
    required this.onYearChanged,
    required this.onMonthStep,
    required this.onToday,
  });

  /// The years the calendar and the year dropdown cover.

  static const int firstYear = 2020;
  static const int lastYear = 2030;

  final DateTime focusedDay;
  final ValueChanged<int> onMonthChanged;
  final ValueChanged<int> onYearChanged;

  /// Called with -1 to show the previous month, or 1 for the next.

  final ValueChanged<int> onMonthStep;
  final VoidCallback onToday;

  /// An arrow stepping [step] months, disabled at the ends of the calendar.

  Widget _arrow(int step, IconData icon, String message) {
    final atEnd = step < 0
        ? focusedDay.year == firstYear && focusedDay.month == 1
        : focusedDay.year == lastYear && focusedDay.month == 12;
    return MarkdownTooltip(
      message: message,
      child: IconButton(
        icon: Icon(icon),
        onPressed: atEnd ? null : () => onMonthStep(step),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 16.0,
        vertical: 8.0,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(13),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      // 20261208 gjw Scale down rather than overflow on narrow screens.

      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _arrow(-1, Icons.chevron_left, '''

**Previous Month**

Show the calendar for the month before this one.

'''),
            // Month dropdown.
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                border: Border.all(
                  color: Theme.of(
                    context,
                  ).colorScheme.outline.withAlpha(51),
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.calendar_month,
                    size: 20,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  DropdownButton<int>(
                    value: focusedDay.month,
                    underline: const SizedBox(),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 16,
                    ),
                    items: List.generate(12, (index) => index + 1)
                        .map(
                          (month) => DropdownMenuItem<int>(
                            value: month,
                            child: Text(
                              DateFormat(
                                'MMMM',
                              ).format(DateTime(focusedDay.year, month)),
                              style: const TextStyle(fontSize: 16),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (int? newMonth) {
                      if (newMonth != null) onMonthChanged(newMonth);
                    },
                  ),
                ],
              ),
            ),
            // Year dropdown.
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                border: Border.all(
                  color: Theme.of(
                    context,
                  ).colorScheme.outline.withAlpha(51),
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.calendar_today,
                    size: 20,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  DropdownButton<int>(
                    value: focusedDay.year,
                    underline: const SizedBox(),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 16,
                    ),
                    items: List.generate(
                      lastYear - firstYear + 1,
                      (index) => firstYear + index,
                    )
                        .map(
                          (year) => DropdownMenuItem<int>(
                            value: year,
                            child: Text(
                              year.toString(),
                              style: const TextStyle(fontSize: 16),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (int? newYear) {
                      if (newYear != null) onYearChanged(newYear);
                    },
                  ),
                ],
              ),
            ),
            _arrow(1, Icons.chevron_right, '''

**Next Month**

Show the calendar for the month after this one.

'''),
            // Today button.
            TextButton.icon(
              onPressed: onToday,
              icon: Icon(
                Icons.today,
                color: Theme.of(context).colorScheme.primary,
              ),
              label: const Text('Today'),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(
                    color: Theme.of(
                      context,
                    ).colorScheme.outline.withAlpha(51),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
