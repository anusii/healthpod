/// Optional cross-language regression test against the preserved Python commit.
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

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:test/test.dart';

import 'package:healthpod/features/bp/analyser/local_statistics.dart';

void main() {
  test(
    'matches the preserved Python implementation on synthetic cases',
    () async {
      final random = Random(565);
      final cases = List.generate(200, (index) {
        final records = <Object?>[];
        for (var i = 0; i < index % 9; i++) {
          records.add({
            'responses': {
              'systolic': 40 + random.nextDouble() * 260,
              'diastolic': 20 + random.nextDouble() * 180,
              if (i.isEven) 'heart_rate': 20 + random.nextDouble() * 230,
            },
          });
        }
        if (index % 5 == 0) records.add({'systolic': 0, 'diastolic': 80});
        return records;
      });

      late final ProcessResult revision;
      try {
        revision = await Process.run('git', [
          'cat-file',
          '-e',
          '9f50907:analyser/bp_analyser/bp_analyser/local_csv.py',
        ]);
      } on ProcessException {
        markTestSkipped(
          'Git is not available for the optional Python comparison',
        );
        return;
      }
      if (revision.exitCode != 0) {
        markTestSkipped(
          'Python reference commit 9f50907 is not available locally',
        );
        return;
      }
      const script = '''
import bp_analyser.bp_data as b, subprocess, json, sys, math, statistics
b.observations_from_csv = b._observations_from_csv
s = subprocess.check_output(['git', 'show', '9f50907:analyser/bp_analyser/bp_analyser/local_csv.py'], text=True, encoding='utf-8')
n = {'__name__': 'bp_analyser.reference_local_csv', '__package__': 'bp_analyser'}
exec(s, n)
def reference(records):
    result = n['summarise_healthpod_records'](records)
    config = n['_local_config']()
    observations = [b.observation_from_mapping(r, '', config) for r in records]
    observations = [o for o in observations if o is not None]
    result['raw'] = {}
    for name in ('systolic', 'diastolic', 'heart_rate'):
        values = [getattr(o, name) for o in observations if getattr(o, name) is not None]
        result['raw'][name] = {'average': statistics.mean(values) if values else None, 'sum': math.fsum(values)}
    return result
print(json.dumps([reference(c) for c in json.load(sys.stdin)]))
''';
      late final ProcessResult prerequisites;
      try {
        prerequisites = await Process.run(
          Platform.environment['HEALTHPOD_REFERENCE_PYTHON']!,
          ['-c', 'import bp_analyser.bp_data'],
          workingDirectory: 'analyser/bp_analyser',
        );
      } on ProcessException {
        markTestSkipped('Configured Python interpreter is not available');
        return;
      }
      if (prerequisites.exitCode != 0 &&
          prerequisites.stderr.toString().contains('ModuleNotFoundError')) {
        markTestSkipped('Python reference dependencies are not installed');
        return;
      }
      expect(
        prerequisites.exitCode,
        0,
        reason: prerequisites.stderr.toString(),
      );
      late final Process process;
      try {
        process = await Process.start(
          Platform.environment['HEALTHPOD_REFERENCE_PYTHON']!,
          ['-c', script],
          workingDirectory: 'analyser/bp_analyser',
        );
      } on ProcessException {
        markTestSkipped('Configured Python interpreter is not available');
        return;
      }
      process.stdin.write(jsonEncode(cases));
      await process.stdin.close();
      final output = await process.stdout.transform(utf8.decoder).join();
      final errors = await process.stderr.transform(utf8.decoder).join();
      final exitCode = await process.exitCode;
      expect(exitCode, 0, reason: errors);
      final references = jsonDecode(output) as List<dynamic>;
      for (var i = 0; i < cases.length; i++) {
        final result = summariseLocalBP(cases[i]);
        final reference = references[i] as Map<String, dynamic>;
        final measures = reference['measures'] as Map<String, dynamic>;
        final raw = reference['raw'] as Map<String, dynamic>;
        expect(
          result.observationCount,
          reference['observation_count'],
          reason: 'case $i',
        );
        expect(
          result.skippedCount,
          cases[i].length - (reference['observation_count'] as int),
          reason: 'case $i',
        );
        for (final entry in {
          'systolic': result.systolic,
          'diastolic': result.diastolic,
          'heart_rate': result.heartRate,
        }.entries) {
          final expected = measures[entry.key] as Map<String, dynamic>;
          final rawExpected = raw[entry.key] as Map<String, dynamic>;
          expect(
            entry.value.count,
            expected['count'],
            reason: 'case $i ${entry.key}',
          );
          expect(
            entry.value.displayAverage,
            expected['average'],
            reason: 'case $i ${entry.key}',
          );
          expect(
            entry.value.average,
            rawExpected['average'],
            reason: 'unrounded mean case $i ${entry.key}',
          );
          expect(
            entry.value.sum,
            rawExpected['sum'],
            reason: 'sum case $i ${entry.key}',
          );
        }
      }
    },
    skip: Platform.environment['HEALTHPOD_REFERENCE_PYTHON'] == null
        ? 'Set HEALTHPOD_REFERENCE_PYTHON to run the Python comparison'
        : false,
  );
}
