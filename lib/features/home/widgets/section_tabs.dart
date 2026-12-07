/// A row of tabs over the pages they select.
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

/// Tabs over a list of titled pages, used by the Home page for its Overview,
/// Appointments and Profile sections and, nested, for each feature's own
/// View, Add and Data pages.

class SectionTabs extends StatelessWidget {
  /// The tab titles and the pages they show, in order.

  final List<(String, Widget)> panels;

  const SectionTabs({super.key, required this.panels});

  /// Tabs for one feature: its View, Add and Data pages, in that order.

  SectionTabs.feature({
    super.key,
    required Widget view,
    required Widget add,
    required Widget data,
  }) : panels = [('View', view), ('Add', add), ('Data', data)];

  /// Switches the feature tabs enclosing [context] to the feature's Add page,
  /// such as from an "Add New ..." button on its Data page.

  static void openAdd(BuildContext context) =>
      DefaultTabController.of(context).animateTo(1);

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: panels.length,
      child: Column(
        children: [
          TabBar(
            unselectedLabelColor: Colors.grey,
            tabs: [for (final (title, _) in panels) Tab(text: title)],
          ),
          Expanded(
            child: TabBarView(
              children: [for (final (_, page) in panels) page],
            ),
          ),
        ],
      ),
    );
  }
}
