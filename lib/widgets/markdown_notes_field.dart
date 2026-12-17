/// A markdown notes field: an Emacs-keyed editor with an Edit/Preview toggle.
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

import 'package:emacs_text_field/emacs_text_field.dart'
    show EmacsTextField, writePrimarySelection;
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:markdown_tooltip/markdown_tooltip.dart';
import 'package:material_ui/material_ui.dart';

import 'package:healthpod/widgets/legacy_material.dart';

/// A [label]led markdown field editing [controller]'s text with an
/// [EmacsTextField], and a button that toggles to a rendered preview, as
/// diarypod's entry notes do.

class MarkdownNotesField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String hintText;
  final int minLines;

  const MarkdownNotesField({
    super.key,
    required this.controller,
    required this.label,
    this.hintText = 'Details, thoughts, markdown…',
    this.minLines = 4,
  });

  @override
  State<MarkdownNotesField> createState() => _MarkdownNotesFieldState();
}

class _MarkdownNotesFieldState extends State<MarkdownNotesField> {
  bool _preview = false;

  Widget _previewBox(ColorScheme cs) {
    final text = widget.controller.text;
    return Container(
      constraints: BoxConstraints(minHeight: 24.0 * widget.minLines),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: cs.outline),
        borderRadius: BorderRadius.circular(4),
      ),
      child: text.trim().isEmpty
          ? Text(
              'Nothing to preview.',
              style: TextStyle(
                color: cs.onSurfaceVariant,
                fontStyle: FontStyle.italic,
              ),
            )
          : SelectionArea(
              // 20261218 gjw Selecting preview text sets the X primary
              // selection, as selecting in the editor does.

              onSelectionChanged: (value) {
                final selected = value?.plainText ?? '';
                if (selected.isNotEmpty) writePrimarySelection(selected);
              },
              child: legacyMaterial(MarkdownBody(data: text, shrinkWrap: true)),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Row(
          children: [
            Text(widget.label, style: theme.textTheme.labelLarge),
            const Spacer(),
            MarkdownTooltip(
              message: _preview
                  ? '''

**Edit**

Return to editing the ${widget.label.toLowerCase()} as markdown text.

'''
                  : '''

**Preview**

Show the ${widget.label.toLowerCase()} rendered from markdown:
headings, lists, **bold**, *italics* and links.

''',
              child: TextButton.icon(
                onPressed: () => setState(() => _preview = !_preview),
                icon: Icon(
                  _preview ? Icons.edit_outlined : Icons.preview_outlined,
                  size: 16,
                ),
                label: Text(_preview ? 'Edit' : 'Preview'),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
          ],
        ),
        _preview
            ? _previewBox(theme.colorScheme)
            : EmacsTextField(
                controller: widget.controller,
                minLines: widget.minLines,
                decoration: InputDecoration(
                  border: const OutlineInputBorder(),
                  hintText: widget.hintText,
                  alignLabelWithHint: true,
                ),
              ),
      ],
    );
  }
}
