/// BP survey page.
//
// Time-stamp: <Monday 2025-01-20 16:54:30 +1100 Graham Williams>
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
import 'package:solidui/solidui.dart' show showPositiveSnackBar;

import 'package:healthpod/constants/blood_pressure_survey.dart';
import 'package:healthpod/dialogs/alert.dart';
import 'package:healthpod/features/bp/obs/model.dart';
import 'package:healthpod/features/bp/obs/service.dart';
import 'package:healthpod/features/survey/form.dart';
import 'package:healthpod/features/survey/question.dart';
import 'package:healthpod/utils/is_logged_in.dart';

/// A page for collecting blood pressure survey data.

class BPSurvey extends StatelessWidget {
  /// The list of questions for the blood pressure survey.
  final List<HealthSurveyQuestion> questions;

  /// Creates a new [BPSurvey] widget.
  BPSurvey({super.key}) : questions = HealthSurveyConstants.questions;

  /// Handles the submission of the survey.
  ///
  /// 20261129 gjw Saved straight away, with no dialog asking where: to the
  /// Pod when logged in, and otherwise to this device until it is synced from
  /// Data. The dialog's choices, including exporting to a file, added a step
  /// to every reading for options rarely wanted.

  Future<void> _handleSubmit(
    BuildContext context,
    Map<String, dynamic> responses,
  ) async {
    final onDevice = !await isLoggedIn();
    final observation = BPObservation.fromJson({
      'timestamp': DateTime.now().toIso8601String(),
      'responses': responses,
    }).copyWith(isLocal: onDevice);

    if (!context.mounted) return;

    try {
      await BPEditorService().saveObservationToPod(
        context: context,
        observation: observation,
        isNew: true,
        oldObservation: null,
      );
    } catch (e) {
      if (context.mounted) {
        await alert(context, 'The reading was not saved: $e', 'Save Failed');
      }
      return;
    }

    if (!context.mounted) return;

    showPositiveSnackBar(
      context,
      onDevice
          ? 'Reading saved on this device. Log in and use Sync To Pod '
              'under Data to move it to your Pod.'
          : 'Reading saved to your Pod.',
    );
  }

  /// Builds the health survey page.

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: HealthSurveyForm(
        questions: questions,
        onSubmit: (responses) => _handleSubmit(context, responses),
      ),
    );
  }
}
