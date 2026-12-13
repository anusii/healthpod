/// Utility function to submit a survey form.
//
// Time-stamp: <Thursday 2024-12-19 13:33:06 +1100 Graham Williams>
//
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
/// Authors: Ashley Tang

library;

import 'package:material_ui/material_ui.dart';

import 'package:flutter_test/flutter_test.dart';

/// Submits the completed survey form.
///
/// Locates and taps the submit button using multiple approaches.

Future<void> submitForm(WidgetTester tester) async {
  final submitButtonText = find.text('Submit');
  if (submitButtonText.evaluate().isNotEmpty) {
    await tester.tap(submitButtonText);
  } else {
    final submitButton = find.byType(ElevatedButton).last;
    expect(submitButton, findsOneWidget, reason: 'Submit button not found');
    await tester.tap(submitButton);
  }
  await tester.pumpAndSettle();
}
