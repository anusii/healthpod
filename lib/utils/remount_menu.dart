/// Remount menu — rebuild every screen of the menu afresh, to reload its data.
//
// Time-stamp: <Monday 2026-12-21 10:00:00 +1100 Graham Williams>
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

import 'package:material_ui/material_ui.dart';
import 'package:solidui/solidui.dart';

/// The [menu] with each screen keyed by [generation], so that a new
/// generation mounts every screen afresh.
///
/// HealthPod has no central data store: each screen reads its data from the
/// Pod when it is first built. Refresh from Pod therefore steps the
/// generation, and the screens reload themselves.

List<SolidMenuItem> remountMenu(List<SolidMenuItem> menu, int generation) => [
      for (final m in menu)
        SolidMenuItem(
          title: m.title,
          icon: m.icon,
          iconBuilder: m.iconBuilder,
          color: m.color,
          tooltip: m.tooltip,
          message: m.message,
          dialogTitle: m.dialogTitle,
          onTap: m.onTap,
          showInOverflow: m.showInOverflow,
          child: m.child == null
              ? null
              : KeyedSubtree(key: ValueKey(generation), child: m.child!),
        ),
    ];
