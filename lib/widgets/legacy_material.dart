/// Host widgets from packages still built on package:flutter/material.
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

// 20261218 gjw The legacy library is imported only to supply the legacy
// Material that its own InkWell looks for. Remove with this helper.

// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy;

import 'package:material_ui/material_ui.dart';

/// Wrap [child] so widgets from packages not yet migrated to material_ui
/// (flutter_markdown_plus's MarkdownBody) find the app's theme, the legacy
/// MaterialLocalizations, and a legacy Material.
///
/// Without the bridge they style themselves from package:flutter/material's
/// own Theme, find none, and fall back to the default light theme, leaving
/// dark text on a dark background. Without the legacy Material, their
/// InkWells assert "No Material widget found", since material_ui's Scaffold
/// supplies only its own Material.

Widget legacyMaterial(Widget child) {
  // 20261218 gjw The bridge is deprecated as a temporary migration aid.
  // Remove this helper once flutter_markdown_plus imports material_ui.

  // ignore: deprecated_member_use
  return MaterialUiCompatibilityBridge(
    child: legacy.Material(
      type: legacy.MaterialType.transparency,
      child: child,
    ),
  );
}
