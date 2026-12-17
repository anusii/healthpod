/// Activity data page: the saved activities in an editable table.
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

import 'package:healthpod/dialogs/confirm_delete.dart';
import 'package:healthpod/features/activity/models/activity.dart';
import 'package:healthpod/features/activity/service.dart';
import 'package:healthpod/utils/show_delete_result.dart';
import 'package:healthpod/widgets/action_buttons.dart';
import 'package:healthpod/widgets/data_page_header.dart';
import 'package:healthpod/widgets/feature_popup_scope.dart';

/// A page that displays and manages activities in a data table, as the
/// appointment editor does. New activities are entered from the **Add** page,
/// which the heading's button opens.

class ActivityEditorPage extends StatefulWidget {
  const ActivityEditorPage({super.key});

  @override
  State<ActivityEditorPage> createState() => _ActivityEditorPageState();
}

class _ActivityEditorPageState extends State<ActivityEditorPage> {
  List<Activity> _activities = [];
  bool _isLoading = true;

  /// Index of the activity being edited, null if not editing.

  int? _editingIndex;

  /// The values of the row being edited.

  final _titleController = TextEditingController();
  final _locationController = TextEditingController();
  final _notesController = TextEditingController();
  DateTime? _editingDate;

  @override
  void initState() {
    super.initState();
    _loadActivities();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadActivities() async {
    setState(() => _isLoading = true);
    final activities = await ActivityService.loadActivities();
    if (!mounted) return;
    setState(() {
      _activities = activities;
      _isLoading = false;
    });
  }

  void _startEditing(int index, Activity activity) {
    setState(() {
      _editingIndex = index;
      _titleController.text = activity.title;
      _locationController.text = activity.location;
      _notesController.text = activity.notes;
      _editingDate = activity.date;
    });
  }

  void _cancelEditing() => setState(() => _editingIndex = null);

  /// Saves the edited activity as a new file, then deletes the original.

  Future<void> _saveEditing(Activity original) async {
    final updated = Activity(
      date: _editingDate ?? original.date,
      title: _titleController.text,
      location: _locationController.text,
      notes: _notesController.text,
      tags: original.tags,
    );
    final saved = await ActivityService.saveActivity(context, updated);
    if (saved) await ActivityService.deleteActivity(original);
    if (!mounted) return;
    _cancelEditing();
    _loadActivities();
  }

  /// Picks a new date and then time for the row being edited.

  Future<void> _pickDateTime() async {
    final initial = _editingDate ?? DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted) return;
    setState(() {
      _editingDate = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  /// Shows a confirmation dialog and deletes the activity if confirmed.

  Future<void> _deleteActivity(Activity activity) async {
    final confirmed = await confirmDelete(
      context,
      title: 'Delete activity',
      message: 'Remove "${activity.title}" from your pod? '
          'The activity cannot be recovered.',
    );
    if (!confirmed || !mounted) return;

    final deleted = await ActivityService.deleteActivity(activity);
    if (!mounted) return;
    if (deleted) {
      showDeleteSuccess(context, 'Activity deleted successfully.');
    } else {
      showDeleteFailure(
        context,
        'The activity could not be removed from your pod.',
      );
    }

    // Always reload so that the table reflects what is now on the pod.

    _loadActivities();
  }

  DataCell _field(TextEditingController controller) => DataCell(
        TextField(
          controller: controller,
          decoration: const InputDecoration(border: InputBorder.none),
        ),
      );

  DataRow _editingRow(Activity activity) {
    final date = _editingDate ?? activity.date;
    return DataRow(
      cells: [
        DataCell(
          TextButton(
            onPressed: _pickDateTime,
            child: Text(DateFormat('dd MMM, yyyy').format(date)),
          ),
        ),
        DataCell(Text(DateFormat('hh:mm a').format(date))),
        _field(_titleController),
        _field(_locationController),
        _field(_notesController),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: actionButtonSpacing,
            children: [
              SaveButton(onPressed: () => _saveEditing(activity)),
              CancelButton(onPressed: _cancelEditing),
            ],
          ),
        ),
      ],
    );
  }

  DataRow _row(int index, Activity activity) {
    return DataRow(
      cells: [
        DataCell(Text(DateFormat('dd MMM, yyyy').format(activity.date))),
        DataCell(Text(DateFormat('hh:mm a').format(activity.date))),
        DataCell(Text(activity.title)),
        DataCell(Text(activity.location)),
        DataCell(Text(activity.notes)),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: actionButtonSpacing,
            children: [
              EditButton(
                record: 'activity',
                onPressed: () => _startEditing(index, activity),
              ),
              DeleteButton(
                record: 'activity',
                onPressed: () => _deleteActivity(activity),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Activities'),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.surface,
        automaticallyImplyLeading: false,
        actions: [
          if (!_isLoading)
            RecordCountBadge(
              count: _activities.length,
              singular: 'activity',
              plural: 'activities',
            ),
          if (!_isLoading)
            AddRecordButton(
              label: 'Add New Activity',
              onPressed: () => FeaturePopupScope.openAddFrom(context),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SingleChildScrollView(
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('Date')),
                    DataColumn(label: Text('Time')),
                    DataColumn(label: Text('Title')),
                    DataColumn(label: Text('Location')),
                    DataColumn(label: Text('Notes')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rows: [
                    for (final (i, a) in _activities.indexed)
                      i == _editingIndex ? _editingRow(a) : _row(i, a),
                  ],
                ),
              ),
            ),
    );
  }
}
