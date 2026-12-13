/// Tests for the section tabs, the Medical page and the menu positions.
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

import 'package:healthpod/features/home/widgets/menu_builder.dart';
import 'package:healthpod/features/home/widgets/section_tabs.dart';
import 'package:healthpod/features/medical/tab.dart';
import 'package:healthpod/providers/tab_state.dart';

void main() {
  testWidgets('each tab shows its page', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SectionTabs(
            panels: [
              ('Overview', Text('overview page')),
              ('Appointments', Text('appointments page')),
            ],
          ),
        ),
      ),
    );

    expect(find.text('overview page'), findsOneWidget);

    await tester.tap(find.widgetWithText(Tab, 'Appointments'));
    await tester.pumpAndSettle();

    expect(find.text('appointments page'), findsOneWidget);
  });

  test('Medical holds the features the shared tab index covers', () {
    const expected = ['Heart', 'Medications', 'Vaccinations', 'Pathology'];

    // The Medical feature tabs share their selected index with the Files
    // page. Appointments and Profile live on the Home page instead.

    expect(medicalPanels.map((panel) => panel.title).toList(), expected);
    expect(TabState.maxTabs, expected.length);
  });

  test('menu positions name the Medical and Files pages', () {
    final titles = HealthPodMenuBuilder.buildBasicHealthPodMenu()
        .map((item) => item.title)
        .toList();

    expect(titles, ['Home', 'Medical', 'Files', 'Support']);
    expect(titles[HealthPodMenuBuilder.medicalIndex], 'Medical');
    expect(titles[HealthPodMenuBuilder.filesIndex], 'Files');
  });
}
