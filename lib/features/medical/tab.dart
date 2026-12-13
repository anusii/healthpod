/// Medical tab: each medical feature's View page, with Add and Data pop ups.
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

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:healthpod/features/bp/survey.dart';
import 'package:healthpod/features/charts/bp_combined_visualisation.dart';
import 'package:healthpod/features/charts/medication_visualisation.dart';
import 'package:healthpod/features/charts/vaccination_visualisation.dart';
import 'package:healthpod/features/medication/survey.dart';
import 'package:healthpod/features/pathology/editor.dart';
import 'package:healthpod/features/pathology/importer.dart';
import 'package:healthpod/features/pathology/visualisation.dart';
import 'package:healthpod/features/table/bp_editor/page.dart';
import 'package:healthpod/features/table/medication_editor/page.dart';
import 'package:healthpod/features/table/vaccination_editor/page.dart';
import 'package:healthpod/features/vaccination/survey.dart';
import 'package:healthpod/providers/tab_state.dart';
import 'package:healthpod/widgets/feature_page.dart';

/// The medical features, in tab order. The selected feature is shared through
/// [tabStateProvider] so the Files page opens the matching pod folder.

final List<FeaturePage> medicalPanels = [
  FeaturePage(
    title: 'Heart',
    view: const BPCombinedVisualisation(),
    add: BPSurvey(),
    data: const BPEditorPage(),
  ),
  FeaturePage(
    title: 'Medications',
    view: const MedicationVisualisation(),
    add: MedicationSurvey(),
    data: const MedicationEditorPage(),
  ),
  FeaturePage(
    title: 'Vaccinations',
    view: const VaccinationVisualisation(),
    add: VaccinationSurvey(),
    data: const VaccinationEditorPage(),
  ),
  const FeaturePage(
    title: 'Pathology',
    view: PathologyVisualisation(),
    add: PathologySurvey(),
    data: PathologyEditorPage(),
  ),
];

class MedicalTab extends ConsumerStatefulWidget {
  const MedicalTab({super.key});

  @override
  ConsumerState<MedicalTab> createState() => _MedicalTabState();
}

class _MedicalTabState extends ConsumerState<MedicalTab>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: medicalPanels.length, vsync: this);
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
          tabs: [for (final panel in medicalPanels) Tab(text: panel.title)],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: medicalPanels,
          ),
        ),
      ],
    );
  }
}
