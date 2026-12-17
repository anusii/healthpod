/// Activity list (busy / month / day) for the activity calendar.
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

/// The list below the calendar, as for appointments. Shows a busy indicator
/// while [loading]; then, when a [selectedDay] is set, that day's activities,
/// otherwise every activity in the month.

class ActivityList extends StatelessWidget {
  const ActivityList({
    super.key,
    required this.loading,
    required this.monthName,
    required this.selectedDay,
    required this.items,
    required this.onShowMonth,
    required this.onEdit,
  });

  final bool loading;
  final String monthName;
  final DateTime? selectedDay;
  final List<Activity> items;
  final VoidCallback onShowMonth;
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
    if (loading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading activities…'),
          ],
        ),
      );
    }

    final day = selectedDay;
    final heading = day != null
        ? 'Activities on ${DateFormat('d MMM').format(day)}'
        : 'Activities in $monthName';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 8, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  heading,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (day != null)
                TextButton.icon(
                  icon: const Icon(Icons.clear, size: 18),
                  label: const Text('Show month'),
                  onPressed: onShowMonth,
                ),
            ],
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? Center(
                  child: Text(
                    day != null
                        ? 'No activities on this day.'
                        : 'No activities in $monthName.',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              : ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final activity = items[index];
                    final when = DateFormat('d MMM, h:mm a').format(
                      activity.date,
                    );
                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: ListTile(
                        leading:
                            activity.isLocal ? const OnDeviceMarker() : null,
                        title: Text(activity.title),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 4,
                          children: [
                            Text(
                              activity.location.isEmpty
                                  ? when
                                  : '$when · ${activity.location}',
                            ),
                            if (activity.tags.isNotEmpty)
                              Wrap(
                                spacing: 4,
                                runSpacing: 4,
                                children: [
                                  for (final tag in activity.tags)
                                    _tagChip(context, tag),
                                ],
                              ),
                          ],
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: actionButtonSpacing,
                          children: [
                            if (activity.notes.isNotEmpty)
                              const Icon(Icons.notes),
                            EditButton(
                              record: 'activity',
                              onPressed: () => onEdit(activity),
                            ),
                          ],
                        ),
                        onTap: () => showActivityDetails(context, activity),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
