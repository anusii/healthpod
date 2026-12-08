/// Handle survey submissions, saving to the Pod or else to this device.
///
// Time-stamp: <Wednesday 2025-02-12 15:50:35 +1100 Graham Williams>
///
/// Copyright (C) 2024-2025, Software Innovation Institute, ANU.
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
/// Authors: Ashley Tang
library;

import 'package:material_ui/material_ui.dart';
import 'package:solidui/solidui.dart' show showPositiveSnackBar;

import 'package:healthpod/dialogs/alert.dart';
import 'package:healthpod/utils/save_response.dart';

/// Saves a survey's [responses] into the [podPath] folder, as files named
/// from [filePrefix], and confirms it, naming the [record] saved, such as
/// "Activity".
///
/// 20261208 gjw Saved straight away, with no dialog asking where: to the Pod
/// when logged in, and otherwise to this device until the next login moves it
/// to the Pod, as blood pressure readings already were.

Future<void> handleSurveySubmit({
  required BuildContext context,
  required Map<String, dynamic> responses,
  required String podPath,
  required String filePrefix,
  required String record,
}) async {
  final bool toPod;
  try {
    toPod = await saveResponse(
      context: context,
      responses: responses,
      podPath: podPath,
      filePrefix: filePrefix,
    );
  } catch (e) {
    if (context.mounted) {
      await alert(context, 'The $record was not saved: $e', 'Save Failed');
    }
    return;
  }

  if (!context.mounted) return;

  showPositiveSnackBar(
    context,
    toPod
        ? '$record saved to your Pod.'
        : '$record saved on this device. It moves to your Pod when you next '
            'log in.',
  );
}
