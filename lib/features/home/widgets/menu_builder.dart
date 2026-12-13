/// Menu builder for the HealthPod home screen.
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
/// Authors: Kevin Wang, Graham Williams, Ashley Tang, Tony Chen

library;

import 'package:material_ui/material_ui.dart';
import 'package:solidui/solidui.dart';

import 'package:healthpod/features/home/tab.dart';
import 'package:healthpod/features/home/widgets/file_management_content.dart';
import 'package:healthpod/features/medical/tab.dart';
import 'package:healthpod/features/resources/tab.dart';

/// Utility class for building HealthPod navigation menu items.

class HealthPodMenuBuilder {
  const HealthPodMenuBuilder._();

  /// Positions in the menu of the pages other code needs to recognise.

  static const int medicalIndex = 1;
  static const int filesIndex = 2;

  /// Builds the basic HealthPod menu items.

  static List<SolidMenuItem> buildBasicHealthPodMenu() => [
        const SolidMenuItem(
          title: 'Home',
          icon: Icons.home,
          tooltip: '''

    **Home**

    Tap here to view your HealthPod overview and dashboard, and to view,
    add and manage your **Appointments**, your **Activity** diary and your
    health **Profile**.

    ''',
          child: HomeTab(),
        ),
        const SolidMenuItem(
          title: 'Medical',
          icon: Icons.medical_services,
          tooltip: '''

    **Medical**

    Tap here for your **Heart**, **Medications**, **Vaccinations** and
    **Pathology** records. Each has a **View** tab to visualise your data,
    for example blood pressure trends or a vaccination timeline, an **Add**
    tab to enter new data, and a **Data** tab to view, modify or remove what
    is saved in your pod. To upload data from a *CSV* file visit the
    **Files** tab.

    ''',
          child: MedicalTab(),
        ),
        const SolidMenuItem(
          title: 'Files',
          icon: Icons.folder,
          tooltip: '''

    **Files**

    Tap here to access file management features.  Here you can load
    your health data from any local *CSV* files you may have created into your
    Health Pod.

    The **Files** tab allows you to **browse** your pod storage, **upload**
    files to your pod, **download** files from your pod to you local device, and
    to **delete** files from your pod storage.

    ''',
          child: FileManagementContent(hasUserSelectedFeatureTab: false),
        ),
        const SolidMenuItem(
          title: 'Support',
          icon: Icons.library_books,
          tooltip: '''

    **Support**

    Tap here to access a comprehensive collection of health
    resources including:

    - Health information and guides

    - External trusted resources

    - Useful health calculators and tools

    ''',
          child: ResourcesTab(),
        ),
      ];

  /// Builds the HealthPod menu with callbacks for file management.

  static List<SolidMenuItem> buildHealthPodMenuWithCallbacks({
    required Function(String importType)? onImportSuccess,
    required bool hasUserSelectedFeatureTab,
  }) {
    final basicMenu = buildBasicHealthPodMenu();

    // Find the Files menu item and replace it with one that has the callback.

    return basicMenu.map((item) {
      if (item.title == 'Files') {
        return SolidMenuItem(
          title: item.title,
          icon: item.icon,
          tooltip: item.tooltip,
          child: FileManagementContent(
            onImportSuccess: onImportSuccess,
            hasUserSelectedFeatureTab: hasUserSelectedFeatureTab,
          ),
        );
      }
      return item;
    }).toList();
  }
}
