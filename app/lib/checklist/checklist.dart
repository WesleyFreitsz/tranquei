enum Gesture { key, window, pocket, cats }

class ChecklistItem {
  const ChecklistItem({
    required this.name,
    required this.gesture,
    this.room = '',
    this.critical = false,
    this.wantsPhoto = false,
    this.parts = const [],
  });

  factory ChecklistItem.fromJson(Map<String, Object?> json) => ChecklistItem(
    name: json['name']! as String,
    gesture: Gesture.values.byName(json['gesture']! as String),
    room: json['room']! as String,
    critical: json['critical']! as bool,
    wantsPhoto: json['wantsPhoto']! as bool,
    parts: (json['parts']! as List<Object?>).cast<String>(),
  );

  final String name;
  final Gesture gesture;
  final String room;
  final bool critical;
  final bool wantsPhoto;
  final List<String> parts;

  Map<String, Object?> toJson() => {
    'name': name,
    'gesture': gesture.name,
    'room': room,
    'critical': critical,
    'wantsPhoto': wantsPhoto,
    'parts': parts,
  };
}

class Checklist {
  const Checklist({
    required this.id,
    required this.name,
    this.items = const [],
    this.weekdays = const {},
    this.leaveAt,
  });

  factory Checklist.fromJson(Map<String, Object?> json) => Checklist(
    id: json['id']! as int,
    name: json['name']! as String,
    items: [
      for (final item in json['items']! as List<Object?>)
        ChecklistItem.fromJson(item! as Map<String, Object?>),
    ],
    weekdays: (json['weekdays']! as List<Object?>).cast<int>().toSet(),
    leaveAt: json['leaveAt'] as int?,
  );

  final int id;
  final String name;
  final List<ChecklistItem> items;
  final Set<int> weekdays;
  final int? leaveAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'items': [for (final item in items) item.toJson()],
    'weekdays': weekdays.toList(),
    'leaveAt': leaveAt,
  };
}

Checklist? checklistForDay(List<Checklist> checklists, int weekday) {
  final usable = checklists.where((checklist) => checklist.items.isNotEmpty);
  return usable
          .where((checklist) => checklist.weekdays.contains(weekday))
          .firstOrNull ??
      usable.where((checklist) => checklist.weekdays.isEmpty).firstOrNull;
}
