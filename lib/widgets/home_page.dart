/// Home Page Widget
//
// Time-stamp: <Friday 2025-02-21 08:30:05 +1100 Graham Williams>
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
/// Authors: Kevin Wang, Zheyuan Xu

library;

import 'package:material_ui/material_ui.dart';

import 'package:healthpod/features/home/service/components/appointment_card.dart';
import 'package:healthpod/features/home/service/components/components.dart';

class HomePage extends StatefulWidget {
  final VoidCallback onNavigateToProfile;

  const HomePage({super.key, required this.onNavigateToProfile});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // Key to force rebuild of the PersonalDetails widget.

  final GlobalKey _personalDetailsKey = GlobalKey();

  // Force rebuild of the PersonalDetails widget.

  void _refreshPersonalDetails() {
    setState(() {
      // Updating the key will force a rebuild.

      _personalDetailsKey.currentState?.setState(() {});
    });
  }

  Widget _buildHeader(BuildContext context) {
    return Text(
      'Your Personal Health Data Management System',
      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurface,
          ),
      textAlign: TextAlign.center,
    );
  }

  // 20261217 gjw Cap the Appointments and Profile cards at 320 so the pair
  // sits side by side in an 800 wide window, wrapping under each other when
  // narrower, with the Plan below them.

  Widget _card(Widget child) => ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildHeader(context),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 16,
              runSpacing: 16,
              children: [
                _card(const AppointmentCard()),
                _card(
                  ProfileDetails(
                    key: _personalDetailsKey,
                    showEditButton: true,
                    onEditPressed: () {},
                    onDataChanged: _refreshPersonalDetails,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const ManagePlan(),
          ],
        ),
      ),
    );
  }
}
