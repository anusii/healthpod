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

import 'package:healthpod/features/bp/analyser/local_analysis_access.dart';
import 'package:healthpod/features/bp/analyser/local_analysis_session.dart';
import 'package:healthpod/features/bp/analyser/local_model_pod.dart';
import 'package:healthpod/features/bp/analyser/local_model_store.dart';

/// No network, real WebID, health records or credentials.
class MemoryLocalModelPod implements LocalModelPod {
  final files = <String, String>{};
  final directories = <String>{};
  final deleted = <String>[];
  int writes = 0;
  bool failWrite = false;
  bool failAfterWrite = false;
  bool failList = false;
  bool failRead = false;
  bool failDelete = false;
  Future<void> Function()? beforeWrite;
  Future<void> Function()? beforeRead;
  @override
  Future<String> directory(String folder, String user) async =>
      '$user/healthpod/data/$folder/';
  @override
  Future<bool> exists(String url) async =>
      directories.contains(url) || files.containsKey(url);
  @override
  Future<void> createPrivateDirectory(String url, String user) async =>
      directories.add(url);
  @override
  Future<List<String>> list(String url) async {
    if (failList) throw StateError('synthetic list failure');
    return files.keys
        .where((f) => f.startsWith(url))
        .map((f) => f.substring(url.length))
        .toList();
  }

  @override
  Future<String> read(String url, String user) async {
    await beforeRead?.call();
    if (failRead) throw StateError('synthetic read failure');
    return files[url]!;
  }

  @override
  Future<void> writeEncrypted(String url, String content, String user) async {
    writes++;
    await beforeWrite?.call();
    if (failWrite || files.containsKey(url)) {
      throw StateError('synthetic write failure');
    }
    files[url] = content;
    if (failAfterWrite) throw StateError('synthetic completion failure');
  }

  @override
  Future<void> delete(String url) async {
    if (failDelete) throw StateError('synthetic delete failure');
    deleted.add(url);
    files.remove(url);
  }
}

LocalAnalysisAccess testLocalAccess({
  MemoryLocalModelPod? pod,
  Future<String?> Function()? currentUser,
  LocalAnalysisCache? cache,
  DateTime Function()? now,
}) =>
    LocalAnalysisAccess(
      currentUser: currentUser ?? () async => 'https://synthetic.invalid/alice',
      cache: cache ?? LocalAnalysisCache(),
      now: now,
      store: LocalModelStore(
        pod: pod ?? MemoryLocalModelPod(),
        random: Random(42),
      ),
    );
