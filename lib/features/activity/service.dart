/// Activity service for managing the activity diary in the POD.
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

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:solidpod/solidpod.dart';

import 'package:healthpod/features/activity/models/activity.dart';
import 'package:healthpod/utils/delete_pod_file_with_fallback.dart';
import 'package:healthpod/utils/get_feature_path.dart';
import 'package:healthpod/utils/save_response_pod.dart';

/// Loads, saves and deletes activities, each an encrypted JSON file in the
/// `activity` folder of the POD, as the diary service does for appointments.

class ActivityService {
  /// The POD folder and filename prefix for activities.

  static const String feature = 'activity';

  /// Load all activities, newest first. A missing folder or unreadable file
  /// is skipped rather than failing the whole load.

  static Future<List<Activity>> loadActivities() async {
    final activities = <Activity>[];
    try {
      final dirUrl = await getDirUrl(getFeaturePath(feature));
      final resources = await getResourcesInContainer(dirUrl);
      for (final file in resources.files) {
        if (!file.endsWith('.enc.ttl')) continue;
        try {
          final content = await readPod('$feature/$file');
          activities.add(
            Activity.fromJson(jsonDecode(content), sourceFile: file),
          );
        } catch (e) {
          debugPrint('Error reading activity file $file: $e');
        }
      }
    } catch (e) {
      debugPrint('Error loading activities: $e');
    }
    activities.sort((a, b) => b.date.compareTo(a.date));
    return activities;
  }

  /// Save an activity to the POD. Returns true if successful.

  static Future<bool> saveActivity(
    BuildContext context,
    Activity activity,
  ) async {
    try {
      await saveResponseToPod(
        context: context,
        responses: activity.toJson(),
        podPath: feature,
        filePrefix: feature,
      );
      return true;
    } catch (e) {
      debugPrint('Error saving activity: $e');
      return false;
    }
  }

  /// Delete the file an activity was loaded from. Returns true if it is gone.

  static Future<bool> deleteActivity(Activity activity) async {
    final file = activity.sourceFile;
    if (file == null) return false;
    return deletePodFile(feature, file);
  }
}
