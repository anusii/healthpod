/// Blood pressure observation service.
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
/// Authors: Ashley Tang.

library;

import 'dart:convert';

import 'package:flutter/material.dart';

import 'package:solidpod/solidpod.dart'
    show SolidFunctionCallStatus, getResourcesInContainer, getDirUrl, readPod;
import 'package:solidui/solidui.dart' show getKeyFromUserIfRequired;

import 'package:healthpod/features/bp/obs/model.dart';
import 'package:healthpod/utils/delete_pod_file_with_fallback.dart';
import 'package:healthpod/utils/format_timestamp_for_filename.dart';
import 'package:healthpod/utils/get_feature_path.dart';
import 'package:healthpod/utils/map_with_concurrency.dart';
import 'package:healthpod/utils/observation_folder_key.dart';

/// Decrypted JSON records and the number that could not be read or decoded.
class BPReadReport {
  const BPReadReport(this.records, this.skipped, this.unreadable);
  final List<String> records;
  final int skipped;
  final int unreadable;
}

/// Validate the JSON envelope without requiring optional observation fields.
BPReadReport parseDecryptedBPRecords(List<String?> contents) {
  final records = <String>[];
  var skipped = 0;
  var unreadable = 0;
  for (final content in contents) {
    if (content == null ||
        content == SolidFunctionCallStatus.fail.toString() ||
        content == SolidFunctionCallStatus.notLoggedIn.toString()) {
      skipped++;
      unreadable++;
      continue;
    }
    try {
      if (json.decode(content) is! Map<String, dynamic>) {
        throw const FormatException();
      }
      records.add(content);
    } on FormatException {
      skipped++;
    }
  }
  return BPReadReport(records, skipped, unreadable);
}

/// Handles loading/saving/deleting BP observations from the Pod.
class BPEditorService {
  /// The type of data being handled.

  static const String feature = 'blood_pressure';

  /// Load all BP observations from `healthpod/data/blood_pressure` directory.

  Future<List<BPObservation>> loadData(BuildContext context) async {
    final report = await loadDecryptedRecords(context);
    final observations = <BPObservation>[];
    for (final record in report.records) {
      try {
        observations.add(BPObservation.fromJson(json.decode(record)));
      } catch (_) {
        debugPrint('A blood pressure record could not be parsed.');
      }
    }
    return observations;
  }

  /// Read decrypted records without requiring heart rate or timestamp.
  Future<BPReadReport> loadDecryptedRecords(BuildContext context) async {
    final podDirPath = getFeaturePath(feature);
    final dirUrl = await getDirUrl(podDirPath);
    final resources = await getResourcesInContainer(dirUrl);

    final files = resources.files.where((f) => f.endsWith('.enc.ttl')).toList();

    if (files.isEmpty) return const BPReadReport([], 0, 0);

    if (!context.mounted) return const BPReadReport([], 0, 0);

    // Prompt for the security key once for the whole load. It used to be
    // asked for inside the loop, once per file, which repeated the same
    // check hundreds of times for no benefit.

    await getKeyFromUserIfRequired(
      context,
      const Text('Please enter your security key to access your health data'),
    );

    if (!context.mounted) return const BPReadReport([], 0, 0);

    // Read the files with several requests in flight. Each reading is its own
    // file on the POD, and the reads are independent, so waiting for one
    // round trip before starting the next made load time grow directly with
    // the server's latency.

    final contents = await mapWithConcurrency<String, String?>(
      files,
      (file) async {
        try {
          // Use relative path for file operations to match writePod behaviour.

          return await readPod('$feature/$file');
        } catch (_) {
          // File might not exist anymore (deleted, moved, or corrupted).

          return null;
        }
      },
    );

    return parseDecryptedBPRecords(contents);
  }

  /// Save a BP observation to Pod. If this is an existing observation update,
  /// remove the old file first.

  Future<void> saveObservationToPod({
    required BuildContext context,
    required BPObservation observation,
    required bool isNew,
    required BPObservation? oldObservation,
  }) async {
    try {
      // Delete old file if not a new observation.

      if (!isNew && oldObservation != null) {
        try {
          final oldFilename = _filenameFromTimestamp(oldObservation.timestamp);

          // Check if the old file exists before attempting to delete it.

          final podDirPath = getFeaturePath(feature);
          final dirUrl = await getDirUrl(podDirPath);
          final resources = await getResourcesInContainer(dirUrl);

          // Use the utility function to handle file deletion with fallback options.

          await deletePodFileWithFallback(
            dataType: feature,
            filename: oldFilename,
            timestamp: oldObservation.timestamp,
            resources: resources,
          );
        } catch (e) {
          // Log the error but continue with saving the new file.

          debugPrint('Error deleting old observation file: $e');
        }
      }

      // Write new file.

      final newFilename = _filenameFromTimestamp(observation.timestamp);
      final jsonData = json.encode(observation.toJson());

      if (!context.mounted) return;

      // Observations inherit the folder's key and ACL, so sharing the folder
      // shares this one as well.

      await writeHealthRecord('$feature/$newFilename', jsonData);
    } catch (e) {
      debugPrint('Error saving observation: $e');
      throw Exception('Failed to save blood pressure observation: $e');
    }
  }

  /// Delete an observation's file from Pod.

  Future<void> deleteObservationFromPod(
    BuildContext context,
    BPObservation observation,
  ) async {
    try {
      // Log the resources in the directory for debugging.

      final podDirPath = getFeaturePath(feature);
      final dirUrl = await getDirUrl(podDirPath);
      final resources = await getResourcesInContainer(dirUrl);

      // Try with the current format (T separator).

      final filename = _filenameFromTimestamp(observation.timestamp);

      // Use the utility function to handle file deletion with fallback options.

      final deleted = await deletePodFileWithFallback(
        dataType: feature,
        filename: filename,
        timestamp: observation.timestamp,
        resources: resources,
      );

      if (!deleted) {
        // If no file was deleted, throw an exception.

        throw Exception('No matching file found for deletion');
      }
    } catch (e) {
      debugPrint('Error deleting observation: $e');
      // Rethrow with more context to help debugging.

      throw Exception('Failed to delete blood pressure observation: $e');
    }
  }

  /// Helper to generate the consistent file name from an observation's timestamp.

  String _filenameFromTimestamp(DateTime dt) {
    final formatted = formatTimestampForFilename(dt);
    return '${feature}_$formatted.json.enc.ttl';
  }
}
