/// One medical feature: its View page, with Add and Data in pop ups.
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

import 'package:markdown_tooltip/markdown_tooltip.dart';
import 'package:material_ui/material_ui.dart';

import 'package:healthpod/widgets/feature_popup_scope.dart';

/// Shows a feature's [view] page, with **Add** and **Data** buttons that open
/// its [add] and [data] pages in a pop up. The view is rebuilt when a pop up
/// closes so it reloads whatever was added or changed there.

class FeaturePage extends StatefulWidget {
  /// The feature's name, such as "Heart", used in the button tooltips and the
  /// pop up titles.

  final String title;
  final Widget view;
  final Widget add;
  final Widget data;

  const FeaturePage({
    super.key,
    required this.title,
    required this.view,
    required this.add,
    required this.data,
  });

  @override
  State<FeaturePage> createState() => _FeaturePageState();
}

class _FeaturePageState extends State<FeaturePage> {
  /// Bumped when a pop up closes; keying the view on it reloads the view.

  int _generation = 0;

  Future<void> _popup(String label, Widget page) async {
    await showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(24),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            children: [
              ListTile(
                title: Text(
                  '${widget.title} $label',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                trailing: MarkdownTooltip(
                  message: '''

**Close**

Close this page and return to the **${widget.title}** view, which is
refreshed to include any changes.

''',
                  child: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ),
              Expanded(
                child: FeaturePopupScope(
                  openAdd: () {
                    Navigator.pop(context);
                    _popup('Add', widget.add);
                  },
                  child: page,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (mounted) setState(() => _generation++);
  }

  Widget _button(String label, IconData icon, Widget page, String message) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: MarkdownTooltip(
        message: message,
        child: OutlinedButton.icon(
          icon: Icon(icon),
          label: Text(label),
          onPressed: () => _popup(label, page),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _button('Add', Icons.add, widget.add, '''

**Add**

Enter new **${widget.title}** data. The view below is refreshed when you
close the page.

'''),
              _button('Data', Icons.table_chart, widget.data, '''

**Data**

View, modify or remove the **${widget.title}** data saved in your pod, in
a table.

'''),
            ],
          ),
        ),
        Expanded(
          child: KeyedSubtree(
            key: ValueKey(_generation),
            child: widget.view,
          ),
        ),
      ],
    );
  }
}
