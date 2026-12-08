/// Health records kept on this device while not logged in to a Pod.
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

import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Reads and writes records under `healthpod/data/<feature>/` in the app's
/// private support directory, using the same file names as on the Pod.
///
/// Records here are plain JSON: there is no security key until the user logs
/// in. Logging in moves them to the Pod, encrypted, and removes them from
/// here, as does Sync To Pod on the Data page. The web has no such directory,
/// so there the store is always empty and saving needs a login.

class DeviceStore {
  DeviceStore._();

  /// Replaces the app support directory, for tests.

  @visibleForTesting
  static Directory? baseOverride;

  /// The directory holding every feature's records.

  static Future<Directory> _root() async {
    final base = baseOverride ?? await getApplicationSupportDirectory();
    return Directory(p.join(base.path, 'healthpod', 'data'));
  }

  /// The directory holding [feature]'s records.

  static Future<Directory> _dir(String feature) async =>
      Directory(p.join((await _root()).path, feature));

  /// The features that have a folder on this device.

  static Future<List<String>> features() async {
    if (kIsWeb) return [];

    final root = await _root();
    if (!await root.exists()) return [];

    return [
      await for (final entity in root.list())
        if (entity is Directory) p.basename(entity.path),
    ];
  }

  /// The contents of every record held for [feature], keyed by file name.

  static Future<Map<String, String>> readAll(String feature) async {
    if (kIsWeb) return {};

    final dir = await _dir(feature);
    if (!await dir.exists()) return {};

    final records = <String, String>{};
    await for (final entity in dir.list()) {
      if (entity is File) {
        records[p.basename(entity.path)] = await entity.readAsString();
      }
    }

    return records;
  }

  /// Saves [content] as [file] for [feature], replacing any earlier copy.

  static Future<void> write(String feature, String file, String content) async {
    if (kIsWeb) {
      throw UnsupportedError('Log in to your Pod to save data on the web.');
    }

    final dir = await _dir(feature);
    await dir.create(recursive: true);
    await File(p.join(dir.path, file)).writeAsString(content, flush: true);
  }

  /// Removes [file] for [feature]; a file already gone is not an error.

  static Future<void> delete(String feature, String file) async {
    if (kIsWeb) return;

    final target = File(p.join((await _dir(feature)).path, file));
    if (await target.exists()) await target.delete();
  }
}
