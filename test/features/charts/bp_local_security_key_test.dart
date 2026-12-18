/// Regression tests for security-key dismissal in enhanced local analysis.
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
import 'package:healthpod/features/bp/analyser/local_statistics.dart';
import 'package:healthpod/features/bp/obs/service.dart';
import 'package:healthpod/features/charts/widgets/bp_local_analyse_button.dart';
import 'package:healthpod/features/charts/widgets/bp_local_analyse_dialog.dart';

import '../bp/analyser/local_model_test_support.dart';

const _user = 'https://synthetic.invalid/alice';
const _record = '{"systolic":120,"diastolic":80,"heart_rate":60}';
Finder get _button => find.widgetWithIcon(IconButton, Icons.calculate_outlined);

Future<void> _start(WidgetTester tester) async {
  await tester.tap(_button);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Analyse'));
  await tester.pump();
  await tester.pump();
}

void main() {
  for (final hasKey in [false, true]) {
    testWidgets('cancelled loader schedules no reads after key returns $hasKey',
        (tester) async {
      late BuildContext context;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (value) {
              context = value;
              return const SizedBox();
            },
          ),
        ),
      );
      final token = LocalAnalysisCancellation();
      final key = Completer<bool>();
      final prompted = Completer<void>();
      var reads = 0;
      final pending = BPEditorService().loadDecryptedRecords(
        context,
        isCancelled: () => token.isCancelled,
        checkLogin: () async => true,
        listFiles: () async => ['synthetic.json.enc.ttl'],
        requestKey: (_, __) {
          prompted.complete();
          return key.future;
        },
        readRecord: (_, {ownerWebId}) async {
          reads++;
          return _record;
        },
      );
      final done = hasKey
          ? expectLater(pending, completion(isA<BPReadReport>()))
          : expectLater(
              pending,
              throwsA(isA<BPSecurityKeyUnavailableException>()),
            );
      await prompted.future;
      token.cancel();
      key.complete(hasKey);
      await done;
      expect(reads, 0);
    });
  }

  for (final dismiss in ['cancel', 'back']) {
    testWidgets('key $dismiss stops reads, calculation and saving; retry works',
        (tester) async {
      final pod = MemoryLocalModelPod();
      final access = testLocalAccess(pod: pod);
      final reads = <String>[];
      var calculations = 0;
      var prompts = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BPLocalAnalyseButton(
              access: access,
              loadRecords: (context) => BPEditorService().loadDecryptedRecords(
                context,
                ownerWebId: _user,
                checkLogin: () async => true,
                listFiles: () async => ['synthetic.json.enc.ttl', 'notes.txt'],
                // Match solidui's pushed route and boolean key-availability
                // contract without real keys, authentication or Pod requests.
                requestKey: (context, _) async {
                  prompts++;
                  return await Navigator.of(context).push<bool>(
                        MaterialPageRoute(
                          builder: (context) => Scaffold(
                            body: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text('Test security key prompt'),
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, false),
                                    child: const Text('Cancel key prompt'),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, true),
                                    child: const Text('Submit key'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ) ??
                      false;
                },
                readRecord: (path, {ownerWebId}) async {
                  expect(ownerWebId, _user);
                  reads.add(path);
                  return _record;
                },
              ),
              analyse: (records) {
                calculations++;
                return summariseLocalBP(records);
              },
            ),
          ),
        ),
      );
      await _start(tester);
      await tester.pumpAndSettle();
      expect(find.text('Test security key prompt'), findsOneWidget);
      expect(reads, isEmpty);
      expect(
        tester
            .widget<IconButton>(find.byType(IconButton, skipOffstage: false))
            .onPressed,
        isNull,
      );
      if (dismiss == 'cancel') {
        await tester.tap(find.text('Cancel key prompt'));
      } else {
        await tester.binding.handlePopRoute();
      }
      await tester.pumpAndSettle();
      expect(reads, isEmpty);
      expect(calculations, 0);
      expect(pod.writes, 0);
      expect(pod.files, isEmpty);
      expect(pod.directories, isEmpty);
      expect(access.cache.latest(_user), isNull);
      expect(find.byType(BPLocalAnalyseDialog), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Local analysis'), findsNothing);
      expect(find.text('Local analysis unavailable'), findsNothing);
      expect(tester.widget<IconButton>(_button).onPressed, isNotNull);

      await _start(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Submit key'));
      await tester.pumpAndSettle();
      expect(prompts, 2);
      expect(reads, ['blood_pressure/synthetic.json.enc.ttl']);
      expect(calculations, 1);
      expect(pod.writes, 1);
      expect(pod.files, hasLength(1));
      expect(access.cache.latest(_user)!.summary.observationCount, 1);
      expect(
        find.textContaining('Systolic: 120.0 mmHg (1 valid)'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Saved as an encrypted snapshot'),
        findsOneWidget,
      );
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(_button).onPressed, isNotNull);
    });
  }

  for (final removeChart in [false, true]) {
    testWidgets(
        'late key dismissal preserves a newer route (remove chart: $removeChart)',
        (tester) async {
      final navigator = GlobalKey<NavigatorState>();
      final visible = ValueNotifier(true);
      addTearDown(visible.dispose);
      final key = Completer<bool>();
      final pod = MemoryLocalModelPod();
      final access = testLocalAccess(pod: pod);
      var reads = 0;
      var calculations = 0;
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigator,
          home: Scaffold(
            body: ValueListenableBuilder<bool>(
              valueListenable: visible,
              builder: (_, show, __) => show
                  ? BPLocalAnalyseButton(
                      access: access,
                      loadRecords: (context) =>
                          BPEditorService().loadDecryptedRecords(
                        context,
                        checkLogin: () async => true,
                        listFiles: () async => ['synthetic.json.enc.ttl'],
                        requestKey: (_, __) => key.future,
                        readRecord: (_, {ownerWebId}) async {
                          reads++;
                          return _record;
                        },
                      ),
                      analyse: (records) {
                        calculations++;
                        return summariseLocalBP(records);
                      },
                    )
                  : const Text('Chart removed'),
            ),
          ),
        ),
      );
      await _start(tester);
      if (removeChart) {
        visible.value = false;
        await tester.pump();
      }
      unawaited(
        navigator.currentState!.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('Unrelated page')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      key.complete(false);
      await tester.pumpAndSettle();
      expect(find.text('Unrelated page'), findsOneWidget);
      expect(reads, 0);
      expect(calculations, 0);
      expect(pod.writes, 0);
      expect(access.cache.latest(_user), isNull);
      navigator.currentState!.pop();
      await tester.pumpAndSettle();
      expect(find.byType(BPLocalAnalyseDialog), findsNothing);
      if (!removeChart) {
        expect(tester.widget<IconButton>(_button).onPressed, isNotNull);
      }
      expect(tester.takeException(), isNull);
    });
  }

  for (final empty in [false, true]) {
    testWidgets(
        'key gate preserves ${empty ? 'empty results' : 'genuine read errors'}',
        (tester) async {
      final pod = MemoryLocalModelPod();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BPLocalAnalyseButton(
              access: testLocalAccess(pod: pod),
              loadRecords: (context) => BPEditorService().loadDecryptedRecords(
                context,
                checkLogin: () async => true,
                listFiles: () async => empty ? [] : ['synthetic.json.enc.ttl'],
                requestKey: (_, __) async {
                  expect(empty, isFalse);
                  return true;
                },
                readRecord: (_, {ownerWebId}) async {
                  expect(empty, isFalse);
                  throw StateError('Synthetic read failure');
                },
              ),
            ),
          ),
        ),
      );
      await _start(tester);
      await tester.pumpAndSettle();
      expect(
        find.textContaining(
          empty
              ? 'Valid blood pressure records: 0'
              : 'Could not read your blood pressure records',
        ),
        findsOneWidget,
      );
      expect(pod.writes, 0);
    });
  }
}
