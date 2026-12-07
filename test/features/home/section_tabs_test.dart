/// Tests for the Home page's section tabs and the shared feature tabs.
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

import 'package:healthpod/features/charts/tab.dart';
import 'package:healthpod/features/home/widgets/section_tabs.dart';
import 'package:healthpod/features/table/tab.dart';
import 'package:healthpod/features/update/tab.dart';
import 'package:healthpod/providers/tab_state.dart';

void main() {
  testWidgets('a feature shows View, Add and Data tabs', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SectionTabs.feature(
            view: const Text('view page'),
            add: const Text('add page'),
            data: const Text('data page'),
          ),
        ),
      ),
    );

    expect(find.widgetWithText(Tab, 'View'), findsOneWidget);
    expect(find.widgetWithText(Tab, 'Add'), findsOneWidget);
    expect(find.widgetWithText(Tab, 'Data'), findsOneWidget);
    expect(find.text('view page'), findsOneWidget);
  });

  testWidgets('openAdd switches from the Data page to the Add page', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SectionTabs.feature(
            view: const Text('view page'),
            add: const Text('add page'),
            data: Builder(
              builder: (context) => TextButton(
                onPressed: () => SectionTabs.openAdd(context),
                child: const Text('Add New'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.widgetWithText(Tab, 'Data'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add New'));
    await tester.pumpAndSettle();

    expect(find.text('add page'), findsOneWidget);
    expect(find.text('Add New'), findsNothing);
  });

  test('View, Add and Data hold the same features in the same order', () {
    const expected = ['Heart', 'Medications', 'Vaccinations', 'Pathology'];

    // The View, Add and Data pages share a selected index, so they have to
    // hold the same features in the same order. Appointments and Profile
    // live on the Home page instead.

    for (final panels in [chartPanels, surveyPanels, tablePanels]) {
      expect(panels.map((panel) => panel['title']).toList(), expected);
    }
    expect(TabState.maxTabs, expected.length);
  });
}
