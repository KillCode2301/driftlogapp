// Dates are written the way the web app writes them. A "day" is a DateTime at
// local midnight, and a "month" is the midnight of its first day.

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

const weekdayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// Column heads of a month grid, Sunday first.
const weekdayInitials = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

String pad2(int n) => n.toString().padLeft(2, '0');

DateTime dayOf(DateTime at) => DateTime(at.year, at.month, at.day);
DateTime monthOf(DateTime at) => DateTime(at.year, at.month);
DateTime addDays(DateTime day, int n) =>
    DateTime(day.year, day.month, day.day + n);
DateTime addMonths(DateTime month, int n) =>
    DateTime(month.year, month.month + n);
int daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

/// Whole days from [from] to [to], unaffected by daylight saving.
int daysBetween(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

String monthName(DateTime d) => _months[d.month - 1];
String shortMonth(DateTime d) => monthName(d).substring(0, 3);
String weekdayName(DateTime d) => weekdayNames[d.weekday - 1];
String shortWeekday(DateTime d) => weekdayName(d).substring(0, 3);

/// "Thursday, 10 December 2026"
String longDay(DateTime d) =>
    '${weekdayName(d)}, ${d.day} ${monthName(d)} ${d.year}';

/// "Friday, 11 December", with the year only when it isn't [thisYear].
String chipDay(DateTime d, int thisYear) =>
    '${weekdayName(d)}, ${d.day} ${monthName(d)}'
    '${d.year == thisYear ? '' : ' ${d.year}'}';

/// "Thursday 10", for rows that already sit under their month.
String weekdayDay(DateTime d) => '${weekdayName(d)} ${d.day}';

/// "December 2026"
String monthLabel(DateTime d) => '${monthName(d)} ${d.year}';

/// "3 Mar 2025"
String shortDay(DateTime d) => '${d.day} ${shortMonth(d)} ${d.year}';

/// "Wed 16 Dec"
String cardDay(DateTime d) => '${shortWeekday(d)} ${d.day} ${shortMonth(d)}';

/// "21:05"
String clockTime(DateTime at) => '${pad2(at.hour)}:${pad2(at.minute)}';

/// "10 Dec 2026, 21:05"
String stamp(DateTime at) => '${shortDay(at)}, ${clockTime(at)}';

/// "Today", "Yesterday", "Friday, 11 December" or, further back, with a year.
String friendlyDay(DateTime day, DateTime today) {
  return switch (daysBetween(today, day)) {
    0 => 'Today',
    -1 => 'Yesterday',
    1 => 'Tomorrow',
    _ => chipDay(day, today.year),
  };
}

/// The days of a month in six weeks, Sunday first, with nulls around them, so
/// a calendar keeps one height whatever the month.
List<DateTime?> monthCells(DateTime month) {
  final blanks = DateTime(month.year, month.month).weekday % 7;
  final days = daysInMonth(month.year, month.month);
  return List.generate(42, (i) {
    final d = i - blanks + 1;
    return d < 1 || d > days ? null : DateTime(month.year, month.month, d);
  });
}

String plural(int n, String one, String many) =>
    '${thousands(n)} ${n == 1 ? one : many}';

/// "12,480"
String thousands(int n) => n.toString().replaceAllMapped(
  RegExp(r'(\d)(?=(\d{3})+$)'),
  (m) => '${m[1]},',
);
