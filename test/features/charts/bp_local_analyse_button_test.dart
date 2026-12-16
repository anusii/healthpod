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

import 'package:flutter/gestures.dart' show PointerDeviceKind;

import 'package:flutter_test/flutter_test.dart';
import 'package:markdown_tooltip/markdown_tooltip.dart';
import 'package:material_ui/material_ui.dart';
import 'package:solidpod/solidpod.dart' show SolidFunctionCallStatus;

import 'package:healthpod/features/bp/analyser/local_statistics.dart';
import 'package:healthpod/features/bp/obs/service.dart';
import 'package:healthpod/features/charts/widgets/bp_chart_app_bar.dart';
import 'package:healthpod/features/charts/widgets/bp_local_analyse_button.dart';
import 'package:healthpod/utils/device_store.dart';

import '../bp/analyser/local_model_test_support.dart';

void main() {
  final localButton = find.widgetWithIcon(
    IconButton,
    Icons.calculate_outlined,
  );

  Finder localTooltip() => find.descendant(
        of: find.byType(BPLocalAnalyseButton),
        matching: find.byType(MarkdownTooltip),
      );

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
    await tester.tap(localButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Analyse'));
    await tester.pumpAndSettle();
  }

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
        access: testLocalAccess(),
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
        access: testLocalAccess(),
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
        access: testLocalAccess(),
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
        access: testLocalAccess(),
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
        access: testLocalAccess(),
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
        access: testLocalAccess(),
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

  testWidgets('MarkdownTooltip explains the local Pod-only workflow',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BPLocalAnalyseButton(
            access: testLocalAccess(),
          ),
        ),
      ),
    );
    final markdown = tester.widget<MarkdownTooltip>(localTooltip());
    expect(markdown.message, contains('**Local Analyse**'));
    expect(markdown.message, contains('from your Solid Pod'));
    expect(markdown.message, contains('HealthPod on this device'));
    expect(
      markdown.message,
      contains('not sent to the Central Analyser through this local'),
    );
    expect(markdown.message, contains('Device-only records are not included'));
    expect(markdown.message, contains('Pod login is required'));
    expect(tester.widget<IconButton>(localButton).tooltip, isNull);
    expect(
      find.descendant(of: localTooltip(), matching: find.byType(Tooltip)),
      findsOneWidget,
    );
  });

  testWidgets('mouse hover shows Markdown without starting analysis',
      (tester) async {
    var reads = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: BPLocalAnalyseButton(
              access: testLocalAccess(),
              loadRecords: (_) async {
                reads++;
                return const BPReadReport([], 0, 0);
              },
            ),
          ),
        ),
      ),
    );
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(localButton));
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.pumpAndSettle();
    expect(find.text('Local Analyse'), findsOneWidget);
    expect(
      find.textContaining('Device-only records are not included'),
      findsOneWidget,
    );
    expect(reads, 0);
    await tester.tap(localButton);
    await tester.pumpAndSettle();
    expect(reads, 0);
    await tester.tap(find.text('Analyse'));
    await tester.pumpAndSettle();
    expect(reads, 1);
    expect(find.text('Local analysis'), findsOneWidget);
  });

  testWidgets('touch long press shows help and a later tap still analyses',
      (tester) async {
    var reads = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: TargetPlatform.android),
        home: Scaffold(
          body: BPLocalAnalyseButton(
            access: testLocalAccess(),
            loadRecords: (_) async {
              reads++;
              return const BPReadReport([], 0, 0);
            },
          ),
        ),
      ),
    );
    await tester.longPress(localButton);
    await tester.pumpAndSettle();
    expect(find.text('Local Analyse'), findsOneWidget);
    expect(reads, 0);
    await tester.tap(localButton);
    await tester.pumpAndSettle();
    expect(reads, 0);
    await tester.tap(find.text('Analyse'));
    await tester.pumpAndSettle();
    expect(reads, 1);
    expect(find.text('Local analysis'), findsOneWidget);
  });

  testWidgets('busy state disables repeated clicks until the dialog closes',
      (tester) async {
    final pending = Completer<BPReadReport>();
    var reads = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BPLocalAnalyseButton(
            access: testLocalAccess(),
            loadRecords: (_) {
              reads++;
              return pending.future;
            },
          ),
        ),
      ),
    );
    await tester.tap(localButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Analyse'));
    await tester.pump();
    await tester.pump();
    expect(tester.widget<IconButton>(localButton).onPressed, isNull);
    expect(
      tester.widget<MarkdownTooltip>(localTooltip()).message,
      contains('**Analysing...**'),
    );
    // An attempted toolbar press now hits the non-dismissible modal barrier.
    await tester.tapAt(tester.getCenter(localButton));
    await tester.pump();
    expect(reads, 1);
    pending.complete(const BPReadReport([], 0, 0));
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(localButton).onPressed, isNull);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(localButton).onPressed, isNotNull);
    expect(
      tester.widget<MarkdownTooltip>(localTooltip()).message,
      contains('**Local Analyse**'),
    );
  });

  testWidgets('button has one concise accessible label in each state',
      (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      final pending = Completer<BPReadReport>();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BPLocalAnalyseButton(
              access: testLocalAccess(),
              loadRecords: (_) => pending.future,
            ),
          ),
        ),
      );
      expect(find.bySemanticsLabel('Local Analyse'), findsOneWidget);
      final data = tester
          .getSemantics(find.bySemanticsLabel('Local Analyse'))
          .getSemanticsData();
      expect(data.label, 'Local Analyse');
      expect(data.tooltip, isEmpty);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Local Analyse')),
        isSemantics(isButton: true, isEnabled: true, hasTapAction: true),
      );
      await tester.tap(localButton);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Analyse'));
      await tester.pump();
      await tester.pump();
      // The modal exposes the progress label; the toolbar remains disabled
      // behind it and retains its concise busy label.
      expect(
        find.bySemanticsLabel('Local analysis in progress'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Icon>(find.byIcon(Icons.calculate_outlined))
            .semanticLabel,
        'Analysing...',
      );
      expect(tester.widget<IconButton>(localButton).onPressed, isNull);
      pending.complete(const BPReadReport([], 0, 0));
      await tester.pumpAndSettle();
    } finally {
      semantics.dispose();
    }
  });

  for (final platform in TargetPlatform.values) {
    testWidgets('chart exposes local analysis on $platform', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(platform: platform),
          home: const Scaffold(appBar: BPChartAppBar()),
        ),
      );
      expect(localTooltip(), findsOneWidget);
      expect(localButton, findsOneWidget);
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
    expect(localTooltip(), findsOneWidget);
    expect(localButton, findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
