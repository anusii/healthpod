/// Tests for remounting the menu's screens on Refresh from Pod.
///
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
import 'package:solidui/solidui.dart';

import 'package:healthpod/utils/remount_menu.dart';

/// Counts how often it is mounted, as a screen loading its data would.

class _Screen extends StatefulWidget {
  const _Screen(this.mounts);

  final List<int> mounts;

  @override
  State<_Screen> createState() => _ScreenState();
}

class _ScreenState extends State<_Screen> {
  @override
  void initState() {
    super.initState();
    widget.mounts.add(1);
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

void main() {
  const item = SolidMenuItem(
    title: 'Home',
    icon: Icons.home,
    tooltip: '**Home**\n\nThe home page.',
    showInOverflow: true,
  );

  test('keeps every field of the menu item', () {
    final m = remountMenu([item], 0).single;
    expect(m.title, 'Home');
    expect(m.icon, Icons.home);
    expect(m.tooltip, item.tooltip);
    expect(m.showInOverflow, isTrue);
    expect(m.child, isNull);
  });

  testWidgets('a new generation mounts the screen afresh', (tester) async {
    final mounts = <int>[];
    final menu = [
      SolidMenuItem(title: 'Home', icon: Icons.home, child: _Screen(mounts)),
    ];

    await tester.pumpWidget(remountMenu(menu, 0).single.child!);
    await tester.pumpWidget(remountMenu(menu, 0).single.child!);
    expect(mounts, hasLength(1));

    await tester.pumpWidget(remountMenu(menu, 1).single.child!);
    expect(mounts, hasLength(2));
  });
}
