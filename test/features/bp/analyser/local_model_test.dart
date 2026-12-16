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

import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:solidpod/solidpod.dart' show PathType, genAclTurtle;

import 'package:healthpod/features/bp/analyser/local_model.dart';
import 'package:healthpod/features/bp/analyser/local_model_pod.dart';
import 'package:healthpod/features/bp/analyser/local_model_store.dart';
import 'package:healthpod/features/bp/analyser/local_statistics.dart';

import 'local_model_test_support.dart';

LocalModel model([DateTime? time]) => LocalModel.fromAnalysis(
      createdAt: time ?? DateTime.utc(2026, 12, 16),
      summary: summariseLocalBP([
        {'systolic': 120.12345, 'diastolic': 80, 'heart_rate': 60},
        {
          'responses': {'systolic': 121, 'diastolic': 81},
        },
        {'systolic': 0, 'diastolic': 80},
      ]),
      readSkipped: 2,
      unreadable: 1,
    );

void main() {
  test(
      'snapshot identity preserves sub-millisecond UTC precision on every platform',
      () async {
    final pod = MemoryLocalModelPod();
    final store = LocalModelStore(pod: pod);
    final value = model(DateTime.utc(2026, 12, 16, 8, 9, 10, 123, 456));
    final name = await store.save(value, 'alice', () async {});
    final loaded = await store.load(name, 'alice', () async {});
    expect(loaded.createdAt.microsecond, 456);
    expect(loaded.encode(), value.encode());
  });
  test('rejects overflowing UTC calendar fields rather than normalising them',
      () {
    for (final date in ['2026-02-30T00:00:00.000Z', '2026-12-16T25:00:00Z']) {
      final json = model().toJson()..['created_at'] = date;
      expect(() => LocalModel.fromJson(json), throwsFormatException);
    }
  });

  test('rejects snapshots whose document time disagrees with their identity',
      () async {
    final pod = MemoryLocalModelPod();
    final store = LocalModelStore(pod: pod);
    Future<void> guard() async {}
    final name = await store.save(model(), 'alice', guard);
    pod.files[pod.files.keys.single] =
        model(DateTime.utc(2026, 12, 17)).encode();
    await expectLater(store.load(name, 'alice', guard), throwsFormatException);
  });

  test('unrepresentable snapshot times fail before creating Pod resources',
      () async {
    final pod = MemoryLocalModelPod();
    final store = LocalModelStore(pod: pod);
    await expectLater(
      store.save(model(DateTime.utc(1969)), 'alice', () async {}),
      throwsFormatException,
    );
    expect(pod.directories, isEmpty);
    expect(pod.writes, 0);
  });
  test(
      'SDK adapter requests encryption, owner pinning, own ACL and no overwrite',
      () async {
    var calls = 0;
    final pod = SolidLocalModelPod(
      write: (
        path,
        content, {
        bool encrypted = true,
        bool createAcl = true,
        bool overwrite = false,
        PathType pathType = PathType.relativeToData,
        String? inheritKeyFrom,
        String? ownerWebId,
      }) async {
        calls++;
        expect(path, 'https://synthetic.invalid/pod/model.json.enc.ttl');
        expect(content, model().encode());
        expect(encrypted, isTrue);
        expect(createAcl, isTrue);
        expect(overwrite, isFalse);
        expect(pathType, PathType.absoluteUrl);
        expect(ownerWebId, 'alice');
        expect(inheritKeyFrom, isNull);
      },
    );
    await pod.writeEncrypted(
      'https://synthetic.invalid/pod/model.json.enc.ttl',
      model().encode(),
      'alice',
    );
    expect(calls, 1);
    final acl = await genAclTurtle(
      'https://synthetic.invalid/pod/',
      externalWebId: 'https://synthetic.invalid/alice',
      isFile: false,
    );
    expect(acl, contains('https://synthetic.invalid/alice'));
    expect(acl, isNot(contains('foaf:Agent')));
    expect(acl, isNot(contains('AuthenticatedAgent')));
  });
  test('round trip preserves unrounded means, sums, counts, UTC and units', () {
    final value = model();
    final restored = LocalModel.decode(value.encode());
    expect(restored.encode(), value.encode());
    expect(restored.summary.systolic.average, 120.561725);
    expect(restored.summary.systolic.displayAverage, 120.6);
    expect(restored.summary.heartRate.count, 1);
    expect(restored.inputCount, 5);
    expect(restored.summary.skippedCount, 3);
    expect(restored.unreadableCount, 1);
    expect(restored.createdAt.isUtc, isTrue);
    expect(value.toJson().keys, isNot(contains('observations')));
    expect(jsonEncode(value.toJson()), isNot(contains('notes')));
  });

  for (final key in ['kind', 'schema_version', 'algorithm_version']) {
    test('rejects unsupported $key', () {
      final json = model().toJson()..[key] = 'unsupported';
      expect(() => LocalModel.fromJson(json), throwsUnsupportedError);
    });
  }
  for (final key in [
    'input_record_count',
    'valid_observation_count',
    'skipped_record_count',
    'unreadable_record_count',
  ]) {
    test('rejects invalid $key', () {
      final json = model().toJson()..[key] = -1;
      expect(() => LocalModel.fromJson(json), throwsFormatException);
    });
  }
  test('rejects bad JSON, metadata, inconsistent counts, units and values', () {
    for (final content in ['[]', '{bad', '{}']) {
      expect(() => LocalModel.decode(content), throwsA(anything));
    }
    for (final patch in [
      {'created_at': '2026-12-16'},
      {'scope': 'device'},
      {'data_source': 'remote'},
      {'input_record_count': 123},
      {'unreadable_record_count': 4},
      {
        'systolic': {
          'count': 2,
          'sum': 240,
          'average': double.nan,
          'unit': 'mmHg',
        },
      },
      {
        'systolic': {'count': 2, 'sum': 240, 'average': 120, 'unit': 'bpm'},
      },
      {
        'heart_rate': {'count': 0, 'sum': 0, 'average': 60, 'unit': 'bpm'},
      },
      {
        'systolic': {'count': 2, 'sum': 240, 'average': 121, 'unit': 'mmHg'},
      },
    ]) {
      expect(
        () => LocalModel.fromJson({...model().toJson(), ...patch}),
        throwsFormatException,
      );
    }
  });

  test('unique names even same instant, only summary encrypted boundary called',
      () async {
    final pod = MemoryLocalModelPod();
    final store = LocalModelStore(pod: pod, random: Random(7));
    Future<void> guard() async {}
    final names = <String>{};
    for (var i = 0; i < 100; i++) {
      names.add(await store.save(model(), 'alice', guard));
    }
    expect(names.length, 100);
    expect(pod.writes, 100);
    expect(
      pod.directories,
      contains('alice/healthpod/data/local_models/blood_pressure/'),
    );
    expect(await store.list('alice', guard), hasLength(100));
    final sortedNames = names.toList()..sort((a, b) => b.compareTo(a));
    expect(await store.list('alice', guard), sortedNames);
    for (final content in pod.files.values) {
      expect(LocalModel.decode(content).inputCount, 5);
    }
    final one = names.first;
    expect((await store.load(one, 'alice', guard)).encode(), model().encode());
    await store.delete(one, 'alice', guard);
    expect(pod.files, hasLength(99));
    expect(pod.deleted.single, endsWith(one));
    await store.delete(one, 'alice', guard); // already missing
    expect(pod.deleted, hasLength(1));
    expect(await store.list('bob', guard), isEmpty);
  });

  test('filename traversal rejected before any network boundary', () async {
    final pod = MemoryLocalModelPod();
    final store = LocalModelStore(pod: pod);
    Future<void> guard() async {}
    for (final name in [
      '../observation.json.enc.ttl',
      'local-bp-1-../x',
      'other.json.enc.ttl',
      'local-bp-1-${'a' * 32}.json.enc.ttl\n',
    ]) {
      expect(store.load(name, 'alice', guard), throwsFormatException);
      expect(store.delete(name, 'alice', guard), throwsFormatException);
    }
    expect(pod.deleted, isEmpty);
  });

  test('empty analysis is never persisted', () async {
    final pod = MemoryLocalModelPod();
    final store = LocalModelStore(pod: pod);
    final empty = LocalModel.fromAnalysis(
      createdAt: DateTime.now(),
      summary: summariseLocalBP([]),
      readSkipped: 0,
      unreadable: 0,
    );
    expect(store.save(empty, 'alice', () async {}), throwsStateError);
    expect(pod.writes, 0);
  });
}
