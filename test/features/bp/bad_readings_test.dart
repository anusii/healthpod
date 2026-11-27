/// Tests for the offer to remove blood pressure files without a reading.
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

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:healthpod/features/bp/bad_readings.dart';

const _file = 'blood_pressure_2026-11-28T09-06-54.json.enc.ttl';

void main() {
  testWidgets('names the file and is not raised again once kept',
      (tester) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (ctx) {
            context = ctx;
            return const SizedBox();
          },
        ),
      ),
    );

    offerToRemoveBadReadings(context, [_file]);
    await tester.pumpAndSettle();

    expect(find.text('Unreadable Blood Pressure Readings'), findsOneWidget);
    expect(find.textContaining(_file), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    offerToRemoveBadReadings(context, [_file]);
    await tester.pumpAndSettle();

    expect(find.text('Unreadable Blood Pressure Readings'), findsNothing);
  });
}
