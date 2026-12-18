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

import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:solidpod/solidpod.dart'
    show SolidFunctionCallStatus, getResourcesInContainer, getDirUrl, readPod;
import 'package:solidui/solidui.dart' show getKeyFromUserIfRequired;

import 'package:healthpod/features/bp/bad_readings.dart';
import 'package:healthpod/features/bp/obs/model.dart';
import 'package:healthpod/features/survey/data.dart';
import 'package:healthpod/utils/delete_pod_file_with_fallback.dart';
import 'package:healthpod/utils/device_store.dart';
import 'package:healthpod/utils/format_timestamp_for_filename.dart';
import 'package:healthpod/utils/get_feature_path.dart';
import 'package:healthpod/utils/is_logged_in.dart';
import 'package:healthpod/utils/map_with_concurrency.dart';
import 'package:healthpod/utils/observation_folder_key.dart';

/// The analyser requires an authenticated Pod; device records are out of scope.
class BPPodUnavailableException implements Exception {
  const BPPodUnavailableException();
}

/// The security-key prompt finished without a usable key.
class BPSecurityKeyUnavailableException implements Exception {
  const BPSecurityKeyUnavailableException();
}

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

/// Handles loading/saving/deleting BP observations from the Pod, and from
/// this device for those saved while not logged in.

class BPEditorService {
  /// The type of data being handled.

  static const String feature = 'blood_pressure';

  /// Whether the last [loadData] found the user logged in to their Pod.

  bool podAvailable = false;

  /// Load all BP observations: those in the Pod when logged in, and those
  /// kept on this device, marked [BPObservation.isLocal].

  Future<List<BPObservation>> loadData(BuildContext context) async {
    podAvailable = await isLoggedIn();

    final fromPod = podAvailable && context.mounted
        ? await _loadFromPod(context)
        : <BPObservation>[];

    return [...fromPod, ...await _loadFromDevice()];
  }

  /// Load the observations kept on this device.

  Future<List<BPObservation>> _loadFromDevice() async {
    final observations = <BPObservation>[];
    final records = await DeviceStore.readAll(feature);

    for (final MapEntry(key: file, value: content) in records.entries) {
      try {
        final data = json.decode(content);
        if (data is Map<String, dynamic> && SurveyData.hasReading(data)) {
          observations.add(
            BPObservation.fromJson(data).copyWith(isLocal: true),
          );
        }
      } catch (e) {
        debugPrint('Error parsing device file $file: $e');
      }
    }

    return observations;
  }

  /// Load all BP observations from `healthpod/data/blood_pressure` directory.

  Future<List<BPObservation>> _loadFromPod(BuildContext context) async {
    final podDirPath = getFeaturePath(feature);
    final dirUrl = await getDirUrl(podDirPath);
    final resources = await getResourcesInContainer(dirUrl);

    final files = resources.files.where((f) => f.endsWith('.enc.ttl')).toList();

    if (files.isEmpty) return [];

    if (!context.mounted) return [];

    // Prompt for the security key once for the whole load. It used to be
    // asked for inside the loop, once per file, which repeated the same
    // check hundreds of times for no benefit.

    await getKeyFromUserIfRequired(
      context,
      const Text('Please enter your security key to access your health data'),
    );

    if (!context.mounted) return [];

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
        } catch (e) {
          // File might not exist anymore (deleted, moved, or corrupted).

          debugPrint('Error reading file $file: $e');
          return null;
        }
      },
    );

    final List<BPObservation> loadedObservations = [];
    final unreadable = <String>[];

    for (var i = 0; i < files.length; i++) {
      final content = contents[i];

      if (content == null ||
          content == SolidFunctionCallStatus.fail.toString() ||
          content == SolidFunctionCallStatus.notLoggedIn.toString()) {
        continue;
      }

      try {
        // Check if returns RDF instead of JSON.

        if (content.startsWith('@prefix') || content.contains('<http')) {
          continue;
        }

        final data = json.decode(content);

        // 20261128 gjw A file without a reading is offered for deletion below
        // rather than only logged, which left it on the Pod unnoticed.

        if (data is! Map<String, dynamic> || !SurveyData.hasReading(data)) {
          unreadable.add(files[i]);
          continue;
        }

        loadedObservations.add(BPObservation.fromJson(data));
      } on FormatException catch (e) {
        unreadable.add(files[i]);
        debugPrint('Error parsing file ${files[i]}: $e');
      } catch (e) {
        debugPrint('Error parsing file ${files[i]}: $e');
      }
    }

    // Not awaited, so the table shows behind the dialog.

    if (unreadable.isNotEmpty && context.mounted) {
      unawaited(offerToRemoveBadReadings(context, unreadable));
    }

    return loadedObservations;
  }

  /// Read only Pod records for analysis, without editor-specific validation.
  ///
  /// Missing timestamps and heart rates are accepted by the statistical core.
  /// Unlike the editor load, this never loads device files or offers deletion.
  /// Optional dependencies exercise the key gate without real Pod requests.
  Future<BPReadReport> loadDecryptedRecords(
    BuildContext context, {
    bool Function()? isCancelled,
    String? ownerWebId,
    Future<bool> Function()? checkLogin,
    Future<List<String>> Function()? listFiles,
    Future<bool> Function(BuildContext, Widget)? requestKey,
    Future<String> Function(String, {String? ownerWebId})? readRecord,
  }) async {
    // The SDK cannot abort HTTP requests. Stop scheduling further file reads
    // when cancelled; the caller drains outstanding reads and discards them.
    bool stopped() => isCancelled?.call() ?? false;
    if (!await (checkLogin ?? isLoggedIn)()) {
      throw const BPPodUnavailableException();
    }
    if (!context.mounted || stopped()) return const BPReadReport([], 0, 0);

    final List<String> availableFiles;
    if (listFiles != null) {
      availableFiles = await listFiles();
    } else {
      final dirUrl =
          await getDirUrl(getFeaturePath(feature), webId: ownerWebId);
      if (stopped()) return const BPReadReport([], 0, 0);
      availableFiles = (await getResourcesInContainer(dirUrl)).files;
    }
    if (stopped()) return const BPReadReport([], 0, 0);
    final files = availableFiles.where((f) => f.endsWith('.enc.ttl')).toList();
    if (files.isEmpty || !context.mounted) {
      return const BPReadReport([], 0, 0);
    }

    final hasKey = await (requestKey ?? getKeyFromUserIfRequired)(
      context,
      const Text('Please enter your security key to access your health data'),
    );
    // A dismissed prompt is not an empty dataset or a failed Pod read.
    // Stop before scheduling any observation reads.
    if (!hasKey) throw const BPSecurityKeyUnavailableException();
    if (!context.mounted || stopped()) return const BPReadReport([], 0, 0);

    final contents = await mapWithConcurrency<String, String?>(
      files,
      (file) async {
        if (stopped()) return null;
        try {
          return await (readRecord ?? readPod)(
            '$feature/$file',
            ownerWebId: ownerWebId,
          );
        } catch (_) {
          return null;
        }
      },
    );
    return parseDecryptedBPRecords(contents);
  }

  /// Save a BP observation to Pod. If this is an existing observation update,
  /// remove the old file first. An observation kept on this device is saved
  /// there instead.

  Future<void> saveObservationToPod({
    required BuildContext context,
    required BPObservation observation,
    required bool isNew,
    required BPObservation? oldObservation,
  }) async {
    if (observation.isLocal) {
      if (!isNew && oldObservation != null) {
        final old = _filenameFromTimestamp(oldObservation.timestamp);
        await DeviceStore.delete(feature, old);
      }

      final file = _filenameFromTimestamp(observation.timestamp);
      await DeviceStore.write(feature, file, json.encode(observation.toJson()));
      return;
    }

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
    if (observation.isLocal) {
      final file = _filenameFromTimestamp(observation.timestamp);
      await DeviceStore.delete(feature, file);
      return;
    }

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

  /// Copies [local] observations from this device to the Pod, removing each
  /// from the device once written. Returns those left on the device: a Pod
  /// file of the same name already exists, or the write failed.

  Future<List<BPObservation>> syncToPod(List<BPObservation> local) async {
    final dirUrl = await getDirUrl(getFeaturePath(feature));
    final inPod = (await getResourcesInContainer(dirUrl)).files.toSet();
    final remaining = <BPObservation>[];

    for (final obs in local) {
      final file = _filenameFromTimestamp(obs.timestamp);

      // 20261128 gjw Only an observation not already in the Pod is copied.
      // One whose file name is taken stays on the device to be looked at,
      // rather than overwriting the Pod copy or being silently dropped.

      if (inPod.contains(file)) {
        remaining.add(obs);
        continue;
      }

      try {
        await writeHealthRecord('$feature/$file', json.encode(obs.toJson()));
        await DeviceStore.delete(feature, file);
      } catch (e) {
        debugPrint('Error syncing $file to the Pod: $e');
        remaining.add(obs);
      }
    }

    return remaining;
  }

  /// Helper to generate the consistent file name from an observation's timestamp.

  String _filenameFromTimestamp(DateTime dt) {
    final formatted = formatTimestampForFilename(dt);
    return '${feature}_$formatted.json.enc.ttl';
  }
}
