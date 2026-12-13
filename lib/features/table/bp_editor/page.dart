/// Blood pressure editor page main entry point.
//
// Time-stamp: <Thursday 2024-12-19 13:33:06 +1100 Graham Williams>
//
/// Copyright (C) 2025, Software Innovation Institute, ANU
///
/// Licensed under the GNU General Public License, Version 3 (the "License");
///
/// License: https://opensource.org/license/gpl-3-0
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
/// Authors: Ashley Tang, Tony Chen

library;

import 'package:material_ui/material_ui.dart';
import 'package:solidui/solidui.dart' show showPositiveSnackBar;

import 'package:healthpod/dialogs/alert.dart';
import 'package:healthpod/dialogs/confirm_delete.dart';
import 'package:healthpod/features/bp/obs/model.dart';
import 'package:healthpod/features/bp/obs/service.dart';
import 'package:healthpod/features/table/bp_editor/state.dart';
import 'package:healthpod/features/table/bp_editor/widgets/desktop_layout.dart';
import 'package:healthpod/features/table/bp_editor/widgets/mobile_layout.dart';
import 'package:healthpod/utils/show_delete_result.dart';
import 'package:healthpod/widgets/data_page_header.dart';
import 'package:healthpod/widgets/sync_to_pod_button.dart';

/// The main editor page for blood pressure observations.

class BPEditorPage extends StatefulWidget {
  const BPEditorPage({super.key, this.service});

  /// The service reading and writing the Pod. Left out in the app, which uses
  /// [BPEditorService]; tests pass one that needs no Pod.

  final BPEditorService? service;

  @override
  State<BPEditorPage> createState() => _BPEditorPageState();
}

class _BPEditorPageState extends State<BPEditorPage> {
  late BPEditorState editorState;
  late BPEditorService editorService;

  @override
  void initState() {
    super.initState();

    // Initialise state and service.

    editorState = BPEditorState();
    editorService = widget.service ?? BPEditorService();

    // Load initial data.

    _loadData();
  }

  /// Loads blood pressure observations from POD storage.
  ///
  /// Fetches all .enc.ttl files from the bp directory, decrypts them,
  /// and parses them into BPObservation objects. Observations are sorted by timestamp
  /// in descending order (newest first).

  Future<void> _loadData() async {
    try {
      if (!mounted) return;
      setState(() => editorState.isLoading = true);

      // Load observations from POD using the service.

      final observations = await editorService.loadData(context);

      // Check if widget is still mounted before updating state.

      if (!mounted) return;

      setState(() {
        // A fresh list invalidates any row being edited or added: its index
        // may now point at a different reading, and an unsaved new row is
        // gone, so it must no longer be subtracted from the count.

        editorState.resetEditing();
        editorState.observations = observations;
        editorState.observations.sort(
          (a, b) => b.timestamp.compareTo(a.timestamp),
        );
        editorState.isLoading = false;
        editorState.error = null;
      });
    } catch (e) {
      // Check if widget is still mounted before updating state.

      if (!mounted) return;

      setState(() {
        editorState.error = e.toString();
        editorState.isLoading = false;
      });
    }
  }

  /// Adds a new observation and immediately switches to edit mode.

  void _addNewObservation() {
    setState(() {
      editorState.addNewObservation();
    });
  }

  /// Handles cancelling the current edit.

  void _handleCancelEdit() {
    setState(() {
      if (editorState.isNewObservation) {
        // Remove the new observation from the list.

        editorState.observations.removeAt(0);
      }
      editorState.cancelEdit();
    });
  }

  /// Handles saving an observation.
  ///
  /// The saved reading is applied to the in-memory list rather than reloading
  /// everything from the POD: a reload is one request per stored reading, so
  /// saving a single reading used to cost a full re-download of the user's
  /// entire blood pressure history.

  Future<void> _handleSave(int index) async {
    if (!mounted) return;

    final BPObservation? saved;
    try {
      saved = await editorState.saveObservation(context, editorService, index);
    } catch (e) {
      if (!mounted) return;

      showFailure(context, 'Error saving reading: $e');

      // The POD may or may not have the change; resync to be sure.

      _loadData();
      return;
    }

    // Validation rejected the entry — stay in edit mode.

    if (saved == null || !mounted) return;

    setState(() {
      editorState.observations[index] = saved!;
      editorState.observations.sort(
        (a, b) => b.timestamp.compareTo(a.timestamp),
      );
    });
  }

  /// Handles deleting an observation.

  Future<void> _handleDelete(BPObservation obs, int index) async {
    if (!mounted) return;

    final confirmed = await confirmDelete(
      context,
      title: 'Delete blood pressure reading',
      message: 'Remove this blood pressure reading from your pod? '
          'It cannot be recovered.',
    );

    if (!confirmed || !mounted) return;

    try {
      await editorState.deleteObservation(context, editorService, obs);

      if (!mounted) return;

      showDeleteSuccess(
        context,
        'Blood pressure reading deleted successfully.',
      );

      // Drop it locally instead of re-reading every remaining reading.

      setState(() {
        editorState.observations.remove(obs);
      });
    } catch (e) {
      if (!mounted) return;

      showDeleteFailure(context, 'Error deleting reading: $e');

      // The delete may have partly succeeded; resync with the POD.

      _loadData();
    }
  }

  /// Copies the readings kept on this device to the Pod, then reloads.

  Future<void> _handleSync(List<BPObservation> local) async {
    final List<BPObservation> remaining;
    try {
      remaining = await editorService.syncToPod(local);
    } catch (e) {
      if (mounted) {
        await alert(context, 'Could not reach your Pod: $e', 'Sync Failed');
      }
      return;
    }

    if (!mounted) return;

    final synced = local.length - remaining.length;
    if (remaining.isEmpty) {
      showPositiveSnackBar(
        context,
        'Synced $synced reading${synced == 1 ? '' : 's'} to your Pod.',
      );
    } else {
      final times =
          remaining.map((obs) => '• ${obs.timestamp.toLocal()}').join('\n');
      await alert(
        context,
        'Synced $synced of ${local.length} readings to your Pod. These '
            'stay on this device, because your Pod already holds a reading '
            'with the same time or the copy failed:\n\n$times',
        'Sync Incomplete',
      );
    }

    await _loadData();
  }

  /// Handles timestamp changes during editing.

  void _handleTimestampChanged(DateTime newTimestamp) {
    setState(() {
      editorState.updateTimestamp(newTimestamp);
    });
  }

  /// Builds the desktop layout for the blood pressure editor.

  Widget _buildDesktopLayout(BuildContext context, double width) {
    return BPEditorDesktopLayout(
      editorState: editorState,
      editorService: editorService,
      width: width,
      onEdit: (index) => () => setState(() {
            editorState.enterEditMode(index);
          }),
      onDelete: _handleDelete,
      onCancelEdit: _handleCancelEdit,
      onSave: _handleSave,
      onTimestampChanged: _handleTimestampChanged,
    );
  }

  /// Builds the mobile layout for the blood pressure editor.

  Widget _buildMobileLayout(BuildContext context) {
    return BPEditorMobileLayout(
      editorState: editorState,
      editorService: editorService,
      onEdit: (index) => () => setState(() {
            editorState.enterEditMode(index);
          }),
      onDelete: _handleDelete,
      onCancelEdit: _handleCancelEdit,
      onSave: _handleSave,
      onTimestampChanged: _handleTimestampChanged,
    );
  }

  @override
  Widget build(BuildContext context) {
    final error = editorState.error;
    final isLoading = editorState.isLoading;
    final local = editorState.observations.where((o) => o.isLocal).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Blood Pressure Observations'),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.surface,
        automaticallyImplyLeading: false,
        actions: [
          if (!isLoading && error == null)
            RecordCountBadge(
              count: editorState.savedObservationCount,
              singular: 'observation',
              plural: 'observations',
            ),
          // 20261128 gjw Readings saved while not logged in can be moved to
          // the Pod once logged in.

          if (!isLoading && editorService.podAvailable && local.isNotEmpty)
            SyncToPodButton(
              count: local.length,
              onPressed: () => _handleSync(local),
            ),
          if (!isLoading)
            AddRecordButton(
              label: 'Add New Reading',
              onPressed: _addNewObservation,
            ),
        ],
      ),
      body: (() {
        if (isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (error != null) {
          return Center(child: Text('Error: $error'));
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final isSmallScreen = constraints.maxWidth < 600;

            if (isSmallScreen) {
              return _buildMobileLayout(context);
            } else {
              return _buildDesktopLayout(context, constraints.maxWidth);
            }
          },
        );
      })(),
    );
  }
}
