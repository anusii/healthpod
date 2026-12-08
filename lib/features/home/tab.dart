/// Home tab: the overview dashboard, appointments, activities and health
/// profile.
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

import 'package:healthpod/features/activity/editor_page.dart';
import 'package:healthpod/features/activity/survey.dart';
import 'package:healthpod/features/activity/tab.dart';
import 'package:healthpod/features/diary/editor_page.dart';
import 'package:healthpod/features/diary/survey.dart';
import 'package:healthpod/features/diary/tab.dart';
import 'package:healthpod/features/health_profile/history_page.dart';
import 'package:healthpod/features/health_profile/summary.dart';
import 'package:healthpod/features/health_profile/survey.dart';
import 'package:healthpod/features/home/widgets/section_tabs.dart';
import 'package:healthpod/widgets/feature_page.dart';
import 'package:healthpod/widgets/home_page.dart';

/// The Home page. Appointments, activities and the health profile are about
/// the person rather than their measurements, so they live here beside the
/// overview dashboard, each showing its View page with Add and Data pop ups.

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    return SectionTabs(
      panels: [
        ('Overview', HomePage(onNavigateToProfile: () {})),
        (
          'Appointments',
          FeaturePage(
            title: 'Appointments',
            view: const DiaryTab(),
            add: AppointmentSurvey(),
            data: const AppointmentEditorPage(),
          ),
        ),
        const (
          'Activity',
          FeaturePage(
            title: 'Activity',
            view: ActivityTab(),
            add: ActivitySurvey(),
            data: ActivityEditorPage(),
          ),
        ),
        (
          'Profile',
          FeaturePage(
            title: 'Profile',
            view: const HealthProfileSummary(),
            add: HealthProfileSurvey(),
            data: const HealthProfileHistoryPage(),
          ),
        ),
      ],
    );
  }
}
