import 'package:flutter_test/flutter_test.dart';
import 'package:tranquei/departure/departure.dart';
import 'package:tranquei/doubt/doubt_answer.dart';

import 'fixtures.dart';

Departure _complete() => Departure.start(work, monday(8, 10))
    .confirm(0, 0, monday(8, 10))
    .attachPhoto(0, '1.jpg')
    .confirm(1, 0, monday(8, 11))
    .confirm(1, 1, monday(8, 11))
    .confirm(2, 0, monday(8, 11))
    .confirm(2, 1, monday(8, 11))
    .confirm(2, 2, monday(8, 11))
    .confirm(3, 0, monday(8, 12));

void main() {
  test('tudo conferido: diz a hora de cada gesto', () {
    final answer = answerDoubt(
      _complete(),
      now: monday(8, 40),
      photos: {'1.jpg'},
    );
    expect(answer.headline, 'Você conferiu tudo às 08h12.');
    expect(answer.note, isNull);
    expect(answer.lines.map((line) => line.detail), [
      'Você puxou até fechar às 08h10.',
      'Você contou às 08h11: Mia e Tom.',
      'Você girou a chave às 08h12.',
      'Você guardou no bolso às 08h11: Chave, Carteira e Documento.',
    ]);
    expect(answer.lines.first.photo, '1.jpg');
  });

  test('foto apagada não aparece e a resposta avisa', () {
    final answer = answerDoubt(_complete(), now: monday(9), photos: {});
    expect(answer.lines.first.photo, isNull);
    expect(answer.lines.first.detail, endsWith('A foto já foi apagada.'));
  });

  test('item pulado vem primeiro e nunca aparece como feito', () {
    final last = Departure.start(work, monday(8))
        .confirm(0, 0, monday(8, 1))
        .confirm(1, 0, monday(8, 2))
        .skip(1, monday(8, 2))
        .skip(2, monday(8, 2))
        .confirm(3, 0, monday(8, 3));
    final answer = answerDoubt(last, now: monday(8, 30), photos: {});
    expect(answer.headline, 'Ficou sem conferir: Gatos e No bolso.');
    expect(answer.note, 'O resto você conferiu às 08h03.');
    expect(answer.lines.map((line) => line.outcome), [
      Outcome.skipped,
      Outcome.skipped,
      Outcome.done,
      Outcome.done,
    ]);
    expect(
      answer.lines[0].detail,
      'Você confirmou Mia às 08h02. Tom ficou sem conferir.',
    );
    expect(answer.lines[1].detail, 'Você pulou. Não dá para dizer como ficou.');
  });

  test('saiu no meio da conferência: o que faltou aparece como não feito', () {
    final last = Departure.start(market, monday(8)).confirm(1, 0, monday(8, 1));
    final answer = answerDoubt(last, now: monday(8, 5), photos: {});
    expect(answer.lines.first.title, 'No bolso');
    expect(answer.lines.first.detail, 'Você não chegou a conferir.');
  });

  test('registro de ontem não responde pela saída de hoje', () {
    final answer = answerDoubt(
      _complete(),
      now: DateTime(2026, 12, 22, 8, 30),
      photos: {},
    );
    expect(answer.headline, 'Hoje você ainda não conferiu.');
    expect(answer.note, 'O último registro é de ontem, às 08h12.');
    expect(answer.lines[2].detail, 'Você girou a chave ontem, às 08h12.');
  });

  test('quem saiu perto da meia-noite ainda recebe a resposta', () {
    final last = Departure.start(
      market,
      monday(23, 50),
    ).skip(0, monday(23, 50)).confirm(1, 0, monday(23, 51));
    final answer = answerDoubt(
      last,
      now: DateTime(2026, 12, 22, 0, 20),
      photos: {},
    );
    expect(answer.headline, 'Ficou sem conferir: No bolso.');
    expect(answer.note, 'O resto você conferiu ontem, às 23h51.');
  });

  test('saída detectada depois do registro derruba o "conferiu tudo"', () {
    final answer = answerDoubt(
      _complete(),
      now: monday(13, 30),
      photos: {},
      lastExit: monday(13, 2),
    );
    expect(answer.headline, 'Você saiu às 13h02 sem conferir.');
    expect(answer.note, 'O último registro é de antes: às 08h12.');
  });
}
