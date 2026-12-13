/// Tests for the survey form controller.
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

library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:healthpod/features/survey/form_state.dart';

void main() {
  testWidgets('submitted responses survive the form being reset',
      (tester) async {
    Map<String, dynamic>? submitted;
    final controller = HealthSurveyFormController(
      questions: const [],
      onSubmit: (responses) => submitted = responses,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Form(key: controller.formKey, child: const SizedBox()),
      ),
    );

    controller.updateResponse('systolic', 120.0);
    controller.updateResponse('diastolic', 80.0);
    controller.submitForm();
    controller.reset();

    expect(submitted, {'systolic': 120.0, 'diastolic': 80.0});
  });

  testWidgets('an invalid form is not submitted', (tester) async {
    var calls = 0;
    final controller = HealthSurveyFormController(
      questions: const [],
      onSubmit: (_) => calls++,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Form(
            key: controller.formKey,
            child: TextFormField(validator: (_) => 'Please enter a value'),
          ),
        ),
      ),
    );

    expect(controller.submitForm(), isFalse);
    expect(calls, 0);
  });
}
