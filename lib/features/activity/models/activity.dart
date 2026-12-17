/// A model class representing an activity in the activity diary.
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

import 'package:healthpod/constants/activity_survey.dart';

/// An activity: when it happened, what it was, where, and any notes. Mirrors
/// the appointment model so the two diaries can share code.

class Activity {
  /// The date and time of the activity.

  final DateTime date;

  /// The title or name of the activity.

  final String title;

  /// Where the activity took place.

  final String location;

  /// Free-form notes about the activity.

  final String notes;

  /// Tags grouping related activities, such as Physio or Clinic, as photos
  /// are tagged in photopod and tasks in todopod.

  final List<String> tags;

  /// The exact filename this activity was loaded from on the Pod, if known.
  /// Used to delete or replace it precisely.

  final String? sourceFile;

  /// Whether the activity is kept on this device, saved while not logged in,
  /// rather than in the Pod.

  final bool isLocal;

  const Activity({
    required this.date,
    required this.title,
    this.location = '',
    this.notes = '',
    this.tags = const [],
    this.sourceFile,
    this.isLocal = false,
  });

  /// Builds an activity from the JSON saved by the survey, which nests the
  /// fields under `responses`. Throws when the date is missing or invalid.

  factory Activity.fromJson(
    Map<String, dynamic> json, {
    String? sourceFile,
    bool isLocal = false,
  }) {
    final data = (json['responses'] ?? json) as Map<String, dynamic>;
    return Activity(
      date: DateTime.parse(data[ActivitySurveyConstants.fieldDate].toString()),
      title: data[ActivitySurveyConstants.fieldTitle]?.toString() ?? '',
      location: data[ActivitySurveyConstants.fieldLocation]?.toString() ?? '',
      notes: data[ActivitySurveyConstants.fieldNotes]?.toString() ?? '',
      tags: [
        for (final tag
            in data[ActivitySurveyConstants.fieldTags] as List? ?? [])
          tag.toString(),
      ],
      sourceFile: sourceFile,
      isLocal: isLocal,
    );
  }

  /// The survey responses for this activity, as saved to the Pod.

  Map<String, dynamic> toJson() => {
        ActivitySurveyConstants.fieldDate: date.toIso8601String(),
        ActivitySurveyConstants.fieldTitle: title,
        ActivitySurveyConstants.fieldLocation: location,
        ActivitySurveyConstants.fieldNotes: notes,
        ActivitySurveyConstants.fieldTags: tags,
      };
}
