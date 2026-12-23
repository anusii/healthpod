/// Create Solid Login Widget.
//
// Time-stamp: <Sunday 2026-10-11 05:33:11 +1100 Graham Williams>
//
/// Copyright (C) 2025, Software Innovation Institute, ANU
///
/// Licensed under the GNU General Public License, Version 3 (the "License");
///
/// License: https://opensource.org/license/gpl-3-0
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
/// Authors: Ashley Tang

library;

import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:material_ui/material_ui.dart';
import 'package:solidui/solidui.dart';

import 'package:healthpod/home.dart';

/// Solid POD Authentication Widget Creator.
///
/// Returns the standard [SolidLogin] widget, which authenticates against the
/// user's Solid server using an external browser. solidui handles server URL
/// and security-key entry as part of the login flow.

///
/// [skipLogin] says whether start-up goes straight into the app. solidui
/// reads it only for the first login page of a run, so the login page
/// rebuilt for logging in again later can leave it at its default.

Widget createSolidLogin(BuildContext context, {bool skipLogin = true}) {
  return SolidLogin(
    // 20261128 gjw Login is not required to use HealthPod. Readings are kept
    // on this device until the user logs in and syncs them to the Pod.
    //
    // 20261223 gjw Except once a Pod has been used: a session that cannot be
    // restored then stops at the login page, whose close button goes into
    // the app without the Pod.

    skipLogin: skipLogin,
    appDirectory: 'healthpod',
    title: 'Health Pod\nManage and Query Health Docs',
    image: const AssetImage('assets/images/app_image.jpg'),
    logo: const AssetImage('assets/images/app_icon.png'),
    link: 'https://anusii.github.io/healthpod',
    clientId: 'https://anusii.github.io/healthpod/client-profile.jsonld',
    redirectUris: kIsWeb
        ? ['${Uri.base.origin}/redirect.html']
        : const [
            'com.togaware.healthpod://redirect',
            'http://localhost:4400/redirect.html',
          ],
    child: const HealthPodHome(),
  );
}
