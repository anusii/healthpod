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

import 'package:markdown_tooltip/markdown_tooltip.dart';
import 'package:material_ui/material_ui.dart';

import 'package:healthpod/features/bp/analyser/local_analysis_access.dart';
import 'package:healthpod/features/bp/analyser/local_statistics.dart';
import 'package:healthpod/features/bp/obs/service.dart';
import 'package:healthpod/features/charts/widgets/bp_local_analyse_dialog.dart';

class BPLocalAnalyseButton extends StatefulWidget {
  const BPLocalAnalyseButton({
    super.key,
    this.loadRecords,
    this.analyse,
    this.access,
  });

  /// Optional dependencies allow the workflow to be tested without a Pod.
  final Future<BPReadReport> Function(BuildContext)? loadRecords;
  final LocalBPSummary Function(Iterable<Object?>)? analyse;
  final LocalAnalysisAccess? access;

  @override
  State<BPLocalAnalyseButton> createState() => _BPLocalAnalyseButtonState();
}

class _BPLocalAnalyseButtonState extends State<BPLocalAnalyseButton> {
  DialogRoute<void>? _dialog;
  bool _loading = false;

  Future<void> _open() async {
    // Set before the first await: rapid presses cannot open a second route.
    if (_dialog != null) return;
    late final DialogRoute<void> route;
    route = DialogRoute<void>(
      context: context,
      builder: (_) => BPLocalAnalyseDialog(
        loadRecords:
            widget.loadRecords ?? BPEditorService().loadDecryptedRecords,
        loadCancellable: widget.loadRecords == null
            ? (context, token, user) => BPEditorService().loadDecryptedRecords(
                  context,
                  isCancelled: () => token.isCancelled,
                  ownerWebId: user,
                )
            : null,
        access: widget.access,
        analyse: widget.analyse ?? summariseLocalBP,
        onLoadingChanged: (loading) {
          if (mounted && identical(_dialog, route)) {
            setState(() => _loading = loading);
          }
        },
      ),
    );
    setState(() => _dialog = route);
    try {
      await Navigator.of(context, rootNavigator: true).push(route);
    } finally {
      if (mounted && identical(_dialog, route)) {
        setState(() {
          _dialog = null;
          _loading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    final route = _dialog;
    _dialog = null;
    // The route is on the root navigator and can outlive the chart. Remove
    // only our route, after the current navigation/build has unlocked.
    if (route != null) {
      final navigator = route.navigator;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (navigator != null && navigator.mounted && route.isActive) {
          navigator.removeRoute(route);
        }
      });
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TooltipTheme(
        // The rich tooltip is visual help; retain one concise button label
        // rather than announcing its WidgetSpan as a second tooltip label.
        data: TooltipTheme.of(context).copyWith(excludeFromSemantics: true),
        child: MarkdownTooltip(
          message: '''

**${_loading ? 'Analysing...' : 'Local Analyse'}**

Analyse blood pressure observations from your Solid Pod directly within
HealthPod on this device.

Raw observations are not sent to the Central Analyser through this local
analysis workflow.

Device-only records are not included. Pod login is required.

''',
          child: IconButton(
            onPressed: _dialog == null ? _open : null,
            icon: Icon(
              Icons.calculate_outlined,
              semanticLabel: _loading ? 'Analysing...' : 'Local Analyse',
            ),
          ),
        ),
      );
}
