const photoRetentionDays = [1, 3, 7];

String photoName(DateTime takenAt) => '${takenAt.millisecondsSinceEpoch}.jpg';

List<String> expiredPhotos(
  Iterable<String> names, {
  required DateTime now,
  required int keepDays,
}) {
  final limit = now.subtract(Duration(days: keepDays)).millisecondsSinceEpoch;
  return [
    for (final name in names)
      if ((int.tryParse(name.split('.').first) ?? 0) <= limit) name,
  ];
}
