/// Upload JSON file to POD.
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
/// Authors: Ashley Tang

library;

import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:solidpod/solidpod.dart';

import 'package:healthpod/utils/format_timestamp_for_filename.dart';
import 'package:healthpod/utils/observation_folder_key.dart';

/// Uploads JSON data directly to POD.
///
/// Useful for saving structured data like survey responses.
/// This version works on both web and non-web platforms by using writePod
/// directly, through [writeHealthRecord].

Future<SolidFunctionCallStatus> uploadJsonToPod({
  required Map<String, dynamic> data,
  required String targetPath,
  required String fileNamePrefix,
  required BuildContext context,
  void Function(bool)? onProgressChange,
  void Function()? onSuccess,
}) async {
  try {
    onProgressChange?.call(true);

    // Create the JSON content.

    final jsonString = const JsonEncoder.withIndent('  ').convert(data);

    // Create filename with timestamp.

    final timestamp = formatTimestampForFilename(DateTime.now());
    final fileName = '${fileNamePrefix}_$timestamp.json.enc.ttl';

    // Clean target path - remove leading slash if present.

    String cleanTargetPath =
        targetPath.startsWith('/') ? targetPath.substring(1) : targetPath;

    // Construct the full file path.

    final filePath =
        cleanTargetPath.isEmpty ? fileName : '$cleanTargetPath/$fileName';

    // Guard against using context across async gaps.
    if (!context.mounted) {
      // Widget no longer mounted, skipping upload.

      return SolidFunctionCallStatus.fail;
    }

    // Encrypted on every platform; inside an observation folder the file
    // inherits the folder's key and ACL.

    await writeHealthRecord(filePath, jsonString, overwrite: true);

    onSuccess?.call();

    return SolidFunctionCallStatus.success;
  } catch (e, stackTrace) {
    debugPrint('💥 uploadJsonToPod: ERROR during upload: $e');
    debugPrint('💥 uploadJsonToPod: Error type: ${e.runtimeType}');
    debugPrint('💥 uploadJsonToPod: Stack trace: $stackTrace');
    debugPrint('Error uploading JSON to POD: $e');
    rethrow;
  } finally {
    onProgressChange?.call(false);
  }
}
