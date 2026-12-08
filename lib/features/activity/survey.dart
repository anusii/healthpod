/// A page for adding an activity to the activity diary.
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

import 'package:material_ui/material_ui.dart';

import 'package:healthpod/constants/activity_survey.dart';
import 'package:healthpod/features/activity/service.dart';
import 'package:healthpod/features/survey/form.dart';
import 'package:healthpod/utils/handle_submit.dart';
import 'package:healthpod/utils/save_response_locally.dart';
import 'package:healthpod/utils/save_response_pod.dart';

/// A page for collecting an activity, saved locally or to the POD, as the
/// appointment survey does.

class ActivitySurvey extends StatelessWidget {
  const ActivitySurvey({super.key});

  /// Handles the submission of the survey.

  Future<void> _handleSubmit(
    BuildContext context,
    Map<String, dynamic> responses,
  ) async {
    await handleSurveySubmit(
      context: context,
      responses: responses,
      saveLocally: (context, responses) => saveResponseLocally(
        context: context,
        responses: responses,
        filePrefix: ActivityService.feature,
        dialogTitle: 'Save Activity',
      ),
      saveToPod: (context, responses) => saveResponseToPod(
        context: context,
        responses: responses,
        podPath: ActivityService.feature,
        filePrefix: ActivityService.feature,
      ),
      title: 'Save Activity',
      navigateBack: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: HealthSurveyForm(
        questions: ActivitySurveyConstants.questions,
        onSubmit: (responses) => _handleSubmit(context, responses),
      ),
    );
  }
}
