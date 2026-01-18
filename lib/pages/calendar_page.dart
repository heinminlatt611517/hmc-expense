import 'package:flutter/material.dart';
import 'package:hmc_expense/common_widgets/custom_app_bar_view.dart';
import 'package:table_calendar/table_calendar.dart';

class CalendarPage extends StatefulWidget {
  final DateTime initialMonth;
  const CalendarPage({super.key, required this.initialMonth});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  late DateTime focusedDay;

  @override
  void initState() {
    super.initState();
    focusedDay = widget.initialMonth;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBarView(title: "Calendar History", isShowRightIcon: false,),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: TableCalendar(
          firstDay: DateTime(2020, 1, 1),
          lastDay: DateTime(2035, 12, 31),
          focusedDay: focusedDay,
          calendarFormat: CalendarFormat.month,
          headerStyle: const HeaderStyle(formatButtonVisible: false, titleCentered: true),
          onPageChanged: (d) => setState(() => focusedDay = d),
          onDaySelected: (selected, _) {
            // Return the month user clicked
            Navigator.pop(context, DateTime(selected.year, selected.month, 1));
          },
        ),
      ),
    );
  }
}
