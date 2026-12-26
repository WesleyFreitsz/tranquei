import '../checklist/checklist.dart';
import 'departure.dart';

const departureWindow = Duration(hours: 1);
const _signalJitter = Duration(minutes: 10);

bool coversExit(Departure departure, DateTime exitAt) {
  final finishedAt = departure.finishedAt;
  return finishedAt != null &&
      exitAt.difference(finishedAt) <= departureWindow;
}

List<String> missingOnExit({
  required DateTime exitAt,
  required List<Checklist> checklists,
  DateTime? previousExit,
  Departure? last,
}) {
  if (previousExit != null &&
      exitAt.difference(previousExit).abs() < _signalJitter) {
    return const [];
  }
  final current =
      last != null &&
          exitAt.difference(last.lastTouchedAt) <= departureWindow &&
          (previousExit == null || last.lastTouchedAt.isAfter(previousExit))
      ? last
      : null;
  if (current != null) {
    if (coversExit(current, exitAt)) return const [];
    return [
      for (final step in current.steps)
        if (step.outcome == Outcome.pending)
          if (step.confirmed.isEmpty)
            step.item.name
          else
            for (final part in step.missing) part.name,
    ];
  }
  final items = checklistForDay(checklists, exitAt.weekday)?.items ?? const [];
  final critical = items.where((item) => item.critical);
  return [
    for (final item in critical.isEmpty ? items : critical) item.name,
  ];
}

typedef TimedReminder = ({DateTime at, Checklist checklist});

List<TimedReminder> upcomingReminders({
  required DateTime now,
  required List<Checklist> checklists,
  Departure? last,
  int days = 14,
  int limit = 60,
}) {
  final reminders = <TimedReminder>[
    for (final checklist in checklists)
      if (checklist.leaveAt case final leaveAt?)
        if (checklist.items.isNotEmpty)
          for (var day = 0; day < days; day++)
            if (DateTime(now.year, now.month, now.day + day, 0, leaveAt)
                case final at
                when at.isAfter(now) &&
                    (checklist.weekdays.isEmpty ||
                        checklist.weekdays.contains(at.weekday)) &&
                    (last == null || !coversExit(last, at)))
              (at: at, checklist: checklist),
  ]..sort((a, b) => a.at.compareTo(b.at));
  return reminders.take(limit).toList();
}
