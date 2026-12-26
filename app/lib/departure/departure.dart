import '../checklist/checklist.dart';

enum Outcome { pending, done, skipped }

class Part {
  const Part(this.name, [this.confirmedAt]);

  factory Part.fromJson(Map<String, Object?> json) {
    final confirmedAt = json['confirmedAt'] as int?;
    return Part(
      json['name']! as String,
      confirmedAt == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(confirmedAt),
    );
  }

  final String name;
  final DateTime? confirmedAt;

  Map<String, Object?> toJson() => {
    'name': name,
    'confirmedAt': confirmedAt?.millisecondsSinceEpoch,
  };
}

class DepartureStep {
  const DepartureStep({
    required this.item,
    required this.parts,
    this.skipped = false,
    this.photo,
  });

  DepartureStep.pending(this.item)
    : parts = [
        for (final name in item.parts.isEmpty ? [item.name] : item.parts)
          Part(name),
      ],
      skipped = false,
      photo = null;

  factory DepartureStep.fromJson(Map<String, Object?> json) => DepartureStep(
    item: ChecklistItem.fromJson(json['item']! as Map<String, Object?>),
    parts: [
      for (final part in json['parts']! as List<Object?>)
        Part.fromJson(part! as Map<String, Object?>),
    ],
    skipped: json['skipped']! as bool,
    photo: json['photo'] as String?,
  );

  final ChecklistItem item;
  final List<Part> parts;
  final bool skipped;
  final String? photo;

  Outcome get outcome {
    if (parts.every((part) => part.confirmedAt != null)) return Outcome.done;
    return skipped ? Outcome.skipped : Outcome.pending;
  }

  List<Part> get confirmed => [
    for (final part in parts)
      if (part.confirmedAt != null) part,
  ];

  List<Part> get missing => [
    for (final part in parts)
      if (part.confirmedAt == null) part,
  ];

  Map<String, Object?> toJson() => {
    'item': item.toJson(),
    'parts': [for (final part in parts) part.toJson()],
    'skipped': skipped,
    'photo': photo,
  };
}

class Departure {
  const Departure({
    required this.checklistId,
    required this.startedAt,
    required this.steps,
    this.finishedAt,
  });

  Departure.start(Checklist checklist, this.startedAt)
    : checklistId = checklist.id,
      steps = [for (final item in checklist.items) DepartureStep.pending(item)],
      finishedAt = null;

  factory Departure.fromJson(Map<String, Object?> json) {
    final finishedAt = json['finishedAt'] as int?;
    return Departure(
      checklistId: json['checklistId']! as int,
      startedAt: DateTime.fromMillisecondsSinceEpoch(json['startedAt']! as int),
      finishedAt: finishedAt == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(finishedAt),
      steps: [
        for (final step in json['steps']! as List<Object?>)
          DepartureStep.fromJson(step! as Map<String, Object?>),
      ],
    );
  }

  final int checklistId;
  final DateTime startedAt;
  final DateTime? finishedAt;
  final List<DepartureStep> steps;

  DateTime get lastTouchedAt => [
    startedAt,
    ?finishedAt,
    for (final step in steps)
      for (final part in step.parts) ?part.confirmedAt,
  ].reduce((a, b) => a.isAfter(b) ? a : b);

  int get nextPending =>
      steps.indexWhere((step) => step.outcome == Outcome.pending);

  Departure confirm(int index, int part, DateTime at) {
    final step = steps[index];
    if (step.parts[part].confirmedAt != null) return this;
    return _replace(
      index,
      DepartureStep(
        item: step.item,
        parts: [...step.parts]..[part] = Part(step.parts[part].name, at),
        photo: step.photo,
      ),
      at,
    );
  }

  Departure skip(int index, DateTime at) {
    final step = steps[index];
    if (step.outcome == Outcome.done) return this;
    return _replace(
      index,
      DepartureStep(
        item: step.item,
        parts: step.parts,
        skipped: true,
        photo: step.photo,
      ),
      at,
    );
  }

  Departure attachPhoto(int index, String photo) {
    final step = steps[index];
    return Departure(
      checklistId: checklistId,
      startedAt: startedAt,
      finishedAt: finishedAt,
      steps: [...steps]
        ..[index] = DepartureStep(
          item: step.item,
          parts: step.parts,
          skipped: step.skipped,
          photo: photo,
        ),
    );
  }

  Departure _replace(int index, DepartureStep step, DateTime at) {
    final next = [...steps]..[index] = step;
    final open = next.any((step) => step.outcome == Outcome.pending);
    return Departure(
      checklistId: checklistId,
      startedAt: startedAt,
      finishedAt: open ? null : at,
      steps: next,
    );
  }

  Map<String, Object?> toJson() => {
    'checklistId': checklistId,
    'startedAt': startedAt.millisecondsSinceEpoch,
    'finishedAt': finishedAt?.millisecondsSinceEpoch,
    'steps': [for (final step in steps) step.toJson()],
  };
}
