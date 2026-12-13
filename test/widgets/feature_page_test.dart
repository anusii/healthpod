/// Tests for a feature's View page and its Add and Data pop ups.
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

import 'package:healthpod/widgets/feature_page.dart';
import 'package:healthpod/widgets/feature_popup_scope.dart';

/// A view that counts how often it is created, so a reload can be seen.

class _CountingView extends StatefulWidget {
  const _CountingView(this.created);

  final List<int> created;

  @override
  State<_CountingView> createState() => _CountingViewState();
}

class _CountingViewState extends State<_CountingView> {
  @override
  void initState() {
    super.initState();
    widget.created.add(widget.created.length);
  }

  @override
  Widget build(BuildContext context) => const Text('view page');
}

void main() {
  Future<List<int>> pumpPage(WidgetTester tester) async {
    final created = <int>[];
    await tester.binding.setSurfaceSize(const Size(1200, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FeaturePage(
            title: 'Heart',
            view: _CountingView(created),
            add: const Text('add page'),
            data: Builder(
              builder: (context) => TextButton(
                onPressed: () => FeaturePopupScope.openAddFrom(context),
                child: const Text('data page'),
              ),
            ),
          ),
        ),
      ),
    );
    return created;
  }

  testWidgets('shows the view, not the add or data pages', (tester) async {
    await pumpPage(tester);

    expect(find.text('view page'), findsOneWidget);
    expect(find.text('add page'), findsNothing);
    expect(find.text('data page'), findsNothing);
  });

  testWidgets('Add and Data each pop up their page', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Add'));
    await tester.pumpAndSettle();
    expect(find.text('Heart Add'), findsOneWidget);
    expect(find.text('add page'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text('add page'), findsNothing);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Data'));
    await tester.pumpAndSettle();
    expect(find.text('Heart Data'), findsOneWidget);
    expect(find.text('data page'), findsOneWidget);
  });

  testWidgets('closing a pop up reloads the view', (tester) async {
    final created = await pumpPage(tester);
    expect(created, hasLength(1));

    await tester.tap(find.widgetWithText(OutlinedButton, 'Add'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    expect(created, hasLength(2));
  });

  testWidgets('Add New on the Data page swaps to the Add pop up', (
    tester,
  ) async {
    await pumpPage(tester);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Data'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('data page'));
    await tester.pumpAndSettle();

    expect(find.text('Heart Data'), findsNothing);
    expect(find.text('Heart Add'), findsOneWidget);
    expect(find.text('add page'), findsOneWidget);
  });
}
