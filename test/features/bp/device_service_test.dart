/// Tests for blood pressure readings kept on this device.
//
/// Copyright (C) 2026, Software Innovation Institute, ANU.
///
/// Licensed under the GNU General Public License, Version 3 (the "License").
///
/// License: https://opensource.org/license/gpl-3-0.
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
///
/// Authors: Graham Williams

library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:healthpod/features/bp/obs/model.dart';
import 'package:healthpod/features/bp/obs/service.dart';
import 'package:healthpod/utils/device_store.dart';

final _reading = BPObservation(
  timestamp: DateTime(2026, 11, 28, 9, 30),
  systolic: 120,
  diastolic: 80,
  heartRate: 60,
  notes: 'morning',
  isLocal: true,
);

void main() {
  late Directory temp;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('device_service_test');
    DeviceStore.baseOverride = temp;
  });

  tearDown(() async {
    DeviceStore.baseOverride = null;
    await temp.delete(recursive: true);
  });

  test('where a reading is kept is not saved with it', () {
    expect(_reading.toJson().toString(), isNot(contains('isLocal')));
    expect(_reading.copyWith(notes: 'x').isLocal, isTrue);
  });

  testWidgets('a device reading is saved, loaded and deleted on the device',
      (tester) async {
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
    final service = BPEditorService();

    await tester.runAsync(() async {
      await service.saveObservationToPod(
        context: context,
        observation: _reading,
        isNew: true,
        oldObservation: null,
      );
    });
    final loaded = (await tester.runAsync(() => service.loadData(context)))!;

    expect(service.podAvailable, isFalse);
    expect(loaded, hasLength(1));
    expect(loaded.single.isLocal, isTrue);
    expect(loaded.single.notes, 'morning');

    await tester.runAsync(
      () => service.deleteObservationFromPod(context, loaded.single),
    );

    expect(
      await tester.runAsync(() => DeviceStore.readAll('blood_pressure')),
      isEmpty,
    );
  });
}
