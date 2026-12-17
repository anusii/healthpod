/// Tests for a markdown text answer in a health survey form.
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

import 'package:emacs_text_field/emacs_text_field.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:healthpod/constants/health_data_type.dart';
import 'package:healthpod/features/survey/form_state.dart';
import 'package:healthpod/features/survey/input_fields/text_input.dart';
import 'package:healthpod/features/survey/question.dart';

void main() {
  testWidgets('a markdown answer is saved, then cleared by reset',
      (tester) async {
    final question = HealthSurveyQuestion(
      question: 'Notes',
      fieldName: 'notes',
      type: HealthDataType.text,
      isRequired: false,
      isMarkdown: true,
    );
    Map<String, dynamic>? submitted;
    final controller = HealthSurveyFormController(
      questions: [question],
      onSubmit: (responses) => submitted = responses,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Form(
            key: controller.formKey,
            child: HealthSurveyTextInput(
              question: question,
              index: 0,
              controller: controller,
            ),
          ),
        ),
      ),
    );

    // 20261218 gjw Let the editor's 300ms start-up timer run, so none is left
    // pending when the test ends.

    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(EmacsTextField), findsOneWidget);

    await tester.enterText(find.byType(TextField), '**Good**');
    expect(controller.submitForm(), isTrue);
    expect(submitted, {'notes': '**Good**'});

    controller.reset();
    expect(controller.notesController.text, isEmpty);
  });
}
