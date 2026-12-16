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

import 'package:material_ui/material_ui.dart';
import 'package:solidui/solidui.dart' show getKeyFromUserIfRequired;

import 'package:healthpod/constants/analyser.dart';
import 'package:healthpod/features/bp/analyser/local_analysis_access.dart';
import 'package:healthpod/features/bp/analyser/local_analysis_session.dart';
import 'package:healthpod/features/bp/analyser/local_model_store.dart';
import 'package:healthpod/features/bp/obs/service.dart';

/// Reads snapshots as saved, never reads observations or recomputes statistics.
class BPLocalHistoryDialog extends StatefulWidget {
  const BPLocalHistoryDialog({
    super.key,
    required this.access,
    this.requestKey = true,
  });
  final LocalAnalysisAccess access;
  final bool requestKey;

  @override
  State<BPLocalHistoryDialog> createState() => _BPLocalHistoryDialogState();
}

class _BPLocalHistoryDialogState extends State<BPLocalHistoryDialog> {
  final _token = LocalAnalysisCancellation();
  LocalAnalysisSession? _session;
  List<String> _files = [];
  bool _busy = true;
  bool _confirming = false;
  String? _error;
  String? _result;
  DialogRoute<bool>? _confirmation;

  Future<void> _guard() => widget.access.check(_session!, _token);

  void _sessionEnded() {
    _files = [];
    _result = null;
    _error =
        'The account changed or the session ended. Close and reopen Past Analyses.';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted || _token.isCancelled) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      _session ??= await widget.access.begin(_token);
      if (widget.requestKey) {
        if (!mounted) return;
        await getKeyFromUserIfRequired(
          context,
          const Text(
            'Please enter your security key to access saved local analyses',
          ),
        );
      }
      await _guard();
      final files = await widget.access.store.list(_session!.user, _guard);
      if (mounted) setState(() => _files = files);
    } on BPPodUnavailableException {
      _error = 'Please log in to your Solid Pod to view past local analyses.';
    } on LocalAnalysisCancelled {
      _sessionEnded();
    } catch (_) {
      _error =
          'Could not list saved local analyses. Check your Pod connection and security key, then retry.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _open(String name) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final model =
          await widget.access.store.load(name, _session!.user, _guard);
      if (mounted) {
        setState(() {
          _result = model.describe();
        });
      }
    } on UnsupportedError {
      _error = 'This snapshot uses an unsupported local model version.';
    } on FormatException {
      _error = 'This saved local analysis is corrupted or invalid.';
    } on LocalAnalysisCancelled {
      _sessionEnded();
    } catch (_) {
      _error =
          'Could not read this saved local analysis. Check your Pod connection and security key.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(String name) async {
    if (_busy) return;
    // Lock the list before the confirmation await: no duplicate confirmations.
    setState(() {
      _busy = true;
      _confirming = true;
    });
    try {
      final route = DialogRoute<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Delete local analysis?'),
          content: const Text(
            'Only this saved snapshot will be deleted. Your observations and other analyses will remain.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete'),
            ),
          ],
        ),
      );
      _confirmation = route;
      final confirmed =
          await Navigator.of(context, rootNavigator: true).push(route);
      if (identical(_confirmation, route)) _confirmation = null;
      if (!mounted) return;
      setState(() => _confirming = false);
      if (confirmed != true) return;
      await _guard();
      await widget.access.store.delete(name, _session!.user, _guard);
      widget.access.cache.deleted(_session!, name);
      final files = await widget.access.store.list(_session!.user, _guard);
      if (mounted) {
        setState(() {
          _files = files;
          _error = null;
        });
      }
    } on LocalAnalysisCancelled {
      _sessionEnded();
    } catch (_) {
      _error =
          'Could not delete or refresh this snapshot. Reopen Past Analyses to check the current state.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _token.cancel();
    final route = _confirmation;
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
  Widget build(BuildContext context) => AlertDialog(
        scrollable: true,
        title: Text(
          _result == null ? 'Past Local Analyses' : 'Saved local analysis',
        ),
        content: SizedBox(
          width: Analyser.dialogWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_busy && !_confirming) const CircularProgressIndicator(),
              if (_error != null) Text(_error!),
              if (_result != null)
                Text(_result!)
              else if (!_busy && _error == null && _files.isEmpty)
                const Text('No saved local analyses yet.')
              else
                for (final file in _files)
                  ListTile(
                    title: Text(
                      LocalModelStore.timestampOf(file).toLocal().toString(),
                    ),
                    subtitle: const Text('Encrypted statistical snapshot'),
                    onTap: _busy ? null : () => _open(file),
                    trailing: IconButton(
                      tooltip: 'Delete this local analysis',
                      onPressed: _busy ? null : () => _delete(file),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ),
            ],
          ),
        ),
        actions: [
          if (_result != null)
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                        _result = null;
                      }),
              child: const Text('Back'),
            ),
          if (_error != null && _result == null)
            TextButton(
              onPressed: _busy ? null : _load,
              child: const Text('Retry'),
            ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      );
}
