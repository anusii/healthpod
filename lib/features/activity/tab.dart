/// Activity diary: every activity, most recent first, under month headings.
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

import 'package:healthpod/dialogs/alert.dart';
import 'package:healthpod/features/activity/models/activity.dart';
import 'package:healthpod/features/activity/service.dart';
import 'package:healthpod/features/activity/widgets/activity_edit_dialog.dart';
import 'package:healthpod/features/activity/widgets/activity_list.dart';

/// The View page of the activity diary: a scrolling list of every activity,
/// the most recent first, under a heading for each month. Activities are added from the **Add** pop up and removed from the
/// **Data** pop up. Each can be edited here, such as to record the outcome of
/// an appointment copied in from the appointments calendar.

class ActivityTab extends StatefulWidget {
  const ActivityTab({super.key});

  @override
  State<ActivityTab> createState() => _ActivityTabState();
}

class _ActivityTabState extends State<ActivityTab> {
  List<Activity> _activities = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadActivities();
  }

  Future<void> _loadActivities() async {
    final activities = await ActivityService.loadActivities();
    if (!mounted) return;
    setState(() {
      _activities = activities;
      _loading = false;
    });
  }

  /// Edits an activity, saving the change as a new file and then deleting the
  /// original, as the Data pop up does.

  Future<void> _editActivity(Activity original) async {
    final updated = await showActivityEditDialog(
      context,
      original,
      {for (final a in _activities) ...a.tags},
    );
    if (updated == null || !mounted) return;
    final saved = await ActivityService.saveActivity(context, updated);
    if (!mounted) return;
    if (!saved) {
      await alert(context, 'The activity was not saved.', 'Save Failed');
      return;
    }
    await ActivityService.deleteActivity(original);
    await _loadActivities();
  }

  @override
  Widget build(BuildContext context) {
    return ActivityList(
      loading: _loading,
      items: _activities,
      onEdit: _editActivity,
    );
  }
}
