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

import 'package:healthpod/features/bp/analyser/local_model.dart';

/// Signals cancellation, including an expired or changed account.
class LocalAnalysisCancelled implements Exception {
  const LocalAnalysisCancelled();
}

class LocalAnalysisBusy implements Exception {}

/// Cooperative cancellation: never claims to abort an in-flight HTTP request.
class LocalAnalysisCancellation {
  bool _cancelled = false;
  bool get isCancelled => _cancelled;
  void cancel() => _cancelled = true;
  void check() {
    if (_cancelled) throw const LocalAnalysisCancelled();
  }
}

/// One account only, in memory. No preferences or disk persistence.
class LocalAnalysisCache {
  static final instance = LocalAnalysisCache();
  String? _user;
  int _generation = 0;

  /// Invalidates identity lookups that started before logout/account changes.
  int get generation => _generation;
  LocalModel? _latest;
  String? _file;
  Object? _running;
  LocalAnalysisCancellation? _runningToken;

  /// Retained even across logout until outstanding requests have drained.
  void Function() acquireRun(
    LocalAnalysisSession session,
    LocalAnalysisCancellation token,
  ) {
    session.check();
    if (_running != null) throw LocalAnalysisBusy();
    final operation = Object();
    _running = operation;
    _runningToken = token;
    return () {
      if (identical(_running, operation)) {
        _running = null;
        _runningToken = null;
      }
    };
  }

  void synchronise(String? user) {
    if (_user == user) return;
    clear();
    _user = user;
  }

  void clear() {
    _runningToken?.cancel();
    _user = null;
    _latest = null;
    _file = null;
    _generation++;
  }

  LocalAnalysisSession session(String user) {
    synchronise(user);
    return LocalAnalysisSession._(this, user, _generation);
  }

  LocalModel? latest(String user) => _user == user ? _latest : null;

  void remember(LocalAnalysisSession session, LocalModel model, String? file) {
    session.check();
    // Runs are serialised. Completion order stays valid after clock changes.
    _latest = model;
    _file = file;
  }

  void deleted(LocalAnalysisSession session, String file) {
    session.check();
    if (_file == file) {
      _latest = null;
      _file = null;
    }
  }
}

/// The generation also detects logout followed by login to the same account.
class LocalAnalysisSession {
  LocalAnalysisSession._(this._cache, this.user, this._generation);
  final LocalAnalysisCache _cache;
  final String user;
  final int _generation;

  void check() {
    if (_cache._user != user || _cache._generation != _generation) {
      throw const LocalAnalysisCancelled();
    }
  }
}
