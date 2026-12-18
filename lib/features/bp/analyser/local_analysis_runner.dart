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

import 'package:healthpod/features/bp/analyser/local_analysis_access.dart';
import 'package:healthpod/features/bp/analyser/local_analysis_session.dart';
import 'package:healthpod/features/bp/analyser/local_model.dart';
import 'package:healthpod/features/bp/analyser/local_statistics.dart';
import 'package:healthpod/features/bp/obs/service.dart';

class LocalAnalysisReadFailure implements Exception {}

class LocalAnalysisCalculationFailure implements Exception {}

class LocalAnalysisOutcome {
  const LocalAnalysisOutcome(this.model, this.saved);
  final LocalModel model;
  final bool saved;

  String get message =>
      '${model.describe()}\n\n${model.summary.observationCount == 0 ? 'No valid observations. Nothing was saved.' : saved ? 'Saved as an encrypted snapshot in your Solid Pod.' : 'Result calculated, but saving could not be confirmed. A snapshot may already exist in Past Analyses. Check your Pod connection and security key before retrying.'}';
}

/// Separate calculation, storage and UI. Every new run invokes the Pod loader;
/// the in-memory cache is never substituted for current observations.
Future<LocalAnalysisOutcome> runLocalAnalysis({
  required LocalAnalysisAccess access,
  required LocalAnalysisCancellation token,
  required Future<BPReadReport> Function(String user) read,
  required LocalBPSummary Function(Iterable<Object?>) analyse,
  required void Function() onSaving,
}) async {
  final session = await access.begin(token);
  final release = access.cache.acquireRun(session, token);
  try {
    Future<void> guard() => access.check(session, token);
    await guard();
    late final BPReadReport report;
    try {
      report = await read(session.user);
      if (report.unreadable > 0 &&
          report.unreadable == report.skipped &&
          report.records.isEmpty) {
        throw StateError('No readable records');
      }
    } on BPSecurityKeyUnavailableException {
      // Preserve this silent stop instead of converting it to a read failure.
      // The outer finally releases the run without calculation or storage.
      rethrow;
    } on BPPodUnavailableException {
      rethrow;
    } catch (_) {
      token.check();
      throw LocalAnalysisReadFailure();
    }
    await guard();
    late final LocalBPSummary summary;
    try {
      summary = analyse(report.records);
    } catch (_) {
      throw LocalAnalysisCalculationFailure();
    }
    final model = LocalModel.fromAnalysis(
      createdAt: access.now(),
      summary: summary,
      readSkipped: report.skipped,
      unreadable: report.unreadable,
    );
    // This await yields after synchronous calculation and before any persistence.
    await guard();
    String? file;
    if (summary.observationCount > 0) {
      onSaving();
      try {
        file = await access.store.save(model, session.user, guard);
      } on LocalAnalysisCancelled {
        rethrow;
      } catch (_) {
        // Never log SDK exceptions (they can contain URLs or decrypted content).
        // Keep the calculated result even when storage fails.
      }
      await guard();
      access.cache.remember(session, model, file);
    }
    return LocalAnalysisOutcome(model, file != null);
  } finally {
    release();
  }
}
