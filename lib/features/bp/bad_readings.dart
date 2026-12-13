/// Offers to remove blood pressure files that hold no reading.
//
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
import 'package:solidui/solidui.dart' show showPositiveSnackBar;

import 'package:healthpod/dialogs/alert.dart';
import 'package:healthpod/dialogs/confirm_delete.dart';
import 'package:healthpod/utils/delete_pod_file_with_fallback.dart';

/// The Pod folder holding the blood pressure readings.

const String _folder = 'blood_pressure';

/// Files the user chose to keep during this session.
///
/// The chart and the table reload often, after every save for one, so a file
/// the user has said to keep is not raised again until the app restarts.

final Set<String> _kept = {};

/// Explains that [files] hold no usable reading and offers to delete them.
///
/// The files are already left out of the chart and the table, so nothing needs
/// reloading afterwards; deleting them stops them being reported again. Only
/// the exact files named are deleted.

Future<void> offerToRemoveBadReadings(
  BuildContext context,
  List<String> files,
) async {
  final pending = files.where((file) => !_kept.contains(file)).toList();
  if (pending.isEmpty || !context.mounted) return;

  final list = pending.map((file) => '• $file').join('\n');
  final remove = await confirmDelete(
    context,
    title: 'Unreadable Blood Pressure Readings',
    message: 'These files in the blood_pressure folder of your Pod do not '
        'hold a systolic and diastolic reading:\n\n$list\n\n'
        'They are left out of the chart and the table. A file like this can '
        'be left behind when a save goes wrong, for example a reading saved '
        'with its values missing.\n\n'
        'Delete them from your Pod? Choose Cancel to keep them; you will be '
        'asked again the next time HealthPod starts.',
  );

  if (!remove) {
    _kept.addAll(pending);
    return;
  }

  final failed = <String>[];
  for (final file in pending) {
    if (!await deletePodFile(_folder, file)) failed.add(file);
  }

  if (!context.mounted) return;

  if (failed.isEmpty) {
    showPositiveSnackBar(
      context,
      'Deleted ${pending.length} unreadable '
      'reading${pending.length == 1 ? '' : 's'}.',
    );
  } else {
    await alert(
      context,
      'These files could not be deleted:\n\n'
          '${failed.map((file) => '• $file').join('\n')}\n\n'
          'You can delete them from the Files page instead.',
      'Delete Failed',
    );
  }
}
