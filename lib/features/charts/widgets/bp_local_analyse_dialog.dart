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
import 'package:healthpod/features/bp/analyser/local_statistics.dart';
import 'package:healthpod/features/bp/obs/service.dart';

/// One owned route for confirmation, work and the existing local result.
/// No observations are read until Analyse is pressed. History and storage
/// remain separate responsibilities and are not available in this dialogue.
class BPLocalAnalyseDialog extends StatefulWidget {
  const BPLocalAnalyseDialog({
    super.key,
    required this.loadRecords,
    required this.analyse,
    required this.onLoadingChanged,
  });

  final Future<BPReadReport> Function(BuildContext) loadRecords;
  final LocalBPSummary Function(Iterable<Object?>) analyse;
  final ValueChanged<bool> onLoadingChanged;

  @override
  State<BPLocalAnalyseDialog> createState() => _BPLocalAnalyseDialogState();
}

class _BPLocalAnalyseDialogState extends State<BPLocalAnalyseDialog> {
  bool _loading = false;
  String? _title;
  String? _message;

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

      late final BPReadReport report;
      try {
        report = await widget.loadRecords(context);
        if (report.unreadable > 0 &&
            report.unreadable == report.skipped &&
            report.records.isEmpty) {
          throw StateError('No records could be read');
        }
      } on BPPodUnavailableException {
        _finish(
          'Local analysis requires Pod login',
          'Please log in to your Solid Pod to use Local Analyse. Only Pod records are analysed; device-only records are not included.',
        );
        return;
      } catch (_) {
        _finish(
          'Local analysis unavailable',
          'Could not read your blood pressure records from your Pod. Check your connection and security key, then try again.',
        );
        return;
      }
      if (!_canPresent()) return;

      late final LocalBPSummary result;
      try {
        // This verified computation is synchronous and intentionally unchanged.
        // A sufficiently large future workload may need background execution.
        result = widget.analyse(report.records);
      } catch (_) {
        _finish(
          'Local analysis unavailable',
          'Could not analyse your blood pressure records. Please try again.',
        );
        return;
      }

      String line(String label, LocalMeasure measure, String unit) {
        final value = measure.displayAverage;
        return '$label: ${value == null ? 'No valid values' : '${value.toStringAsFixed(1)} $unit'} (${measure.count} valid)';
      }

      _finish(
        'Local analysis',
        [
          'Source: your Solid Pod only. Device-only records are not included.',
          'Valid blood pressure records: ${result.observationCount}',
          'Unreadable or invalid records skipped: ${report.skipped + result.skippedCount}',
          line('Systolic', result.systolic, 'mmHg'),
          line('Diastolic', result.diastolic, 'mmHg'),
          line('Heart rate', result.heartRate, 'bpm'),
        ].join('\n\n'),
      );
    } finally {
      widget.onLoadingChanged(false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
        // Closing the initial/result dialogue is safe. Closing a loading
        // dialogue would hide work that these Pod APIs cannot yet abort.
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
                ? const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          semanticsLabel: 'Local analysis in progress',
                        ),
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Reading and analysing observations from your Solid Pod.',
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
                        ],
                      ),
          ),
          actions: _loading
              ? null
              : _message != null
                  ? [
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
                        onPressed: _run,
                        child: const Text('Analyse'),
                      ),
                    ],
        ),
      );
}
