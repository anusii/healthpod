/// Lets a page shown in a feature's pop up open the feature's Add page.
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

import 'package:material_ui/material_ui.dart';

/// Placed by FeaturePage around the page in each pop up. A pop up is shown
/// on the navigator's overlay, outside the FeaturePage, so this is how a page
/// in it, such as a Data page's "Add New ..." button, reaches the feature.

class FeaturePopupScope extends InheritedWidget {
  /// Closes the current pop up and opens the feature's Add page instead.

  final VoidCallback openAdd;

  const FeaturePopupScope({
    super.key,
    required this.openAdd,
    required super.child,
  });

  /// Opens the Add page of the feature whose pop up holds [context].

  static void openAddFrom(BuildContext context) =>
      context.getInheritedWidgetOfExactType<FeaturePopupScope>()?.openAdd();

  @override
  bool updateShouldNotify(FeaturePopupScope oldWidget) => false;
}
