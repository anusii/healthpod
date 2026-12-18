/// Analyse decrypted blood pressure records within the application.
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

import 'package:healthpod/features/bp/analyser/local_statistics.dart';
import 'package:healthpod/features/bp/obs/service.dart';

class BPLocalAnalyseButton extends StatefulWidget {
  const BPLocalAnalyseButton({super.key, this.loadRecords, this.analyse});

  /// Optional dependencies allow the workflow to be tested without a Pod.
  final Future<BPReadReport> Function(BuildContext)? loadRecords;
  final LocalBPSummary Function(Iterable<Object?>)? analyse;

  @override
  State<BPLocalAnalyseButton> createState() => _BPLocalAnalyseButtonState();
}

class _BPLocalAnalyseButtonState extends State<BPLocalAnalyseButton> {
  bool _busy = false;

  Future<void> _run() async {
    setState(() => _busy = true);
    try {
      late final BPReadReport report;
      try {
        report = await (widget.loadRecords ??
            BPEditorService().loadDecryptedRecords)(context);
        if (report.unreadable > 0 &&
            report.unreadable == report.skipped &&
            report.records.isEmpty) {
          throw StateError('No records could be read');
        }
      } on BPSecurityKeyUnavailableException {
        // The user dismissed the key prompt (or no usable key is available).
        // The outer finally restores the button so the user can retry.
        return;
      } on BPPodUnavailableException {
        if (mounted) {
          await _show(
            'Local analysis requires Pod login',
            'Please log in to your Solid Pod to use Local Analyse. Only Pod records are analysed; device-only records are not included.',
          );
        }
        return;
      } catch (_) {
        if (mounted) {
          await _show(
            'Local analysis unavailable',
            'Could not read your blood pressure records from your Pod. Check your connection and security key, then try again.',
          );
        }
        return;
      }
      if (!mounted) return;
      late final LocalBPSummary result;
      try {
        result = (widget.analyse ?? summariseLocalBP)(report.records);
      } catch (_) {
        if (mounted) {
          await _show(
            'Local analysis unavailable',
            'Could not analyse your blood pressure records. Please try again.',
          );
        }
        return;
      }
      String line(String label, LocalMeasure measure, String unit) {
        final value = measure.displayAverage;
        return '$label: ${value == null ? 'No valid values' : '${value.toStringAsFixed(1)} $unit'} (${measure.count} valid)';
      }

      await _show(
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
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _show(String title, String message) => showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: SingleChildScrollView(child: Text(message)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => IconButton(
        onPressed: _busy ? null : _run,
        icon: const Icon(Icons.calculate_outlined),
        tooltip: _busy ? 'Analysing...' : 'Local Analyse',
      );
}
