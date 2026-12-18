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

import 'package:healthpod/features/bp/analyser/local_analysis_runner.dart';
import 'package:healthpod/features/bp/analyser/local_analysis_session.dart';
import 'package:healthpod/features/bp/analyser/local_statistics.dart';
import 'package:healthpod/features/bp/obs/service.dart';

import 'local_model_test_support.dart';

const report =
    BPReadReport(['{"systolic":120,"diastolic":80,"heart_rate":60}'], 0, 0);

void main() {
  test(
      'key dismissal preserves history and cache, releases run and allows retry',
      () async {
    final pod = MemoryLocalModelPod();
    final access = testLocalAccess(pod: pod);
    var calculations = 0;
    var saving = 0;
    var dismissKey = false;
    Future<LocalAnalysisOutcome> run() => runLocalAnalysis(
          access: access,
          token: LocalAnalysisCancellation(),
          read: (_) async {
            if (dismissKey) throw const BPSecurityKeyUnavailableException();
            return report;
          },
          analyse: (records) {
            calculations++;
            return summariseLocalBP(records);
          },
          onSaving: () => saving++,
        );
    final first = await run();
    final files = Map<String, String>.of(pod.files);
    dismissKey = true;
    await expectLater(run(), throwsA(isA<BPSecurityKeyUnavailableException>()));
    expect(calculations, 1);
    expect(saving, 1);
    expect(pod.writes, 1);
    expect(pod.files, files);
    expect(
      access.cache.latest('https://synthetic.invalid/alice'),
      same(first.model),
    );

    dismissKey = false;
    final retry = await run();
    expect(retry.saved, isTrue);
    expect(calculations, 2);
    expect(saving, 2);
    expect(pod.writes, 2);
    expect(pod.files, hasLength(2));
    expect(
      access.cache.latest('https://synthetic.invalid/alice'),
      same(retry.model),
    );
  });

  for (final hasKey in [false, true]) {
    test('operation cancellation during key prompt (usable key: $hasKey)',
        () async {
      final pod = MemoryLocalModelPod();
      final access = testLocalAccess(pod: pod);
      final token = LocalAnalysisCancellation();
      final key = Completer<bool>();
      final started = Completer<void>();
      var calculations = 0;
      var saving = 0;
      final run = runLocalAnalysis(
        access: access,
        token: token,
        read: (_) async {
          started.complete();
          if (!await key.future) {
            throw const BPSecurityKeyUnavailableException();
          }
          return report;
        },
        analyse: (records) {
          calculations++;
          return summariseLocalBP(records);
        },
        onSaving: () => saving++,
      );
      final done = expectLater(
        run,
        throwsA(
          hasKey
              ? isA<LocalAnalysisCancelled>()
              : isA<BPSecurityKeyUnavailableException>(),
        ),
      );
      await started.future;
      token.cancel();
      key.complete(hasKey);
      await done;
      expect(calculations, 0);
      expect(saving, 0);
      expect(pod.writes, 0);
      expect(pod.files, isEmpty);
      expect(access.cache.latest('https://synthetic.invalid/alice'), isNull);
    });
  }

  test('partially successful save is unconfirmed and can be found in history',
      () async {
    final pod = MemoryLocalModelPod()..failAfterWrite = true;
    final access = testLocalAccess(pod: pod);
    final outcome = await runLocalAnalysis(
      access: access,
      token: LocalAnalysisCancellation(),
      read: (_) async => report,
      analyse: summariseLocalBP,
      onSaving: () {},
    );
    expect(outcome.saved, isFalse);
    expect(outcome.message, contains('saving could not be confirmed'));
    expect(outcome.message, contains('may already exist in Past Analyses'));
    final files =
        await access.store.list('https://synthetic.invalid/alice', () async {});
    expect(files, hasLength(1));
    final saved = await access.store
        .load(files.single, 'https://synthetic.invalid/alice', () async {});
    expect(saved.encode(), outcome.model.encode());
  });
  for (final phase in ['begin', 'check']) {
    test('stale $phase cannot invalidate a newer account session', () async {
      final cache = LocalAnalysisCache();
      final oldSession = cache.session('alice');
      final pendingUser = Completer<String?>();
      final access =
          testLocalAccess(cache: cache, currentUser: () => pendingUser.future);
      final token = LocalAnalysisCancellation();
      final pending = phase == 'begin'
          ? access.begin(token)
          : access.check(oldSession, token);
      final done = expectLater(pending, throwsA(isA<LocalAnalysisCancelled>()));
      cache.synchronise('bob');
      final newSession = cache.session('bob');
      final newToken = LocalAnalysisCancellation();
      final release = cache.acquireRun(newSession, newToken);
      pendingUser.complete('alice');
      await done;
      expect(newToken.isCancelled, isFalse);
      expect(newSession.check, returnsNormally);
      release();
    });
  }

  test(
      'latest cache follows completed runs even when the clock moves backwards',
      () async {
    var day = 17;
    final access = testLocalAccess(now: () => DateTime.utc(2026, 12, day));
    LocalAnalysisOutcome? last;
    for (var i = 0; i < 2; i++) {
      last = await runLocalAnalysis(
        access: access,
        token: LocalAnalysisCancellation(),
        read: (_) async => report,
        analyse: summariseLocalBP,
        onSaving: () {},
      );
      day--;
    }
    expect(
      access.cache.latest('https://synthetic.invalid/alice'),
      same(last!.model),
    );
  });
  test('logout immediately cancels token; a pending read still drains safely',
      () async {
    final access = testLocalAccess();
    final pending = Completer<BPReadReport>();
    final started = Completer<void>();
    final token = LocalAnalysisCancellation();
    final run = runLocalAnalysis(
      access: access,
      token: token,
      read: (user) {
        expect(user, 'https://synthetic.invalid/alice');
        started.complete();
        return pending.future;
      },
      analyse: summariseLocalBP,
      onSaving: () {},
    );
    final done = expectLater(run, throwsA(isA<LocalAnalysisCancelled>()));
    await started.future;
    access.cache.clear();
    expect(token.isCancelled, isTrue);
    pending.complete(report);
    await done;
    expect(access.cache.latest('https://synthetic.invalid/alice'), isNull);
  });
  test('a replacement chart cannot overlap an operation still draining',
      () async {
    final pending = Completer<BPReadReport>();
    final started = Completer<void>();
    final access = testLocalAccess();
    final token = LocalAnalysisCancellation();
    Future<LocalAnalysisOutcome> run(
      LocalAnalysisCancellation t,
      Future<BPReadReport> Function(String) read,
    ) =>
        runLocalAnalysis(
          access: access,
          token: t,
          read: read,
          analyse: summariseLocalBP,
          onSaving: () {},
        );
    final first = run(token, (_) {
      started.complete();
      return pending.future;
    });
    final done = expectLater(first, throwsA(isA<LocalAnalysisCancelled>()));
    await started.future;
    token.cancel();
    await expectLater(
      run(LocalAnalysisCancellation(), (_) async => report),
      throwsA(isA<LocalAnalysisBusy>()),
    );
    pending.complete(report);
    await done;
    expect(
      (await run(LocalAnalysisCancellation(), (_) async => report)).saved,
      isTrue,
    );
  });
  test(
      'fresh read each run, saved snapshot and latest cache use same creation time',
      () async {
    final pod = MemoryLocalModelPod();
    final access =
        testLocalAccess(pod: pod, now: () => DateTime.utc(2026, 12, 16));
    var reads = 0;
    for (var i = 0; i < 2; i++) {
      final outcome = await runLocalAnalysis(
        access: access,
        token: LocalAnalysisCancellation(),
        read: (_) async {
          reads++;
          return report;
        },
        analyse: summariseLocalBP,
        onSaving: () {},
      );
      expect(outcome.saved, isTrue);
      expect(
        access.cache.latest('https://synthetic.invalid/alice'),
        same(outcome.model),
      );
    }
    expect(reads, 2);
    expect(pod.files, hasLength(2));
  });

  test('cancelled reads drain without computation, cache or persistence',
      () async {
    final pending = Completer<BPReadReport>();
    final pod = MemoryLocalModelPod();
    final access = testLocalAccess(pod: pod);
    final token = LocalAnalysisCancellation();
    final started = Completer<void>();
    var calculations = 0;
    final run = runLocalAnalysis(
      access: access,
      token: token,
      read: (_) {
        started.complete();
        return pending.future;
      },
      analyse: (records) {
        calculations++;
        return summariseLocalBP(records);
      },
      onSaving: () {},
    );
    final expectation =
        expectLater(run, throwsA(isA<LocalAnalysisCancelled>()));
    await started.future;
    token.cancel();
    expect(pod.writes, 0);
    pending.complete(report);
    await expectation;
    expect(calculations, 0);
    expect(pod.writes, 0);
    expect(access.cache.latest('https://synthetic.invalid/alice'), isNull);
  });

  test('cancellation immediately before saving prevents all storage writes',
      () async {
    final pod = MemoryLocalModelPod();
    final token = LocalAnalysisCancellation();
    final run = runLocalAnalysis(
      access: testLocalAccess(pod: pod),
      token: token,
      read: (_) async => report,
      analyse: summariseLocalBP,
      onSaving: token.cancel,
    );
    await expectLater(run, throwsA(isA<LocalAnalysisCancelled>()));
    expect(pod.writes, 0);
  });

  test('already started write may finish, but cancelled result is not cached',
      () async {
    final gate = Completer<void>();
    final started = Completer<void>();
    final pod = MemoryLocalModelPod()
      ..beforeWrite = () {
        started.complete();
        return gate.future;
      };
    final access = testLocalAccess(pod: pod);
    final token = LocalAnalysisCancellation();
    final run = runLocalAnalysis(
      access: access,
      token: token,
      read: (_) async => report,
      analyse: summariseLocalBP,
      onSaving: () {},
    );
    final expectation =
        expectLater(run, throwsA(isA<LocalAnalysisCancelled>()));
    await started.future;
    token.cancel();
    gate.complete();
    await expectation;
    expect(pod.files, hasLength(1));
    expect(access.cache.latest('https://synthetic.invalid/alice'), isNull);
  });

  test('save failure retains correct result and reports unconfirmed saving',
      () async {
    final pod = MemoryLocalModelPod()..failWrite = true;
    final access = testLocalAccess(pod: pod);
    final outcome = await runLocalAnalysis(
      access: access,
      token: LocalAnalysisCancellation(),
      read: (_) async => report,
      analyse: summariseLocalBP,
      onSaving: () {},
    );
    expect(outcome.saved, isFalse);
    expect(outcome.model.summary.systolic.displayAverage, 120);
    expect(outcome.message, contains('saving could not be confirmed'));
    expect(
      access.cache.latest('https://synthetic.invalid/alice'),
      same(outcome.model),
    );
  });

  test(
      'empty data has explicit message, no snapshot and no latest-success replacement',
      () async {
    final pod = MemoryLocalModelPod();
    final access = testLocalAccess(pod: pod);
    final outcome = await runLocalAnalysis(
      access: access,
      token: LocalAnalysisCancellation(),
      read: (_) async => const BPReadReport([], 0, 0),
      analyse: summariseLocalBP,
      onSaving: () {},
    );
    expect(outcome.message, contains('Nothing was saved'));
    expect(pod.writes, 0);
    expect(access.cache.latest('https://synthetic.invalid/alice'), isNull);
  });

  test(
      'account switch during read prevents save and invalidates previous session',
      () async {
    String? user = 'alice';
    final access = testLocalAccess(currentUser: () async => user);
    final run = runLocalAnalysis(
      access: access,
      token: LocalAnalysisCancellation(),
      read: (_) async {
        user = 'bob';
        return report;
      },
      analyse: summariseLocalBP,
      onSaving: () {},
    );
    await expectLater(run, throwsA(isA<LocalAnalysisCancelled>()));
    expect(access.cache.latest('alice'), isNull);
    final session = access.cache.session('bob');
    access.cache.clear();
    access.cache.session('bob');
    expect(session.check, throwsA(isA<LocalAnalysisCancelled>()));
  });

  test(
      'unreadable-only data is a read error, invalid records are an empty analysis',
      () async {
    final access = testLocalAccess();
    Future<LocalAnalysisOutcome> run(BPReadReport value) => runLocalAnalysis(
          access: access,
          token: LocalAnalysisCancellation(),
          read: (_) async => value,
          analyse: summariseLocalBP,
          onSaving: () {},
        );
    await expectLater(
      run(const BPReadReport([], 2, 2)),
      throwsA(isA<LocalAnalysisReadFailure>()),
    );
    expect(
      (await run(const BPReadReport([], 2, 0))).model.summary.skippedCount,
      2,
    );
  });
}
