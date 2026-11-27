/// Survey tab including blood pressure, medications, and vaccination surveys.
///
// Time-stamp: <Tuesday 2025-04-29 10:15:00 +1000 Graham Williams>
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
/// Authors: Kevin Wang, Ashley Tang
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:healthpod/features/bp/survey.dart';
import 'package:healthpod/features/diary/survey.dart';
import 'package:healthpod/features/health_profile/survey.dart';
import 'package:healthpod/features/medication/survey.dart';
import 'package:healthpod/features/pathology/importer.dart';
import 'package:healthpod/features/vaccination/survey.dart';
import 'package:healthpod/providers/tab_state.dart';

final List<Map<String, dynamic>> surveyPanels = [
  {'title': 'Appointments', 'widget': AppointmentSurvey()},
  {'title': 'Health Profile', 'widget': HealthProfileSurvey()},
  {'title': 'Blood Pressure', 'widget': BPSurvey()},
  {'title': 'Medications', 'widget': MedicationSurvey()},
  {'title': 'Vaccinations', 'widget': VaccinationSurvey()},
  {'title': 'Pathology', 'widget': const PathologySurvey()},
];

class SurveyTab extends ConsumerStatefulWidget {
  const SurveyTab({super.key});

  @override
  ConsumerState<SurveyTab> createState() => _SurveyTabState();
}

class _SurveyTabState extends ConsumerState<SurveyTab>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: surveyPanels.length, vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tabState = ref.watch(tabStateProvider);
    if (tabState.selectedIndex >= 0 &&
        _tabController.index != tabState.selectedIndex) {
      _tabController.animateTo(tabState.selectedIndex);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TabBar(
          unselectedLabelColor: Colors.grey,
          controller: _tabController,
          onTap: (index) {
            if (index != ref.read(tabStateProvider).selectedIndex) {
              ref.read(tabStateProvider.notifier).setSelectedIndex(index);
            }
          },
          tabs: surveyPanels.map((tab) {
            return Tab(text: tab['title']);
          }).toList(),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: surveyPanels.map((tab) {
              return tab['widget'] as Widget;
            }).toList(),
          ),
        ),
      ],
    );
  }
}
