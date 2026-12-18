/// Local analysis confirmation, loading and result dialogue.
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
// FOR A PARTICULAR PURPOSE.  See the GNU General Public License for more
// details.
//
// You should have received a copy of the GNU General Public License along with
// this program.  If not, see <https://opensource.org/license/gpl-3-0>.

library;

import 'package:material_ui/material_ui.dart';

import 'package:healthpod/constants/analyser.dart';
import 'package:healthpod/features/bp/analyser/local_analysis_access.dart';
import 'package:healthpod/features/bp/analyser/local_analysis_runner.dart';
import 'package:healthpod/features/bp/analyser/local_analysis_session.dart';
import 'package:healthpod/features/bp/analyser/local_statistics.dart';
import 'package:healthpod/features/bp/obs/service.dart';
import 'package:healthpod/features/charts/widgets/bp_local_history_dialog.dart';

/// One owned route for confirmation, work and the existing local result.
/// No observations are read until Analyse is pressed. History reads summaries.
class BPLocalAnalyseDialog extends StatefulWidget {
  const BPLocalAnalyseDialog({
    super.key,
    required this.loadRecords,
    required this.analyse,
    required this.onLoadingChanged,
    this.loadCancellable,
    this.access,
  });

  final Future<BPReadReport> Function(BuildContext) loadRecords;
  final LocalBPSummary Function(Iterable<Object?>) analyse;
  final ValueChanged<bool> onLoadingChanged;
  final Future<BPReadReport> Function(
    BuildContext,
    LocalAnalysisCancellation,
    String user,
  )? loadCancellable;
  final LocalAnalysisAccess? access;

  @override
  State<BPLocalAnalyseDialog> createState() => _BPLocalAnalyseDialogState();
}

class _BPLocalAnalyseDialogState extends State<BPLocalAnalyseDialog> {
  bool _loading = false;
  bool _saving = false;
  final _token = LocalAnalysisCancellation();
  late final _access = widget.access ?? LocalAnalysisAccess();
  String? _title;
  String? _message;
  DialogRoute<void>? _historyRoute;

  Future<void> _history() async {
    if (_historyRoute != null) return;
    final route = DialogRoute<void>(
      context: context,
      builder: (_) => BPLocalHistoryDialog(access: _access),
    );
    _historyRoute = route;
    try {
      await Navigator.of(context, rootNavigator: true).push(route);
    } finally {
      if (identical(_historyRoute, route)) _historyRoute = null;
    }
  }

  /// Do not display late results behind an unrelated route, or after this
  /// dialogue has closed. Removing this exact route never pops another one.
  bool _canPresent() {
    if (!mounted) return false;
    final route = ModalRoute.of(context);
    if (route != null && route.isCurrent) return true;
    if (route != null && route.isActive) route.navigator?.removeRoute(route);
    return false;
  }

  void _finish(String title, String message) {
    if (!_canPresent()) return;
    setState(() {
      _loading = false;
      _title = title;
      _message = message;
    });
  }

  Future<void> _run() async {
    if (_loading || _title != null) return;
    setState(() => _loading = true);
    widget.onLoadingChanged(true);
    try {
      // Let the loading interface paint even when an injected/cached read
      // completes immediately. This is a frame boundary, not a timed delay.
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || !_canPresent()) return;

      try {
        final outcome = await runLocalAnalysis(
          access: _access,
          token: _token,
          read: (user) async {
            final report =
                await (widget.loadCancellable?.call(context, _token, user) ??
                    widget.loadRecords(context));
            if (!_canPresent()) _token.cancel();
            _token.check();
            return report;
          },
          analyse: widget.analyse,
          onSaving: () {
            if (mounted) setState(() => _saving = true);
          },
        );
        _token.check();
        _finish('Local analysis', outcome.message);
      } on BPSecurityKeyUnavailableException {
        // Dismissing the key prompt ends this workflow without a result or
        // error. Remove only our route, never a newer page above it.
        if (mounted) {
          final route = ModalRoute.of(context);
          if (route != null && route.isActive) {
            route.navigator?.removeRoute(route);
          }
        }
      } on LocalAnalysisCancelled {
        _finish(
          'Local analysis cancelled',
          'Analysis stopped. No result will be displayed. A Pod request already in progress may have completed; a snapshot write that had already started cannot be undone.',
        );
      } on LocalAnalysisBusy {
        _finish(
          'Local analysis is still finishing',
          'An earlier local analysis still has Pod requests in progress. Wait for it to finish before starting another.',
        );
      } on BPPodUnavailableException {
        _finish(
          'Local analysis requires Pod login',
          'Please log in to your Solid Pod to use Local Analyse. Only Pod records are analysed; device-only records are not included.',
        );
        return;
      } on LocalAnalysisCalculationFailure {
        _finish(
          'Local analysis unavailable',
          'Could not analyse your blood pressure records. Please try again.',
        );
      } catch (_) {
        _finish(
          'Local analysis unavailable',
          'Could not read your blood pressure records from your Pod. Check your connection and security key, then try again.',
        );
        return;
      }
    } finally {
      widget.onLoadingChanged(false);
    }
  }

  @override
  void dispose() {
    _token.cancel();
    final route = _historyRoute;
    final navigator = route?.navigator;
    if (route != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (navigator != null && navigator.mounted && route.isActive) {
          navigator.removeRoute(route);
        }
      });
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
        // Keep the operation owned until in-flight requests drain.
        canPop: !_loading,
        child: AlertDialog(
          scrollable: true,
          title: Text(
            _loading
                ? 'Analysing your blood pressure...'
                : _title ?? 'Analyse your blood pressure locally',
          ),
          content: SizedBox(
            width: Analyser.dialogWidth,
            child: _loading
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          semanticsLabel: 'Local analysis in progress',
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _token.isCancelled
                            ? 'Cancelling... Waiting for requests already in progress to finish.'
                            : _saving
                                ? 'Saving an encrypted statistical snapshot to your Solid Pod.'
                                : 'Reading and analysing observations from your Solid Pod.',
                      ),
                    ],
                  )
                : _message != null
                    ? Text(_message!)
                    : const Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Analyse the blood pressure observations stored in '
                            'your Solid Pod directly within HealthPod on this device.',
                          ),
                          SizedBox(height: 12),
                          Text(
                            'The Local Analyser calculates your average systolic '
                            'blood pressure, diastolic blood pressure and heart rate. '
                            'Your raw observations are not sent to the Central '
                            'Analyser through this local analysis workflow.',
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Only observations stored in your Solid Pod are included. '
                            'Device-only records are excluded. Pod login is required.',
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Completed analyses with valid observations are saved '
                            'as encrypted statistical snapshots in your Solid Pod. '
                            'These snapshots contain no raw observations.',
                          ),
                        ],
                      ),
          ),
          actions: _loading
              ? [
                  TextButton(
                    onPressed: _token.isCancelled
                        ? null
                        : () {
                            setState(_token.cancel);
                          },
                    child: const Text('Cancel'),
                  ),
                ]
              : _message != null
                  ? [
                      TextButton(
                        onPressed: _history,
                        child: const Text('Past Analyses'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Close'),
                      ),
                    ]
                  : [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: _history,
                        child: const Text('Past Analyses'),
                      ),
                      TextButton(
                        onPressed: _run,
                        child: const Text('Analyse'),
                      ),
                    ],
        ),
      );
}
