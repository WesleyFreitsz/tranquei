import '../checklist/checklist.dart';
import '../departure/departure.dart';
import '../departure/departure_reminder.dart';
import '../shared/wording.dart';

const _overnight = Duration(hours: 6);

class AnswerLine {
  const AnswerLine({
    required this.title,
    required this.detail,
    required this.outcome,
    this.photo,
  });

  final String title;
  final String detail;
  final Outcome outcome;
  final String? photo;
}

class DoubtAnswer {
  const DoubtAnswer({required this.headline, required this.lines, this.note});

  final String headline;
  final String? note;
  final List<AnswerLine> lines;
}

DoubtAnswer answerDoubt(
  Departure last, {
  required DateTime now,
  required Set<String> photos,
  DateTime? lastExit,
}) {
  final (headline, note) = _headline(last, now, lastExit);
  final ordered = [
    for (final done in [false, true])
      for (final critical in [true, false])
        for (final step in last.steps)
          if ((step.outcome == Outcome.done) == done &&
              step.item.critical == critical)
            step,
  ];
  return DoubtAnswer(
    headline: headline,
    note: note,
    lines: [
      for (final step in ordered)
        AnswerLine(
          title: step.item.name,
          detail: _detail(step, now, photos),
          outcome: step.outcome,
          photo: photos.contains(step.photo) ? step.photo : null,
        ),
    ],
  );
}

(String, String?) _headline(Departure last, DateTime now, DateTime? lastExit) {
  final recordedAt = last.lastTouchedAt;
  final recorded = whenItWas(recordedAt, now);
  if (lastExit != null && lastExit.difference(recordedAt) > departureWindow) {
    return (
      'Você saiu ${whenItWas(lastExit, now)} sem conferir.',
      'O último registro é de antes: $recorded.',
    );
  }
  if (!sameDay(recordedAt, now) && now.difference(recordedAt) > _overnight) {
    return (
      'Hoje você ainda não conferiu.',
      'O último registro é de $recorded.',
    );
  }
  final open = [
    for (final step in last.steps)
      if (step.outcome != Outcome.done) step.item.name,
  ];
  if (open.isEmpty) return ('Você conferiu tudo $recorded.', null);
  return (
    'Ficou sem conferir: ${joinNames(open)}.',
    open.length == last.steps.length
        ? null
        : 'O resto você conferiu $recorded.',
  );
}

String _detail(DepartureStep step, DateTime now, Set<String> photos) {
  if (step.confirmed.isEmpty) {
    return step.outcome == Outcome.skipped
        ? 'Você pulou. Não dá para dizer como ficou.'
        : 'Você não chegou a conferir.';
  }
  final at = whenItWas(
    step.confirmed
        .map((part) => part.confirmedAt!)
        .reduce((a, b) => a.isAfter(b) ? a : b),
    now,
  );
  final names = joinNames([for (final part in step.confirmed) part.name]);
  if (step.outcome != Outcome.done) {
    final missing = joinNames([for (final part in step.missing) part.name]);
    final verb = step.missing.length == 1 ? 'ficou' : 'ficaram';
    return 'Você confirmou $names $at. $missing $verb sem conferir.';
  }
  final named = step.item.parts.isEmpty ? '' : ': $names';
  final sentence = switch (step.item.gesture) {
    Gesture.key => 'Você girou a chave $at.',
    Gesture.window => 'Você puxou até fechar $at.',
    Gesture.pocket => 'Você guardou no bolso $at$named.',
    Gesture.cats => 'Você contou $at$named.',
  };
  final photoGone = step.photo != null && !photos.contains(step.photo);
  return photoGone ? '$sentence A foto já foi apagada.' : sentence;
}
