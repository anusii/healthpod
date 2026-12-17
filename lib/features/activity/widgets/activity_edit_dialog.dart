/// Dialog for editing an activity from the activity calendar.
///
/// Copyright (C) 2026, Software Innovation Institute, ANU.
///
/// Licensed under the GNU General Public License, Version 3 (the "License").
///
/// License: https://opensource.org/license/gpl-3-0.

library;

import 'package:flutter/foundation.dart' show listEquals;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'package:healthpod/features/activity/models/activity.dart';
import 'package:healthpod/widgets/markdown_notes_field.dart';
import 'package:healthpod/widgets/tag_editor.dart';

/// Shows a dialog for changing an [activity]'s when, what, where, notes and
/// tags, offering the [tags] used on other activities as the user types one.
/// Returns the changed activity, or null when cancelled. Save stays disabled
/// until something is changed.

Future<Activity?> showActivityEditDialog(
  BuildContext context,
  Activity activity,
  Iterable<String> tags,
) =>
    showDialog<Activity>(
      context: context,
      builder: (_) => ActivityEditDialog(activity: activity, tags: tags),
    );

/// The dialog shown by [showActivityEditDialog].

class ActivityEditDialog extends StatefulWidget {
  final Activity activity;

  /// The tags used on other activities, offered as the user types one.

  final Iterable<String> tags;

  const ActivityEditDialog({
    super.key,
    required this.activity,
    required this.tags,
  });

  @override
  State<ActivityEditDialog> createState() => _ActivityEditDialogState();
}

class _ActivityEditDialogState extends State<ActivityEditDialog> {
  late final _title = TextEditingController(text: widget.activity.title);
  late final _location = TextEditingController(text: widget.activity.location);
  late final _notes = TextEditingController(text: widget.activity.notes);
  late DateTime _date = widget.activity.date;
  late final _tags = [...widget.activity.tags];

  @override
  void initState() {
    super.initState();
    for (final c in [_title, _location, _notes]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    _notes.dispose();
    super.dispose();
  }

  bool get _hasChanges =>
      _title.text != widget.activity.title ||
      _location.text != widget.activity.location ||
      _notes.text != widget.activity.notes ||
      _date != widget.activity.date ||
      !listEquals(_tags, widget.activity.tags);

  /// Picks a new date and then time.

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_date),
    );
    if (time == null) return;
    setState(() {
      _date = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  InputDecoration _decoration(String label, [String? error]) => InputDecoration(
        labelText: label,
        errorText: error,
        border: const OutlineInputBorder(),
      );

  @override
  Widget build(BuildContext context) {
    final noTitle = _title.text.trim().isEmpty;

    return AlertDialog(
      title: const Text('Edit Activity'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 16,
            children: [
              OutlinedButton.icon(
                onPressed: _pickDateTime,
                icon: const Icon(Icons.calendar_today),
                label: Text(DateFormat('d MMM yyyy, h:mm a').format(_date)),
              ),
              TextField(
                controller: _title,
                decoration: _decoration(
                  'What',
                  noTitle ? 'Please name the activity.' : null,
                ),
              ),
              TextField(
                controller: _location,
                decoration: _decoration('Where'),
              ),
              MarkdownNotesField(
                controller: _notes,
                decoration: _decoration('Notes'),
              ),
              TagEditor(
                tags: _tags,
                suggestions: widget.tags,
                onAdd: (tag) => setState(() => _tags.add(tag)),
                onRemove: (i) => setState(() => _tags.removeAt(i)),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: (noTitle || !_hasChanges)
              ? null
              : () => Navigator.pop(
                    context,
                    Activity(
                      date: _date,
                      title: _title.text.trim(),
                      location: _location.text,
                      notes: _notes.text,
                      tags: _tags,
                    ),
                  ),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
