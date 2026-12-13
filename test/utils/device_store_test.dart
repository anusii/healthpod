/// Tests for the store of records kept on this device.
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

import 'package:healthpod/utils/device_store.dart';

void main() {
  late Directory temp;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('device_store_test');
    DeviceStore.baseOverride = temp;
  });

  tearDown(() async {
    DeviceStore.baseOverride = null;
    await temp.delete(recursive: true);
  });

  test('is empty before anything is saved', () async {
    expect(await DeviceStore.readAll('blood_pressure'), isEmpty);
  });

  test('reads back what was written, by file name', () async {
    await DeviceStore.write('blood_pressure', 'a.json.enc.ttl', '{"a":1}');
    await DeviceStore.write('blood_pressure', 'b.json.enc.ttl', '{"b":2}');

    expect(await DeviceStore.readAll('blood_pressure'), {
      'a.json.enc.ttl': '{"a":1}',
      'b.json.enc.ttl': '{"b":2}',
    });
    expect(await DeviceStore.readAll('vaccination'), isEmpty);
  });

  test('deletes a file, and a missing one is not an error', () async {
    await DeviceStore.write('blood_pressure', 'a.json.enc.ttl', '{}');
    await DeviceStore.delete('blood_pressure', 'a.json.enc.ttl');
    await DeviceStore.delete('blood_pressure', 'a.json.enc.ttl');

    expect(await DeviceStore.readAll('blood_pressure'), isEmpty);
  });

  test('lists the features holding records', () async {
    expect(await DeviceStore.features(), isEmpty);

    await DeviceStore.write('activity', 'a.json.enc.ttl', '{}');
    await DeviceStore.write('diary', 'b.json.enc.ttl', '{}');

    expect(
      await DeviceStore.features(),
      unorderedEquals(['activity', 'diary']),
    );
  });
}
