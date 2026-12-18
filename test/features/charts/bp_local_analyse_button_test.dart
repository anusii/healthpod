/// Tests for the in-app local analysis workflow.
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

import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:solidpod/solidpod.dart' show SolidFunctionCallStatus;

import 'package:healthpod/features/bp/analyser/local_statistics.dart';
import 'package:healthpod/features/bp/obs/service.dart';
import 'package:healthpod/features/charts/widgets/bp_chart_app_bar.dart';
import 'package:healthpod/features/charts/widgets/bp_local_analyse_button.dart';
import 'package:healthpod/utils/device_store.dart';

void main() {
  test('read report counts unreadable and malformed records once', () {
    final report = parseDecryptedBPRecords([
      '{"responses":{"systolic":120,"diastolic":80,"notes":"<http"}}',
      '{bad',
      '[]',
      null,
      '{"systolic":0,"diastolic":80}',
    ]);
    expect(report.records.length, 2);
    expect(report.unreadable, 1);
    expect(report.skipped, 3);
    expect(summariseLocalBP(report.records).skippedCount, 1);
  });

  test('failed Pod reads are counted without becoming empty success', () {
    final report = parseDecryptedBPRecords([
      null,
      SolidFunctionCallStatus.fail.toString(),
      SolidFunctionCallStatus.notLoggedIn.toString(),
    ]);
    expect(report.records, isEmpty);
    expect(report.skipped, 3);
    expect(report.unreadable, 3);
  });

  testWidgets(
      'logged-out analysis refuses Pod access and leaves device records',
      (tester) async {
    final temp = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('local_analysis_scope_test'),
    ))!;
    DeviceStore.baseOverride = temp;
    addTearDown(() async {
      DeviceStore.baseOverride = null;
      await temp.delete(recursive: true);
    });
    await tester.runAsync(
      () => DeviceStore.write(
        'blood_pressure',
        'synthetic.json.enc.ttl',
        '{"systolic":200,"diastolic":100,"heart_rate":80}',
      ),
    );
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.runAsync(() async {
      await expectLater(
        BPEditorService().loadDecryptedRecords(context),
        throwsA(isA<BPPodUnavailableException>()),
      );
      expect(await DeviceStore.readAll('blood_pressure'), hasLength(1));
    });
  });

  Future<void> showButton(
    WidgetTester tester,
    BPLocalAnalyseButton button,
  ) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: button)));
    await tester.tap(find.byTooltip('Local Analyse'));
    await tester.pumpAndSettle();
  }

  for (final dismissWithCancel in [true, false]) {
    testWidgets(
        'key prompt ${dismissWithCancel ? 'cancel' : 'dismissal'} stops reads and allows retry',
        (tester) async {
      final reads = <String>[];
      var analyses = 0;
      var prompts = 0;
      await showButton(
        tester,
        BPLocalAnalyseButton(
          loadRecords: (context) => BPEditorService().loadDecryptedRecords(
            context,
            checkLogin: () async => true,
            listFiles: () async => ['synthetic.json.enc.ttl', 'notes.txt'],
            // Reproduce solidui's contract: false after dismissal without
            // a key, true after successful key entry. No real keys or Pod.
            requestKey: (context, _) async {
              prompts++;
              return await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Test security key prompt'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Cancel'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Submit'),
                        ),
                      ],
                    ),
                  ) ??
                  false;
            },
            readRecord: (path) async {
              reads.add(path);
              return '{"systolic":120,"diastolic":80,"heart_rate":60}';
            },
          ),
          analyse: (records) {
            analyses++;
            return summariseLocalBP(records);
          },
        ),
      );
      expect(reads, isEmpty);
      expect(
        tester.widget<IconButton>(find.byType(IconButton)).onPressed,
        isNull,
      );
      if (dismissWithCancel) {
        await tester.tap(find.text('Cancel'));
      } else {
        await tester.tapAt(const Offset(5, 5));
      }
      await tester.pumpAndSettle();

      expect(reads, isEmpty);
      expect(analyses, 0);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Local analysis'), findsNothing);
      expect(find.text('Local analysis unavailable'), findsNothing);
      expect(
        tester.widget<IconButton>(find.byType(IconButton)).onPressed,
        isNotNull,
      );

      await tester.tap(find.byTooltip('Local Analyse'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Submit'));
      await tester.pumpAndSettle();
      expect(prompts, 2);
      expect(reads, ['blood_pressure/synthetic.json.enc.ttl']);
      expect(analyses, 1);
      expect(
        find.textContaining('Systolic: 120.0 mmHg (1 valid)'),
        findsOneWidget,
      );
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<IconButton>(find.byType(IconButton)).onPressed,
        isNotNull,
      );
    });
  }

  testWidgets('key dismissal after disposal does not read or update the UI',
      (tester) async {
    final key = Completer<bool>();
    var reads = 0;
    await showButton(
      tester,
      BPLocalAnalyseButton(
        loadRecords: (context) => BPEditorService().loadDecryptedRecords(
          context,
          checkLogin: () async => true,
          listFiles: () async => ['synthetic.json.enc.ttl'],
          requestKey: (_, __) => key.future,
          readRecord: (_) async {
            reads++;
            return '{}';
          },
        ),
      ),
    );
    await tester.pumpWidget(const SizedBox());
    key.complete(false);
    await tester.pumpAndSettle();
    expect(reads, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'a genuine read failure after key acceptance still shows an error',
      (tester) async {
    var reads = 0;
    await showButton(
      tester,
      BPLocalAnalyseButton(
        loadRecords: (context) => BPEditorService().loadDecryptedRecords(
          context,
          checkLogin: () async => true,
          listFiles: () async => ['synthetic.json.enc.ttl'],
          requestKey: (_, __) async => true,
          readRecord: (_) async {
            reads++;
            throw StateError('Synthetic read failure');
          },
        ),
      ),
    );
    expect(reads, 1);
    expect(
      find.textContaining('Could not read your blood pressure records'),
      findsOneWidget,
    );
  });

  testWidgets(
      'an empty Pod does not request a key and still shows empty results',
      (tester) async {
    await showButton(
      tester,
      BPLocalAnalyseButton(
        loadRecords: (context) => BPEditorService().loadDecryptedRecords(
          context,
          checkLogin: () async => true,
          listFiles: () async => [],
          requestKey: (_, __) async => fail('An empty Pod needs no key prompt'),
          readRecord: (_) async => fail('An empty Pod has no observations'),
        ),
      ),
    );
    expect(
      find.textContaining('Valid blood pressure records: 0'),
      findsOneWidget,
    );
  });

  testWidgets('runs Dart statistics and combines skipped counts',
      (tester) async {
    var calls = 0;
    final report = parseDecryptedBPRecords([
      '{"responses":{"systolic":120,"diastolic":80,"heart_rate":60}}',
      '{"responses":{"systolic":130,"diastolic":90}}',
      '{"systolic":0,"diastolic":80}',
      '{bad',
      null,
    ]);
    await showButton(
      tester,
      BPLocalAnalyseButton(
        loadRecords: (_) async => report,
        analyse: (records) {
          calls++;
          return summariseLocalBP(records);
        },
      ),
    );
    expect(calls, 1);
    expect(find.textContaining('Source: your Solid Pod only.'), findsOneWidget);
    expect(
      find.textContaining('Valid blood pressure records: 2'),
      findsOneWidget,
    );
    expect(find.textContaining('records skipped: 3'), findsOneWidget);
    expect(
      find.textContaining('Systolic: 125.0 mmHg (2 valid)'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Diastolic: 85.0 mmHg (2 valid)'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Heart rate: 60.0 bpm (1 valid)'),
      findsOneWidget,
    );
  });

  testWidgets('empty results display no valid values', (tester) async {
    await showButton(
      tester,
      BPLocalAnalyseButton(
        loadRecords: (_) async => const BPReadReport([], 0, 0),
      ),
    );
    expect(
      find.textContaining('Valid blood pressure records: 0'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Heart rate: No valid values (0 valid)'),
      findsOneWidget,
    );
  });

  testWidgets('reports Pod access failures', (tester) async {
    await showButton(
      tester,
      BPLocalAnalyseButton(
        loadRecords: (_) async => throw StateError('secret details'),
      ),
    );
    expect(
      find.textContaining('Could not read your blood pressure records'),
      findsOneWidget,
    );
    expect(find.textContaining('secret details'), findsNothing);
  });

  testWidgets('explains Pod-only scope when login is required', (tester) async {
    var analyses = 0;
    await showButton(
      tester,
      BPLocalAnalyseButton(
        loadRecords: (_) async => throw const BPPodUnavailableException(),
        analyse: (records) {
          analyses++;
          return summariseLocalBP(records);
        },
      ),
    );
    expect(find.text('Local analysis requires Pod login'), findsOneWidget);
    expect(
      find.textContaining('device-only records are not included'),
      findsOneWidget,
    );
    expect(analyses, 0);
  });

  testWidgets('reports when every file is unreadable', (tester) async {
    await showButton(
      tester,
      BPLocalAnalyseButton(
        loadRecords: (_) async => const BPReadReport([], 2, 2),
      ),
    );
    expect(
      find.textContaining('Could not read your blood pressure records'),
      findsOneWidget,
    );
  });

  testWidgets('reports analysis errors separately', (tester) async {
    await showButton(
      tester,
      BPLocalAnalyseButton(
        loadRecords: (_) async => const BPReadReport([], 0, 0),
        analyse: (_) => throw StateError('secret details'),
      ),
    );
    expect(
      find.textContaining('Could not analyse your blood pressure records'),
      findsOneWidget,
    );
    expect(find.textContaining('secret details'), findsNothing);
  });

  for (final platform in TargetPlatform.values) {
    testWidgets('chart exposes local analysis on $platform', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(platform: platform),
          home: const Scaffold(appBar: BPChartAppBar()),
        ),
      );
      expect(find.byTooltip('Local Analyse'), findsOneWidget);
    });
  }

  testWidgets('chart actions fit a narrow screen', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(appBar: BPChartAppBar())),
    );
    expect(find.byTooltip('Local Analyse'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
