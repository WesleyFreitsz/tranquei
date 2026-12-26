const weekdayNames = [
  'segunda',
  'terça',
  'quarta',
  'quinta',
  'sexta',
  'sábado',
  'domingo',
];

String joinNames(List<String> names) => names.length < 2
    ? names.join()
    : '${names.sublist(0, names.length - 1).join(', ')} e ${names.last}';

String clock(DateTime at) => clockOfMinute(at.hour * 60 + at.minute);

String clockOfMinute(int minute) =>
    '${_twoDigits(minute ~/ 60)}h${_twoDigits(minute % 60)}';

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String whenItWas(DateTime at, DateTime now) {
  if (sameDay(at, now)) return 'às ${clock(at)}';
  if (sameDay(at, DateTime(now.year, now.month, now.day - 1))) {
    return 'ontem, às ${clock(at)}';
  }
  return '${weekdayNames[at.weekday - 1]}, '
      '${_twoDigits(at.day)}/${_twoDigits(at.month)}, às ${clock(at)}';
}

String _twoDigits(int value) => value.toString().padLeft(2, '0');
