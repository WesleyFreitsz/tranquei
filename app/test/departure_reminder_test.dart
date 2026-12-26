import 'package:flutter_test/flutter_test.dart';
import 'package:tranquei/checklist/checklist.dart';
import 'package:tranquei/departure/departure.dart';
import 'package:tranquei/departure/departure_reminder.dart';

import 'fixtures.dart';

Departure _finishedAt(DateTime at) => Departure.start(
  const Checklist(id: 9, name: 'Curta', items: [door]),
  at,
).confirm(0, 0, at);

void main() {
  group('lista do dia', () {
    test('o dia da semana marcado vem antes da lista sem dia', () {
      expect(checklistForDay([market, work], DateTime.monday), work);
      expect(checklistForDay([market, work], DateTime.sunday), market);
    });

    test('sem lista para o dia não há sugestão', () {
      expect(checklistForDay([work], DateTime.sunday), isNull);
    });
  });

  group('ao se afastar de casa', () {
    test('sem conferência, avisa os itens críticos da lista do dia', () {
      expect(missingOnExit(exitAt: monday(8, 20), checklists: [work]), [
        'Janela da sala',
        'Gatos',
        'Porta da frente',
      ]);
    });

    test('conferência feita há menos de uma hora dispensa o aviso', () {
      expect(
        missingOnExit(
          exitAt: monday(8, 20),
          checklists: [work],
          last: _finishedAt(monday(8, 12)),
        ),
        isEmpty,
      );
    });

    test('conferência antiga não vale para a saída de agora', () {
      expect(
        missingOnExit(
          exitAt: monday(20),
          checklists: [work],
          last: _finishedAt(monday(8, 12)),
        ),
        isNotEmpty,
      );
    });

    test('uma conferência vale para uma saída só', () {
      expect(
        missingOnExit(
          exitAt: monday(8, 50),
          previousExit: monday(8, 14),
          checklists: [work],
          last: _finishedAt(monday(8, 12)),
        ),
        isNotEmpty,
      );
    });

    test('conferência pela metade avisa só o que ficou em aberto', () {
      final last = Departure.start(work, monday(8, 10))
          .confirm(0, 0, monday(8, 11))
          .confirm(1, 0, monday(8, 11))
          .skip(2, monday(8, 12));
      expect(
        missingOnExit(exitAt: monday(8, 15), checklists: [work], last: last),
        ['Tom', 'Porta da frente'],
      );
    });

    test('oscilação do sinal logo depois da saída não avisa de novo', () {
      expect(
        missingOnExit(
          exitAt: monday(8, 20),
          previousExit: monday(8, 14),
          checklists: [work],
        ),
        isEmpty,
      );
    });

    test('dia sem lista não gera aviso', () {
      expect(
        missingOnExit(exitAt: DateTime(2026, 12, 20, 9), checklists: [work]),
        isEmpty,
      );
    });
  });

  group('por horário', () {
    test('agenda só os dias marcados e só o que ainda vai acontecer', () {
      final reminders = upcomingReminders(
        now: monday(9),
        checklists: [work, market],
        days: 7,
      );
      expect(reminders.map((reminder) => reminder.at.weekday), [2, 3, 4, 5]);
      expect(reminders.first.at, DateTime(2026, 12, 22, 8, 15));
    });

    test('quem acabou de conferir não recebe o aviso de hoje', () {
      final reminders = upcomingReminders(
        now: monday(8, 5),
        checklists: [work],
        last: _finishedAt(monday(8)),
        days: 2,
      );
      expect(reminders.single.at, DateTime(2026, 12, 22, 8, 15));
    });

    test('lista sem dia marcado vale todo dia', () {
      final reminders = upcomingReminders(
        now: monday(7),
        checklists: [
          const Checklist(id: 3, name: 'Rua', items: [door], leaveAt: 480),
        ],
        days: 7,
      );
      expect(reminders, hasLength(7));
    });
  });
}
