/// The Sync To Pod button at the right of a Data tab's heading row.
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

import 'package:markdown_tooltip/markdown_tooltip.dart';
import 'package:material_ui/material_ui.dart';

/// Copies a Data tab's records kept on this device to the Pod.
///
/// Shown only while logged in and with [count] records on the device. On
/// narrow screens it collapses to an icon so the heading still fits.

class SyncToPodButton extends StatelessWidget {
  const SyncToPodButton({
    super.key,
    required this.count,
    required this.onPressed,
  });

  /// How many records are on this device and not yet in the Pod.

  final int count;

  /// Called when the button is pressed.

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isNarrowScreen = MediaQuery.of(context).size.width < 600;
    final records = count == 1 ? '1 record' : '$count records';

    return MarkdownTooltip(
      message: '''

**Sync To Pod**

Copy the $records saved on this device, marked with a device icon, to your
Pod, encrypted. Each is removed from this device once it is in your Pod.

''',
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            padding: isNarrowScreen
                ? const EdgeInsets.all(12)
                : const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            backgroundColor: colorScheme.tertiaryContainer,
            foregroundColor: colorScheme.onTertiaryContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(isNarrowScreen ? 12 : 8),
            ),
            minimumSize: isNarrowScreen ? const Size(46, 46) : null,
          ),
          onPressed: onPressed,
          child: isNarrowScreen
              ? const Icon(Icons.cloud_upload)
              : const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.cloud_upload),
                    SizedBox(width: 8),
                    Text('Sync To Pod'),
                  ],
                ),
        ),
      ),
    );
  }
}
