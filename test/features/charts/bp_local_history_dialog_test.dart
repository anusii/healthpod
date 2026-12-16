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

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:healthpod/features/bp/analyser/local_analysis_session.dart';
import 'package:healthpod/features/bp/analyser/local_model.dart';
import 'package:healthpod/features/bp/analyser/local_model_store.dart';
import 'package:healthpod/features/bp/analyser/local_statistics.dart';
import 'package:healthpod/features/bp/obs/service.dart';
import 'package:healthpod/features/charts/widgets/bp_local_analyse_button.dart';
import 'package:healthpod/features/charts/widgets/bp_local_history_dialog.dart';

import '../bp/analyser/local_model_test_support.dart';

Future<String> seed(MemoryLocalModelPod pod, int day) async {
  final model = LocalModel.fromAnalysis(
    createdAt: DateTime.utc(2026, 12, day),
    summary: summariseLocalBP([
      {'systolic': 120, 'diastolic': 80, 'heart_rate': 60},
    ]),
    readSkipped: 0,
    unreadable: 0,
  );
  return LocalModelStore(pod: pod)
      .save(model, 'https://synthetic.invalid/alice', () async {});
}

Future<void> history(
  WidgetTester tester,
  MemoryLocalModelPod pod, {
  Future<String?> Function()? currentUser,
}) async {
  final access = testLocalAccess(pod: pod, currentUser: currentUser);
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => BPLocalHistoryDialog(
                access: access,
                requestKey: false,
              ),
            ),
            child: const Text('Open history'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open history'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('removing history also removes its pending delete confirmation',
      (tester) async {
    final pod = MemoryLocalModelPod();
    await seed(pod, 16);
    await history(tester, pod);
    final context = tester.element(find.byType(BPLocalHistoryDialog));
    final route = ModalRoute.of(context)!;
    final navigator = Navigator.of(context, rootNavigator: true);
    await tester.tap(find.byTooltip('Delete this local analysis'));
    await tester.pumpAndSettle();
    expect(find.text('Delete local analysis?'), findsOneWidget);
    navigator.removeRoute(route);
    await tester.pumpAndSettle();
    expect(find.text('Delete local analysis?'), findsNothing);
    expect(pod.deleted, isEmpty);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'closing history during a read suppresses late results and errors',
      (tester) async {
    final pod = MemoryLocalModelPod();
    await seed(pod, 16);
    final pending = Completer<void>();
    pod.beforeRead = () => pending.future;
    await history(tester, pod);
    await tester.tap(find.byType(ListTile));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    pending.complete();
    await tester.pumpAndSettle();
    expect(find.text('Saved local analysis'), findsNothing);
    expect(find.textContaining('Systolic:'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('save failure remains visible alongside calculated results',
      (tester) async {
    final pod = MemoryLocalModelPod()..failWrite = true;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BPLocalAnalyseButton(
            access: testLocalAccess(pod: pod),
            loadRecords: (_) async =>
                const BPReadReport(['{"systolic":120,"diastolic":80}'], 0, 0),
          ),
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.calculate_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Analyse'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Systolic: 120.0 mmHg'), findsOneWidget);
    expect(
      find.textContaining('saving could not be confirmed'),
      findsOneWidget,
    );
  });
  testWidgets(
      'empty history is distinct from unavailable listing and retry works',
      (tester) async {
    final pod = MemoryLocalModelPod();
    await history(tester, pod);
    expect(find.text('No saved local analyses yet.'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await seed(pod, 16);
    pod.failList = true;
    await tester.tap(find.text('Open history'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Could not list'), findsOneWidget);
    expect(find.text('No saved local analyses yet.'), findsNothing);
    pod.failList = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsOneWidget);
  });

  testWidgets(
      'newest first, open original snapshot, back, cancel delete, confirmed selected delete',
      (tester) async {
    final pod = MemoryLocalModelPod();
    final old = await seed(pod, 15);
    final recent = await seed(pod, 16);
    await history(tester, pod);
    expect(
      tester
          .widget<Text>(
            find
                .descendant(
                  of: find.byType(ListTile).first,
                  matching: find.byType(Text),
                )
                .first,
          )
          .data,
      contains('16'),
    );
    await tester.tap(find.byType(ListTile).first);
    await tester.pumpAndSettle();
    expect(find.text('Saved local analysis'), findsOneWidget);
    expect(
      find.textContaining('Systolic: 120.0 mmHg (1 valid)'),
      findsOneWidget,
    );
    expect(pod.writes, 2); // No recomputation or save on open.
    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete this local analysis').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(pod.deleted, isEmpty);
    await tester.tap(find.byTooltip('Delete this local analysis').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(pod.deleted.single, endsWith(recent));
    expect(pod.files.keys.single, endsWith(old));
    expect(find.byType(ListTile), findsOneWidget);
  });

  for (final failure in ['read', 'corrupted', 'unsupported', 'delete']) {
    testWidgets('history handles $failure without exposing error details',
        (tester) async {
      final pod = MemoryLocalModelPod();
      await seed(pod, 16);
      if (failure == 'read') pod.failRead = true;
      if (failure == 'corrupted') {
        pod.files[pod.files.keys.single] = '{private-bad-json';
      }
      if (failure == 'unsupported') {
        // Syntactically valid JSON with a future schema version.
        final original = LocalModel.fromAnalysis(
          createdAt: DateTime.utc(2026, 12, 16),
          summary: summariseLocalBP([]),
          readSkipped: 0,
          unreadable: 0,
        ).encode();
        pod.files[pod.files.keys.single] =
            original.replaceFirst('"schema_version":1', '"schema_version":99');
      }
      await history(tester, pod);
      if (failure == 'delete') {
        pod.failDelete = true;
        await tester.tap(find.byTooltip('Delete this local analysis'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Could not delete'), findsOneWidget);
        expect(pod.files, hasLength(1));
      } else {
        await tester.tap(find.byType(ListTile));
        await tester.pumpAndSettle();
        expect(
          find.textContaining(
            failure == 'read'
                ? 'Could not read'
                : failure == 'corrupted'
                    ? 'corrupted or invalid'
                    : 'unsupported local model version',
          ),
          findsOneWidget,
        );
      }
      expect(find.textContaining('private-bad-json'), findsNothing);
    });
  }

  testWidgets('logged-out history explains login and performs no writes',
      (tester) async {
    final pod = MemoryLocalModelPod();
    await history(tester, pod, currentUser: () async => null);
    expect(find.textContaining('Please log in'), findsOneWidget);
    expect(pod.writes, 0);
  });

  testWidgets('account changes prevent opening old-account documents',
      (tester) async {
    final pod = MemoryLocalModelPod();
    await seed(pod, 16);
    String? user = 'https://synthetic.invalid/alice';
    await history(tester, pod, currentUser: () async => user);
    user = 'https://synthetic.invalid/bob';
    await tester.tap(find.byType(ListTile));
    await tester.pumpAndSettle();
    expect(find.textContaining('account changed'), findsOneWidget);
    expect(find.text('Saved local analysis'), findsNothing);
    expect(find.byType(ListTile), findsNothing);
    expect(find.byType(ListTile), findsNothing);
  });

  testWidgets(
      'running Cancel drains read and displays no late result or snapshot',
      (tester) async {
    final pod = MemoryLocalModelPod();
    final pending = Completer<BPReadReport>();
    var calculations = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BPLocalAnalyseButton(
            access: testLocalAccess(pod: pod),
            loadRecords: (_) => pending.future,
            analyse: (records) {
              calculations++;
              return summariseLocalBP(records);
            },
          ),
        ),
      ),
    );
    final button = find.widgetWithIcon(IconButton, Icons.calculate_outlined);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('Past Analyses'), findsOneWidget);
    await tester.tap(find.text('Analyse'));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('Cancel'));
    await tester.pump();
    expect(find.textContaining('Cancelling...'), findsOneWidget);
    expect(tester.widget<IconButton>(button).onPressed, isNull);
    pending.complete(
      const BPReadReport(['{"systolic":120,"diastolic":80}'], 0, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('Local analysis cancelled'), findsOneWidget);
    expect(find.textContaining('Systolic:'), findsNothing);
    expect(calculations, 0);
    expect(pod.writes, 0);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(button).onPressed, isNotNull);
  });

  test(
      'cache is single-account, logout clears, deletion invalidates matching snapshot only',
      () {
    final cache = LocalAnalysisCache();
    final session = cache.session('alice');
    final model = LocalModel.fromAnalysis(
      createdAt: DateTime.utc(2026),
      summary: summariseLocalBP([
        {'systolic': 120, 'diastolic': 80},
      ]),
      readSkipped: 0,
      unreadable: 0,
    );
    cache.remember(session, model, 'a');
    cache.deleted(session, 'b');
    expect(cache.latest('alice'), same(model));
    cache.deleted(session, 'a');
    expect(cache.latest('alice'), isNull);
    cache.remember(session, model, 'a');
    cache.synchronise('bob');
    expect(cache.latest('alice'), isNull);
    expect(cache.latest('bob'), isNull);
    expect(session.check, throwsA(isA<LocalAnalysisCancelled>()));
    cache.clear();
    expect(cache.latest('bob'), isNull);
  });
}
