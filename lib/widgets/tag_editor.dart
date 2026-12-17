/// Tags on a record as chips, with a field to add another.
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

/// How many earlier tags are offered while the user types.

const int _maxSuggestions = 8;

/// The [tags] on a record as chips, each with a cross to take it off, and a
/// field to add another, as photopod tags photos. While the user types, the
/// tags already used on other records ([suggestions]) are offered, so that
/// one tag is always spelt the same way.

class TagEditor extends StatefulWidget {
  const TagEditor({
    super.key,
    required this.tags,
    required this.suggestions,
    required this.onAdd,
    required this.onRemove,
  });

  /// The tags on the record now.

  final List<String> tags;

  /// Tags used elsewhere, offered as the user types.

  final Iterable<String> suggestions;

  /// Called with a tag the user has added.

  final ValueChanged<String> onAdd;

  /// Called with the position of a tag the user has taken off.

  final ValueChanged<int> onRemove;

  @override
  State<TagEditor> createState() => _TagEditorState();
}

class _TagEditorState extends State<TagEditor> {
  // The field's own controller, which [Autocomplete] makes, kept so that the
  // field can be emptied once a suggestion is chosen.

  TextEditingController? _field;

  Iterable<String> _options(TextEditingValue value) {
    final query = value.text.trim().toLowerCase();
    if (query.isEmpty) return const [];
    final present = {for (final tag in widget.tags) tag.toLowerCase()};

    return widget.suggestions
        .where(
          (each) =>
              each.toLowerCase().contains(query) &&
              !present.contains(each.toLowerCase()),
        )
        .take(_maxSuggestions);
  }

  // A tag already on the record, in any case, is not added twice.

  void _add(String text) {
    final tag = text.trim();
    _field?.clear();
    final present = widget.tags.map((t) => t.toLowerCase());
    if (tag.isNotEmpty && !present.contains(tag.toLowerCase())) {
      widget.onAdd(tag);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        if (widget.tags.isNotEmpty)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (index, tag) in widget.tags.indexed)
                InputChip(
                  label: Text(tag),
                  visualDensity: VisualDensity.compact,
                  onDeleted: () => widget.onRemove(index),
                  deleteButtonTooltipMessage: 'Remove "$tag"',
                ),
            ],
          ),
        Autocomplete<String>(
          optionsBuilder: _options,
          fieldViewBuilder: (context, controller, focusNode, _) => TextField(
            controller: _field = controller,
            focusNode: focusNode,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              isDense: true,
              hintText: 'Add a tag',
              prefixIcon: Icon(Icons.sell_outlined, size: 18),
              border: OutlineInputBorder(),
            ),
            onSubmitted: (text) {
              _add(text);
              focusNode.requestFocus();
            },
          ),
          onSelected: _add,
        ),
      ],
    );
  }
}
