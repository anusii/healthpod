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

import 'package:healthpod/features/bp/analyser/local_analysis_session.dart';
import 'package:healthpod/features/bp/analyser/local_model_store.dart';
import 'package:healthpod/features/bp/obs/service.dart';
import 'package:healthpod/utils/fetch_web_id.dart';

/// Dependencies shared by a local run and its history, injectable in tests.
class LocalAnalysisAccess {
  LocalAnalysisAccess({
    Future<String?> Function()? currentUser,
    LocalModelStore? store,
    LocalAnalysisCache? cache,
    DateTime Function()? now,
  })  : currentUser = currentUser ?? fetchWebId,
        store = store ?? LocalModelStore(),
        cache = cache ?? LocalAnalysisCache.instance,
        now = now ?? DateTime.now;

  final Future<String?> Function() currentUser;
  final LocalModelStore store;
  final LocalAnalysisCache cache;
  final DateTime Function() now;

  Future<LocalAnalysisSession> begin(LocalAnalysisCancellation token) async {
    token.check();
    final generation = cache.generation;
    final user = await currentUser();
    token.check();
    if (cache.generation != generation) throw const LocalAnalysisCancelled();
    cache.synchronise(user);
    if (user == null || user.isEmpty) throw const BPPodUnavailableException();
    return cache.session(user);
  }

  Future<void> check(
    LocalAnalysisSession session,
    LocalAnalysisCancellation token,
  ) async {
    token.check();
    session.check();
    final user = await currentUser();
    token.check();
    // A late lookup from an old history window must not clear the new user's
    // cache or cancel their operation. Check again before mutating the cache.
    session.check();
    cache.synchronise(user);
    session.check();
  }
}
