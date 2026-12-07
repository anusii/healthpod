/// Tests for the appointments calendar's month and year selector.
///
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

library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:healthpod/features/diary/widgets/month_year_selector.dart';

void main() {
  Future<List<int>> pumpSelector(WidgetTester tester, DateTime day) async {
    final steps = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MonthYearSelector(
            focusedDay: day,
            onMonthChanged: (_) {},
            onYearChanged: (_) {},
            onMonthStep: steps.add,
            onToday: () {},
          ),
        ),
      ),
    );
    return steps;
  }

  IconButton arrow(WidgetTester tester, IconData icon) => tester.widget(
        find.widgetWithIcon(IconButton, icon),
      );

  testWidgets('arrows step back and forward one month', (tester) async {
    final steps = await pumpSelector(tester, DateTime(2026, 6, 15));

    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.tap(find.byIcon(Icons.chevron_right));

    expect(steps, [-1, 1]);
  });

  testWidgets('arrows stop at the ends of the calendar', (tester) async {
    await pumpSelector(tester, DateTime(MonthYearSelector.firstYear, 1, 1));
    expect(arrow(tester, Icons.chevron_left).onPressed, isNull);
    expect(arrow(tester, Icons.chevron_right).onPressed, isNotNull);

    await pumpSelector(tester, DateTime(MonthYearSelector.lastYear, 12, 1));
    expect(arrow(tester, Icons.chevron_left).onPressed, isNotNull);
    expect(arrow(tester, Icons.chevron_right).onPressed, isNull);
  });
}
