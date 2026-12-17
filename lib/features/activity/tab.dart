/// Activity diary: a calendar of activities over the list for a month or day.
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

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:table_calendar/table_calendar.dart';

import 'package:healthpod/dialogs/alert.dart';
import 'package:healthpod/features/activity/models/activity.dart';
import 'package:healthpod/features/activity/service.dart';
import 'package:healthpod/features/activity/widgets/activity_edit_dialog.dart';
import 'package:healthpod/features/activity/widgets/activity_list.dart';
import 'package:healthpod/features/diary/widgets/month_year_selector.dart';

/// The View page of the activity diary, laid out as the appointments calendar
/// is. Activities are added from the **Add** pop up and removed from the
/// **Data** pop up. Each can be edited here, such as to record the outcome of
/// an appointment copied in from the appointments calendar.

class ActivityTab extends StatefulWidget {
  const ActivityTab({super.key});

  @override
  State<ActivityTab> createState() => _ActivityTabState();
}

class _ActivityTabState extends State<ActivityTab> {
  DateTime _focusedDay = DateTime.now();

  /// The day the list is filtered to, or null to list the whole month.

  DateTime? _selectedDay;
  List<Activity> _activities = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadActivities();
  }

  Future<void> _loadActivities() async {
    final activities = await ActivityService.loadActivities();
    if (!mounted) return;
    setState(() {
      _activities = activities;
      _loading = false;
    });
  }

  /// Edits an activity, saving the change as a new file and then deleting the
  /// original, as the Data pop up does.

  Future<void> _editActivity(Activity original) async {
    final updated = await showActivityEditDialog(
      context,
      original,
      {for (final a in _activities) ...a.tags},
    );
    if (updated == null || !mounted) return;
    final saved = await ActivityService.saveActivity(context, updated);
    if (!mounted) return;
    if (!saved) {
      await alert(context, 'The activity was not saved.', 'Save Failed');
      return;
    }
    await ActivityService.deleteActivity(original);
    await _loadActivities();
  }

  List<Activity> _activitiesForDay(DateTime day) =>
      _activities.where((a) => isSameDay(a.date, day)).toList();

  List<Activity> _activitiesForMonth() => _activities
      .where(
        (a) =>
            a.date.year == _focusedDay.year &&
            a.date.month == _focusedDay.month,
      )
      .toList();

  // Tapping the already-selected day clears the filter so the whole month is
  // listed again.

  void _onDaySelected(DateTime selectedDay, DateTime focusedDay) {
    setState(() {
      _selectedDay = isSameDay(_selectedDay, selectedDay) ? null : selectedDay;
      _focusedDay = focusedDay;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        MonthYearSelector(
          focusedDay: _focusedDay,
          onMonthChanged: (m) => setState(() {
            _focusedDay = DateTime(_focusedDay.year, m, _focusedDay.day);
          }),
          onYearChanged: (y) => setState(() {
            _focusedDay = DateTime(y, _focusedDay.month, _focusedDay.day);
          }),

          // Step to the 1st so a 31st never rolls over a short month.

          onMonthStep: (step) => setState(() {
            _focusedDay = DateTime(_focusedDay.year, _focusedDay.month + step);
          }),
          onToday: () => setState(() {
            _focusedDay = DateTime.now();
            _selectedDay = null;
          }),
        ),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: TableCalendar<Activity>(
              firstDay: DateTime.utc(MonthYearSelector.firstYear, 1, 1),
              lastDay: DateTime.utc(MonthYearSelector.lastYear, 12, 31),
              focusedDay: _focusedDay,
              rowHeight: 38,
              daysOfWeekHeight: 20,
              headerVisible: false,
              availableCalendarFormats: const {CalendarFormat.month: 'Month'},
              selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
              eventLoader: _activitiesForDay,
              onDaySelected: _onDaySelected,
              onPageChanged: (focusedDay) {
                setState(() => _focusedDay = focusedDay);
              },
              calendarStyle: CalendarStyle(
                markersMaxCount: 1,
                markerSize: 8,
                cellMargin: const EdgeInsets.all(4),
                markerDecoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ActivityList(
            loading: _loading,
            monthName: DateFormat('MMMM').format(_focusedDay),
            selectedDay: _selectedDay,
            items: _selectedDay != null
                ? _activitiesForDay(_selectedDay!)
                : _activitiesForMonth(),
            onShowMonth: () => setState(() => _selectedDay = null),
            onEdit: _editActivity,
          ),
        ),
      ],
    );
  }
}
