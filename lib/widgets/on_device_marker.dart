/// Marks a record kept on this device rather than in the Pod.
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

/// A small device icon shown beside a record saved while not logged in.

class OnDeviceMarker extends StatelessWidget {
  const OnDeviceMarker({super.key});

  @override
  Widget build(BuildContext context) {
    return MarkdownTooltip(
      message: '''

**On This Device**

This record was saved while you were not logged in, so it is kept on this
device and is not yet in your Pod. It is moved there when you next log in,
or use Sync To Pod once logged in.

''',
      child: Icon(
        Icons.phone_android,
        size: 18,
        color: Theme.of(context).colorScheme.tertiary,
      ),
    );
  }
}
