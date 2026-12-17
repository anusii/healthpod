/// Tests for the markdown notes field and its Edit/Preview toggle.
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
///
/// Authors: Graham Williams

library;

import 'package:emacs_text_field/emacs_text_field.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:healthpod/widgets/markdown_notes_field.dart';

/// Pumps a notes field editing [text].

Future<void> pumpField(WidgetTester tester, String text) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: MarkdownNotesField(
          controller: TextEditingController(text: text),
        ),
      ),
    ),
  );

  // 20261218 gjw Let the editor's 300ms start-up timer run, so none is left
  // pending when the test ends.

  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('starts in the editor with a preview icon', (tester) async {
    await pumpField(tester, '**Walk**');

    expect(find.byType(EmacsTextField), findsOneWidget);
    expect(find.byIcon(Icons.preview_outlined), findsOneWidget);
    expect(find.byType(MarkdownBody), findsNothing);
  });

  testWidgets('the icon toggles to the preview and back', (tester) async {
    await pumpField(tester, '**Walk**');

    await tester.tap(find.byIcon(Icons.preview_outlined));
    await tester.pumpAndSettle();
    expect(find.byType(MarkdownBody), findsOneWidget);
    expect(find.byType(EmacsTextField), findsNothing);

    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    expect(find.byType(EmacsTextField), findsOneWidget);
  });

  testWidgets('empty notes preview as nothing to preview', (tester) async {
    await pumpField(tester, '  ');

    await tester.tap(find.byIcon(Icons.preview_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Nothing to preview.'), findsOneWidget);
  });
}
