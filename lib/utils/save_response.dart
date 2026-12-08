/// Save survey responses to the Pod when logged in, otherwise on this device.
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

import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'package:healthpod/utils/device_store.dart';
import 'package:healthpod/utils/format_timestamp_for_filename.dart';
import 'package:healthpod/utils/is_logged_in.dart';
import 'package:healthpod/utils/save_response_pod.dart';

/// Saves [responses] into the [podPath] folder as a file named from
/// [filePrefix] and the time: in the Pod when logged in, otherwise on this
/// device under the same name, to be moved to the Pod at the next login by
/// `syncDeviceRecordsToPod`. Returns true when saved to the Pod.
///
/// Throws when the save fails, including on the web while not logged in, as
/// the web has no device store.

Future<bool> saveResponse({
  required BuildContext context,
  required Map<String, dynamic> responses,
  required String podPath,
  required String filePrefix,
}) async {
  if (await isLoggedIn()) {
    if (!context.mounted) return false;
    await saveResponseToPod(
      context: context,
      responses: responses,
      podPath: podPath,
      filePrefix: filePrefix,
    );
    return true;
  }

  final stamp = formatTimestampForFilename(DateTime.now());
  await DeviceStore.write(
    podPath,
    '${filePrefix}_$stamp.json.enc.ttl',
    const JsonEncoder.withIndent('  ').convert({
      'timestamp': DateTime.now().toIso8601String(),
      'responses': responses,
    }),
  );
  return false;
}
