/// HealthPod - Collect and analyse health data preserving privacy using PODs.
///
// Time-stamp: <Saturday 2026-05-09 06:53:57 +1000 Graham Williams>
///
/// Copyright (C) 2024-2025, Software Innovation Institute, ANU.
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
/// Authors: Graham Williams, Ashley Tang

library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:solidui/solidui.dart';
import 'package:window_manager/window_manager.dart';

import 'package:healthpod/healthpod.dart';
import 'package:healthpod/utils/pod_login_record.dart';

/// Main entry point for the [HealthPod] application.

void main() async {
  // This is the main entry point for the app. The [async] is required because
  // we asynchronously [await] the window manager below. Often, `main()` will
  // include only [runApp].

  // Globally remove [debugPrint] messages.

  // debugPrint = (String? message, {int? wrapWidth}) {
  //   null;
  // };

  // Ensure Flutter bindings are initialised for async operations

  WidgetsFlutterBinding.ensureInitialized();

  // Initialise SolidUI security key manager to handle all user security key
  // requests.

  SolidSecurityKeyCentralManager.instance;

  if (isDesktop) {
    // Support [windowManager] options for the desktop. We do this here before
    // running the app. If there is no [windowManager] options we probably don't
    // need this whole section.

    await windowManager.ensureInitialized();

    // 20260913 gjw Open at the size the window was last left at, which the
    // user sets, and turns off remembering, under Settings in the profile
    // menu. The size is read here rather than through SolidWindowSize.show
    // because this app has its own work to do once the window is ready.

    final windowOptions = WindowOptions(
      // Set various desktop window options here.

      // Setting [alwaysOnTop] here will ensure the app starts on top of other
      // apps on the desktop so that it is visible (otherwise, with GNOME on
      // Ubuntu the app is often lost below other windows on startup).
      // We later turn it off as we don't want to force it always on top.
      alwaysOnTop: true,

      // The [title] is used for the window manager's window title.
      title: 'HealthPod - Private Solid Pod for Health Data',

      size: await SolidWindowSize.saved(),
    );

    // Once the window manager is ready we reconfigure it a little.

    await windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.show();
      await windowManager.focus();
      await windowManager.setAlwaysOnTop(false);
    });

    // Keep the remembered size up to date as the window is resized.

    SolidWindowSize.watch();
  }

  // The runApp() function takes the given Widget and makes it the root of the
  // widget tree.

  // 20261223 gjw Skip the login page only on a device that has never been
  // logged in to a Pod from HealthPod. See PodLoginRecord.

  final skipLogin = !await PodLoginRecord.seen();

  runApp(ProviderScope(child: HealthPod(skipLogin: skipLogin)));
}
