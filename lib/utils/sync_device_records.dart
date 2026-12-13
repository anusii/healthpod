/// Move the records saved on this device into the Pod.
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

import 'package:material_ui/material_ui.dart';
import 'package:solidpod/solidpod.dart';

import 'package:healthpod/utils/device_store.dart';
import 'package:healthpod/utils/get_feature_path.dart';
import 'package:healthpod/utils/observation_folder_key.dart';

/// Writes every record kept on this device to the same folder and file name
/// in the Pod, encrypted, and removes it from the device. Called once logged
/// in and the feature folders exist. Returns the number of records moved.
///
/// A record whose file name is already in the Pod, or whose write fails,
/// stays on the device rather than overwriting the Pod copy or being lost.

Future<int> syncDeviceRecordsToPod() async {
  var moved = 0;

  for (final feature in await DeviceStore.features()) {
    final records = await DeviceStore.readAll(feature);
    if (records.isEmpty) continue;

    try {
      final dirUrl = await getDirUrl(getFeaturePath(feature));
      final inPod = (await getResourcesInContainer(dirUrl)).files.toSet();

      for (final MapEntry(key: file, value: content) in records.entries) {
        if (inPod.contains(file)) continue;
        await writeHealthRecord('$feature/$file', content);
        await DeviceStore.delete(feature, file);
        moved++;
      }
    } catch (e) {
      debugPrint('Error moving $feature records to the Pod: $e');
    }
  }

  return moved;
}
