/// Tells a returning user that they are no longer logged in to their Pod.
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
import 'package:solidpod/solidpod.dart' show getWebId;

/// Shows a notice when a WebID is stored, so the user has logged in before.
/// Called only once start-up has found the user is not logged in.
///
/// Someone who has never logged in is using HealthPod on this device by
/// choice and is not told anything. A stored WebID is not a session: the
/// access token can expire while the WebID stays, which is the case caught
/// here, matching RadioPod and InnerPod.

Future<void> noteExpiredSession(BuildContext context) async {
  try {
    final webId = await getWebId();
    if (webId == null || webId.isEmpty) return;
  } on Object catch (e) {
    // An unanswerable question is not worth a dialog the user cannot act on.

    debugPrint('[HealthPod] could not check for a stored WebID: $e');
    return;
  }

  if (!context.mounted) return;

  await showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.info_outline),
          SizedBox(width: 8),
          Expanded(child: Text('Your Pod session has expired')),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: const Text(
          'You were previously logged in to your Pod, but are not logged in '
          'now. Blood pressure readings you add will be saved on this device '
          'until you log in again, and can then be copied to your Pod with '
          'Sync To Pod under Data.\n\n'
          'Log in again from the profile menu to reconnect to your Pod.',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}
