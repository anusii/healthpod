/// Activity details dialog for the activity calendar.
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

import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:healthpod/features/activity/models/activity.dart';

/// Shows a dialog with the full details of [activity], rendered as markdown
/// as the appointment details are.

void showActivityDetails(BuildContext context, Activity activity) {
  final markdownContent = '''

**Date:** ${DateFormat('dd MMM, yyyy').format(activity.date)}
**Time:** ${DateFormat('hh:mm a').format(activity.date)}
${activity.location.isEmpty ? '' : '**Location:** ${activity.location}'}

${activity.notes.isEmpty ? '' : '## Notes\n${activity.notes}'}

''';

  showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Row(
        children: [
          Icon(
            Icons.directions_run,
            color: Theme.of(dialogContext).colorScheme.primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(activity.title, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: SizedBox(
          width: double.maxFinite,
          child: MarkdownBody(
            data: markdownContent,
            styleSheet: MarkdownStyleSheet(
              h2: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              p: const TextStyle(fontSize: 15),
              strong: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}
