/// Local analysis snapshots and lifecycle support.
///
/// Copyright (C) 2026, Software Innovation Institute, ANU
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
// FOR A PARTICULAR PURPOSE. See the GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License along with
// this program. If not, see <https://opensource.org/license/gpl-3-0>.

library;

import 'dart:math';

import 'package:healthpod/features/bp/analyser/local_model.dart';
import 'package:healthpod/features/bp/analyser/local_model_pod.dart';

typedef LocalModelGuard = Future<void> Function();

/// Encrypted, independent history; no remote-analysis document dependency.
class LocalModelStore {
  LocalModelStore({LocalModelPod? pod, Random? random})
      : _pod = pod ?? SolidLocalModelPod(),
        _random = random ?? Random.secure();

  static const folder = 'local_models/blood_pressure';
  final LocalModelPod _pod;
  final Random _random;
  static final _filePattern =
      RegExp(r'^local-bp-[0-9]+-[0-9a-f]{32}\.json\.enc\.ttl$');

  static bool isSnapshot(String name) {
    final match = _filePattern.firstMatch(name);
    if (match == null || match.end != name.length) return false;
    final stamp = int.tryParse(name.split('-')[2]);
    // Keep names safe on JavaScript as well as Native (exact integer range).
    return stamp != null && stamp >= 0 && stamp <= 9007199254740991;
  }

  static DateTime timestampOf(String name) {
    if (!isSnapshot(name)) throw const FormatException('Invalid snapshot name');
    return DateTime.fromMicrosecondsSinceEpoch(
      int.parse(name.split('-')[2]),
      isUtc: true,
    );
  }

  Future<String> _directory(String user, LocalModelGuard guard) async {
    await guard();
    final url = await _pod.directory(folder, user);
    await guard();
    return url;
  }

  Future<String> save(
    LocalModel model,
    String user,
    LocalModelGuard guard,
  ) async {
    // Validate our outgoing schema too; it never contains raw observations.
    LocalModel.decode(model.encode());
    if (model.summary.observationCount == 0) {
      throw StateError('Empty analyses are not saved');
    }
    final stamp = model.createdAt.microsecondsSinceEpoch;
    if (stamp < 0 || stamp > 9007199254740991) {
      throw const FormatException('Unrepresentable snapshot time');
    }
    for (final path in ['local_models', folder]) {
      await guard();
      final url = await _pod.directory(path, user);
      await guard();
      final exists = await _pod.exists(url);
      await guard();
      if (!exists) {
        await _pod.createPrivateDirectory(url, user);
        await guard();
      }
    }
    final url = await _directory(user, guard);
    final nonce = List.generate(
      16,
      (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    final name =
        'local-bp-${model.createdAt.microsecondsSinceEpoch}-$nonce.json.enc.ttl';
    await guard();
    // 128 random bits + UTC microseconds; SDK overwrite:false is a second
    // safeguard. The SDK has no abort API: an already-started write may finish.
    await _pod.writeEncrypted('$url$name', model.encode(), user);
    await guard();
    return name;
  }

  Future<List<String>> list(String user, LocalModelGuard guard) async {
    final url = await _directory(user, guard);
    final exists = await _pod.exists(url);
    await guard();
    if (!exists) return [];
    final names = (await _pod.list(url)).where(isSnapshot).toList();
    await guard();
    names.sort((a, b) {
      final byTime = timestampOf(b).compareTo(timestampOf(a));
      return byTime == 0 ? b.compareTo(a) : byTime;
    });
    return names;
  }

  Future<LocalModel> load(
    String name,
    String user,
    LocalModelGuard guard,
  ) async {
    if (!isSnapshot(name)) throw const FormatException('Invalid snapshot name');
    final url = await _directory(user, guard);
    final content = await _pod.read('$url$name', user);
    await guard();
    final model = LocalModel.decode(content);
    if (model.createdAt != timestampOf(name)) {
      throw const FormatException('Snapshot time does not match filename');
    }
    return model;
  }

  Future<void> delete(String name, String user, LocalModelGuard guard) async {
    if (!isSnapshot(name)) throw const FormatException('Invalid snapshot name');
    final url = '${await _directory(user, guard)}$name';
    final exists = await _pod.exists(url);
    await guard();
    if (!exists) return; // Idempotent; no guessed URLs or broad deletions.
    await _pod.delete(url);
    await guard();
  }
}
