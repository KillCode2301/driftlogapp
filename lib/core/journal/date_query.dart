import 'package:driftlogapp/core/format/days.dart';

/// A date read out of a search, so "27 Aug", "Aug 2025" or "yesterday" finds
/// those days. A yearly match repeats every year.
sealed class DateMatch {
  const DateMatch(this.label);

  final String label;

  bool contains(DateTime day);
}

class DateRange extends DateMatch {
  const DateRange(this.start, this.end, super.label);

  final DateTime start;
  final DateTime end;

  @override
  bool contains(DateTime day) => !day.isBefore(start) && !day.isAfter(end);
}

class YearlyDate extends DateMatch {
  const YearlyDate(this.month, this.day, super.label);

  final int month;
  final int? day;

  @override
  bool contains(DateTime d) =>
      d.month == month && (day == null || d.day == day);
}

typedef ParsedQuery = ({String words, DateMatch? date});

typedef _Rule = ({
  RegExp re,
  DateMatch? Function(Match m, DateTime today) read,
});

const _month =
    r'(jan(?:uary)?|feb(?:ruary)?|mar(?:ch)?|apr(?:il)?|may|june?|july?|aug(?:ust)?|sep(?:t(?:ember)?)?|oct(?:ober)?|nov(?:ember)?|dec(?:ember)?)\.?';
const _dayNo = r'(\d{1,2})(?:st|nd|rd|th)?';
const _year = r"(\d{4}|'\d{2})";
const _weekday = '(sunday|monday|tuesday|wednesday|thursday|friday|saturday)';

RegExp _re(String source) => RegExp(source, caseSensitive: false);

int _monthNumber(String name) =>
    const [
      'jan', 'feb', 'mar', 'apr', 'may', 'jun', //
      'jul', 'aug', 'sep', 'oct', 'nov', 'dec',
    ].indexOf(name.substring(0, 3).toLowerCase()) +
    1;

int _yearNumber(String y) =>
    y.startsWith("'") ? 2000 + int.parse(y.substring(1)) : int.parse(y);

DateMatch _oneDay(DateTime d, [String? prefix]) => DateRange(
  d,
  d,
  prefix == null
      ? '${weekdayName(d)} ${d.day} ${monthName(d)} ${d.year}'
      : '$prefix, ${d.day} ${monthName(d)}',
);

DateMatch? _monthRange(int y, int m) => m < 1 || m > 12
    ? null
    : DateRange(
        DateTime(y, m),
        DateTime(y, m, daysInMonth(y, m)),
        monthLabel(DateTime(y, m)),
      );

DateMatch _yearRange(int y) =>
    DateRange(DateTime(y), DateTime(y, 12, 31), '$y');

DateMatch? _exact(int y, int m, int d) =>
    m < 1 || m > 12 || d < 1 || d > daysInMonth(y, m)
    ? null
    : _oneDay(DateTime(y, m, d));

DateMatch? _yearly(int m, [int? d]) {
  if (m < 1 || m > 12) return null;
  // 2024 allows 29 February.
  if (d != null && (d < 1 || d > daysInMonth(2024, m))) return null;
  final name = monthName(DateTime(2024, m));
  return YearlyDate(m, d, '${d == null ? '' : '$d '}$name, every year');
}

/// Day first, unless only the American order makes a real date.
(int day, int month) _dayMonth(String a, String b) {
  final (x, y) = (int.parse(a), int.parse(b));
  return x <= 12 && y > 12 ? (y, x) : (x, y);
}

// Tried in order; the first that matches wins.
final List<_Rule> _rules = [
  (
    re: _re(r'\b(\d{4})[-/.](\d{1,2})[-/.](\d{1,2})\b'),
    read: (m, _) =>
        _exact(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!)),
  ),
  (
    re: _re(r'\b(\d{4})-(\d{1,2})\b'),
    read: (m, _) => _monthRange(int.parse(m[1]!), int.parse(m[2]!)),
  ),
  (
    re: _re(r'\b(\d{1,2})([/.-])(\d{1,2})\2(\d{4}|\d{2})\b'),
    read: (m, _) {
      final (d, mo) = _dayMonth(m[1]!, m[3]!);
      final y = int.parse(m[4]!);
      return _exact(y < 100 ? 2000 + y : y, mo, d);
    },
  ),
  // Only with a slash, so "3.5 km" and "2-3 hours" stay words.
  (
    re: _re(r'\b(\d{1,2})/(\d{1,2})\b'),
    read: (m, _) {
      final (d, mo) = _dayMonth(m[1]!, m[2]!);
      return _yearly(mo, d);
    },
  ),
  (
    re: _re('\\b$_dayNo(?:\\s+of)?\\s+$_month(?:,?\\s+$_year)?(?![\\w\'])'),
    read: (m, _) => m[3] == null
        ? _yearly(_monthNumber(m[2]!), int.parse(m[1]!))
        : _exact(_yearNumber(m[3]!), _monthNumber(m[2]!), int.parse(m[1]!)),
  ),
  (
    re: _re('\\b$_month\\s+$_dayNo\\b(?:,?\\s+$_year(?![\\w\']))?'),
    read: (m, _) => m[3] == null
        ? _yearly(_monthNumber(m[1]!), int.parse(m[2]!))
        : _exact(_yearNumber(m[3]!), _monthNumber(m[1]!), int.parse(m[2]!)),
  ),
  (
    re: _re('\\b$_month,?\\s+$_year(?![\\w\'])'),
    read: (m, _) => _monthRange(_yearNumber(m[2]!), _monthNumber(m[1]!)),
  ),
  (re: _re(r'\btoday\b'), read: (_, t) => _oneDay(t, 'Today')),
  (
    re: _re(r'\byesterday\b'),
    read: (_, t) => _oneDay(addDays(t, -1), 'Yesterday'),
  ),
  (
    re: _re(r'\b(\d{1,3}) days? ago\b'),
    read: (m, t) => _oneDay(addDays(t, -int.parse(m[1]!))),
  ),
  // Weeks start on Sunday, like the calendar.
  (
    re: _re(r'\b(this|last) week\b'),
    read: (m, t) {
      final sunday = addDays(t, -(t.weekday % 7));
      return m[1]!.toLowerCase() == 'last'
          ? DateRange(addDays(sunday, -7), addDays(sunday, -1), 'Last week')
          : DateRange(sunday, t, 'This week');
    },
  ),
  (
    re: _re(r'\b(this|last) month\b'),
    read: (m, t) {
      final month = addMonths(t, m[1]!.toLowerCase() == 'last' ? -1 : 0);
      return _monthRange(month.year, month.month);
    },
  ),
  (
    re: _re(r'\b(this|last) year\b'),
    read: (m, t) =>
        _yearRange(t.year - (m[1]!.toLowerCase() == 'last' ? 1 : 0)),
  ),
  // "friday" is the latest one, today included; "last friday" is before today.
  (
    re: _re('\\b(last\\s+)?$_weekday\\b'),
    read: (m, t) {
      final want =
          weekdayNames.indexWhere(
            (w) => w.toLowerCase() == m[2]!.toLowerCase(),
          ) +
          1;
      var back = (t.weekday - want + 7) % 7;
      if (m[1] != null && back == 0) back = 7;
      return _oneDay(addDays(t, -back));
    },
  ),
  (
    re: _re(r'\b(19\d{2}|20\d{2})\b'),
    read: (m, _) => _yearRange(int.parse(m[1]!)),
  ),
  // A month alone, and only alone: "may" and "march" are everyday words.
  (re: _re('^\\s*$_month\\s*\$'), read: (m, _) => _yearly(_monthNumber(m[1]!))),
];

/// Splits a search into a date and the words around it. A search in double
/// quotes is never read as a date.
ParsedQuery parseSearchQuery(String query, DateTime today) {
  final q = query.trim();
  final quoted = RegExp(r'^"(.*)"$').firstMatch(q);
  if (quoted != null) return (words: quoted[1]!, date: null);
  for (final rule in _rules) {
    final m = rule.re.firstMatch(q);
    if (m == null) continue;
    final date = rule.read(m, today);
    // Looks like a date but isn't one (31 Feb): search the words as typed.
    if (date == null) return (words: q, date: null);
    final words = '${q.substring(0, m.start)} ${q.substring(m.end)}'
        .replaceFirst(_re(r'\b(on|in|from|during)\s*$'), '')
        .replaceFirst(_re(r'^\s*(on|in|from|during)\b'), '')
        .replaceAll(RegExp(r'[,\s]+'), ' ')
        .trim();
    return (words: words, date: date);
  }
  return (words: q, date: null);
}
