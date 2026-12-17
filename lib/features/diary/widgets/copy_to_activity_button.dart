/// Button copying an appointment into the activity diary.
///
/// Copyright (C) 2026, Software Innovation Institute, ANU.
///
/// Licensed under the GNU General Public License, Version 3 (the "License").
///
/// License: https://opensource.org/license/gpl-3-0.

library;

import 'package:material_ui/material_ui.dart';

import 'package:healthpod/features/activity/models/activity.dart';
import 'package:healthpod/features/activity/service.dart';
import 'package:healthpod/theme/app_colors.dart';
import 'package:healthpod/utils/handle_submit.dart';
import 'package:healthpod/widgets/action_buttons.dart';

import '../models/appointment.dart';

/// Copies an [appointment] to the activity diary, with the same date and
/// title and its description as the notes, so the outcome of the visit can
/// be recorded there. The appointment itself is left as it is.

class CopyToActivityButton extends StatelessWidget {
  final Appointment appointment;

  const CopyToActivityButton({required this.appointment, super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ActionButton(
      icon: Icons.directions_run,
      tooltip: '''

**Copy to Activity**

Add this appointment to your **Activity** diary, with the same date, title
and notes, so you can record its outcome and any other notes there.

''',
      colour: isDark ? AppColors.tertiaryDark : AppColors.tertiary,
      onPressed: () => handleSurveySubmit(
        context: context,
        responses: Activity(
          date: appointment.date,
          title: appointment.title,
          notes: appointment.description,
        ).toJson(),
        podPath: ActivityService.feature,
        filePrefix: ActivityService.feature,
        record: 'Activity',
      ),
    );
  }
}
