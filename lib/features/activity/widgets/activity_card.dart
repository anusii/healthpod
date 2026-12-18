/// One activity in the activity list: its title, when, where and tags.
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

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:healthpod/features/activity/models/activity.dart';
import 'package:healthpod/features/activity/widgets/activity_details_dialog.dart';
import 'package:healthpod/widgets/action_buttons.dart';
import 'package:healthpod/widgets/on_device_marker.dart';

/// A card for [activity]. Its date and time follow the title on the same line
/// when [wide], otherwise on the next line. Tapping it shows the details; the
/// Edit button passes it to [onEdit].

class ActivityCard extends StatelessWidget {
  const ActivityCard({
    super.key,
    required this.activity,
    required this.wide,
    required this.onEdit,
  });

  final Activity activity;
  final bool wide;
  final ValueChanged<Activity> onEdit;

  // 20261217 gjw A small pill for a tag, as todopod shows a task's tags.

  Widget _tagChip(BuildContext context, String tag) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        tag,
        style: TextStyle(
          fontSize: 11,
          color: scheme.onSecondaryContainer,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final when = Text(
      DateFormat('EEE d MMM, h:mm a').format(activity.date),
      style: theme.textTheme.bodyMedium?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
    final hasSubtitle =
        activity.location.isNotEmpty || activity.tags.isNotEmpty;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: activity.isLocal ? const OnDeviceMarker() : null,
        title: wide
            ? Row(
                spacing: 12,
                children: [Expanded(child: Text(activity.title)), when],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Text(activity.title), when],
              ),
        subtitle: hasSubtitle
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  if (activity.location.isNotEmpty) Text(activity.location),
                  if (activity.tags.isNotEmpty)
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        for (final tag in activity.tags) _tagChip(context, tag),
                      ],
                    ),
                ],
              )
            : null,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: actionButtonSpacing,
          children: [
            if (activity.notes.isNotEmpty) const Icon(Icons.notes),
            EditButton(record: 'activity', onPressed: () => onEdit(activity)),
          ],
        ),
        onTap: () => showActivityDetails(context, activity),
      ),
    );
  }
}
