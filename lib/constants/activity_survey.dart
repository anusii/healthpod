/// Activity survey constants.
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

import 'package:healthpod/constants/health_data_type.dart';
import 'package:healthpod/features/survey/question.dart';

/// Constants for the activity survey form, matching the appointment survey.

class ActivitySurveyConstants {
  /// Field names used in the survey.

  static const String fieldDate = 'date';
  static const String fieldTitle = 'title';
  static const String fieldLocation = 'location';
  static const String fieldNotes = 'notes';

  /// Tags are set when editing an activity rather than asked in the survey.

  static const String fieldTags = 'tags';

  /// Questions displayed in the survey.

  static const String date = 'When was the activity?';
  static const String title = 'What was the activity?';
  static const String location = 'Where was the activity?';
  static const String notes = 'Any notes?';

  /// The list of questions used in the activity survey.

  static final List<HealthSurveyQuestion> questions = [
    HealthSurveyQuestion(
      question: date,
      fieldName: fieldDate,
      type: HealthDataType.datetime,
      isRequired: true,
      allowFutureDate: true,
      showTime: true,
    ),
    HealthSurveyQuestion(
      question: title,
      fieldName: fieldTitle,
      type: HealthDataType.text,
      isRequired: true,
    ),
    HealthSurveyQuestion(
      question: location,
      fieldName: fieldLocation,
      type: HealthDataType.text,
      isRequired: false,
    ),
    HealthSurveyQuestion(
      question: notes,
      fieldName: fieldNotes,
      type: HealthDataType.text,
      isRequired: false,
      isMarkdown: true,
    ),
  ];
}
