/// Regression tests for local analysis confirmation, loading and navigation.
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

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:healthpod/features/bp/analyser/local_statistics.dart';
import 'package:healthpod/features/bp/obs/service.dart';
import 'package:healthpod/features/charts/widgets/bp_local_analyse_button.dart';
import 'package:healthpod/features/charts/widgets/bp_local_analyse_dialog.dart';

import '../bp/analyser/local_model_test_support.dart';

const _report = BPReadReport(
  [
    '{"responses":{"systolic":120,"diastolic":80,"heart_rate":60}}',
  ],
  0,
  0,
);

Finder get _button => find.widgetWithIcon(IconButton, Icons.calculate_outlined);

Future<void> _open(WidgetTester tester) async {
  await tester.tap(_button);
  await tester.pumpAndSettle();
}

Future<void> _analyse(WidgetTester tester) async {
  await tester.tap(find.text('Analyse'));
  // The second pump observes callbacks resumed after the painted frame.
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('confirmation matches local scope and reads nothing',
      (tester) async {
    var reads = 0;
    var calculations = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BPLocalAnalyseButton(
            access: testLocalAccess(),
            loadRecords: (_) async {
              reads++;
              return _report;
            },
            analyse: (records) {
              calculations++;
              return summariseLocalBP(records);
            },
          ),
        ),
      ),
    );
    final press = tester.widget<IconButton>(_button).onPressed!;
    press();
    press();
    await tester.pumpAndSettle();
    expect(find.byType(BPLocalAnalyseDialog), findsOneWidget);
    expect(find.text('Analyse your blood pressure locally'), findsOneWidget);
    expect(find.textContaining('directly within HealthPod'), findsOneWidget);
    expect(
      find.textContaining('raw observations are not sent'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Device-only records are excluded'),
      findsOneWidget,
    );
    expect(find.textContaining('Pod login is required'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Analyse'), findsOneWidget);
    for (final text in [
      'Revoke Permissions',
      'population average',
      'https://solid.dev.empwr.au/Analyser/profile/card#me',
    ]) {
      expect(find.textContaining(text), findsNothing);
    }
    expect(reads, 0);
    expect(calculations, 0);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(reads, 0);
    expect(calculations, 0);
    expect(find.byType(BPLocalAnalyseDialog), findsNothing);
    expect(tester.widget<IconButton>(_button).onPressed, isNotNull);
  });

  for (final dismiss in ['barrier', 'back']) {
    testWidgets('initial $dismiss dismissal never starts work', (tester) async {
      var reads = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BPLocalAnalyseButton(
              access: testLocalAccess(),
              loadRecords: (_) async {
                reads++;
                return _report;
              },
            ),
          ),
        ),
      );
      await _open(tester);
      if (dismiss == 'barrier') {
        await tester.tapAt(const Offset(3, 3));
      } else {
        await tester.binding.handlePopRoute();
      }
      await tester.pumpAndSettle();
      expect(reads, 0);
      expect(find.byType(BPLocalAnalyseDialog), findsNothing);
      expect(tester.widget<IconButton>(_button).onPressed, isNotNull);
    });
  }

  testWidgets('loading paints, animates, blocks dismissal and duplicate work',
      (tester) async {
    final pending = Completer<BPReadReport>();
    var reads = 0;
    var calculations = 0;
    var loadingVisibleAtRead = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BPLocalAnalyseButton(
            access: testLocalAccess(),
            loadRecords: (_) {
              // The frame boundary must precede the real read.
              loadingVisibleAtRead =
                  find.byType(CircularProgressIndicator).evaluate().isNotEmpty;
              reads++;
              return pending.future;
            },
            analyse: (records) {
              calculations++;
              return summariseLocalBP(records);
            },
          ),
        ),
      ),
    );
    await _open(tester);
    final analyse = tester
        .widget<TextButton>(
          find.widgetWithText(TextButton, 'Analyse'),
        )
        .onPressed!;
    analyse();
    analyse();
    await tester.pump();
    await tester.pump();
    expect(reads, 1);
    expect(loadingVisibleAtRead, isTrue);
    expect(calculations, 0);
    expect(find.text('Analysing your blood pressure...'), findsOneWidget);
    expect(
      find.text('Reading and analysing observations from your Solid Pod.'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<CircularProgressIndicator>(
            find.byType(CircularProgressIndicator),
          )
          .value,
      isNull,
    );
    final paint = find.descendant(
      of: find.byType(CircularProgressIndicator),
      matching: find.byType(CustomPaint),
    );
    final before = tester.widget<CustomPaint>(paint).painter;
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      identical(before, tester.widget<CustomPaint>(paint).painter),
      isFalse,
    );
    await tester.binding.handlePopRoute();
    await tester.tapAt(const Offset(3, 3));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(reads, 1);
    expect(tester.widget<IconButton>(_button).onPressed, isNull);
    pending.complete(_report);
    await tester.pumpAndSettle();
    expect(calculations, 1);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Local analysis'), findsOneWidget);
    expect(
      find.textContaining('Systolic: 120.0 mmHg (1 valid)'),
      findsOneWidget,
    );
    expect(find.textContaining('Source: your Solid Pod only'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(_button).onPressed, isNotNull);
    await _open(tester);
    await _analyse(tester);
    await tester.pumpAndSettle();
    expect(reads, 2);
    expect(calculations, 2);
  });

  testWidgets('pending read failure clears loading and allows successful retry',
      (tester) async {
    final pending = Completer<BPReadReport>();
    var reads = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BPLocalAnalyseButton(
            access: testLocalAccess(),
            loadRecords: (_) =>
                ++reads == 1 ? pending.future : Future.value(_report),
          ),
        ),
      ),
    );
    await _open(tester);
    await _analyse(tester);
    pending.completeError(StateError('private failure detail'));
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(
      find.textContaining('Could not read your blood pressure'),
      findsOneWidget,
    );
    expect(find.textContaining('private failure detail'), findsNothing);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await _open(tester);
    await _analyse(tester);
    await tester.pumpAndSettle();
    expect(reads, 2);
    expect(find.text('Local analysis'), findsOneWidget);
  });

  for (final failure in [false, true]) {
    testWidgets(
        'disposing the chart drops late ${failure ? 'errors' : 'results'}',
        (tester) async {
      final visible = ValueNotifier(true);
      addTearDown(visible.dispose);
      final pending = Completer<BPReadReport>();
      var calculations = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ValueListenableBuilder<bool>(
              valueListenable: visible,
              builder: (_, show, __) => show
                  ? BPLocalAnalyseButton(
                      access: testLocalAccess(),
                      loadRecords: (_) => pending.future,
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
      await _open(tester);
      await _analyse(tester);
      visible.value = false;
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.byType(BPLocalAnalyseDialog), findsNothing);
      if (failure) {
        pending.completeError(StateError('late private failure'));
      } else {
        pending.complete(_report);
      }
      await tester.pumpAndSettle();
      expect(find.text('Chart removed'), findsOneWidget);
      expect(find.text('Local analysis'), findsNothing);
      expect(find.text('Local analysis unavailable'), findsNothing);
      expect(calculations, 0);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('disposing an initial dialog never starts work', (tester) async {
    final visible = ValueNotifier(true);
    addTearDown(visible.dispose);
    var reads = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ValueListenableBuilder<bool>(
            valueListenable: visible,
            builder: (_, show, __) => show
                ? BPLocalAnalyseButton(
                    access: testLocalAccess(),
                    loadRecords: (_) async {
                      reads++;
                      return _report;
                    },
                  )
                : const SizedBox(),
          ),
        ),
      ),
    );
    await _open(tester);
    visible.value = false;
    await tester.pump();
    await tester.pumpAndSettle();
    expect(reads, 0);
    expect(find.byType(BPLocalAnalyseDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('late results remove only their own route, not a newer page',
      (tester) async {
    final navigator = GlobalKey<NavigatorState>();
    final pending = Completer<BPReadReport>();
    var calculations = 0;
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        home: Scaffold(
          body: BPLocalAnalyseButton(
            access: testLocalAccess(),
            loadRecords: (_) => pending.future,
            analyse: (records) {
              calculations++;
              return summariseLocalBP(records);
            },
          ),
        ),
      ),
    );
    await _open(tester);
    await _analyse(tester);
    unawaited(
      navigator.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('Unrelated page')),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    pending.complete(_report);
    await tester.pumpAndSettle();
    expect(find.text('Unrelated page'), findsOneWidget);
    expect(find.text('Local analysis'), findsNothing);
    expect(calculations, 0);
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    expect(find.byType(BPLocalAnalyseDialog), findsNothing);
    expect(tester.widget<IconButton>(_button).onPressed, isNotNull);
  });

  testWidgets('confirmation fits a narrow and short window', (tester) async {
    tester.view.physicalSize = const Size(320, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BPLocalAnalyseButton(
            access: testLocalAccess(),
          ),
        ),
      ),
    );
    await _open(tester);
    expect(find.text('Analyse'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
