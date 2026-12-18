/// Activity list: every activity, most recent first, under month headings.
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
import 'package:healthpod/features/activity/widgets/activity_card.dart';

/// The scrolling list of [items], the most recent first, under a heading such
/// as "December 2026 Activities" for each month. Shows a busy indicator while
/// [loading].

class ActivityList extends StatelessWidget {
  const ActivityList({
    super.key,
    required this.loading,
    required this.items,
    required this.onEdit,
  });

  final bool loading;
  final List<Activity> items;
  final ValueChanged<Activity> onEdit;

  /// A window at least this wide puts each date on its activity's title line.

  static const wideWidth = 600.0;

  /// The month headings and activity cards, in order, as list rows.

  List<Widget> _rows(BuildContext context, bool wide) {
    final sorted = [...items]..sort((a, b) => b.date.compareTo(a.date));
    final rows = <Widget>[];
    DateTime? month;
    for (final activity in sorted) {
      final date = activity.date;
      if (month?.year != date.year || month?.month != date.month) {
        month = date;
        rows.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(
              '${DateFormat('MMMM yyyy').format(date)} Activities',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        );
      }
      rows.add(ActivityCard(activity: activity, wide: wide, onEdit: onEdit));
    }
    return rows;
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

    if (items.isEmpty) {
      return Center(
        child: Text(
          'No activities yet. Add one from the Add pop up.',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final rows = _rows(context, constraints.maxWidth >= wideWidth);
        return ListView.builder(
          padding: const EdgeInsets.only(bottom: 16),
          itemCount: rows.length,
          itemBuilder: (_, index) => rows[index],
        );
      },
    );
  }
}
