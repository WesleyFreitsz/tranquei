import 'package:flutter_test/flutter_test.dart';
import 'package:tranquei/departure/departure.dart';

import 'fixtures.dart';

void main() {
  test('passo com vários itens só fica feito quando todos são confirmados', () {
    var departure = Departure.start(work, monday(8));
    departure = departure.confirm(1, 0, monday(8, 1));
    expect(departure.steps[1].outcome, Outcome.pending);
    departure = departure.confirm(1, 1, monday(8, 2));
    expect(departure.steps[1].outcome, Outcome.done);
  });

  test('item pulado fica pulado e nunca vira feito', () {
    var departure = Departure.start(market, monday(8));
    departure = departure.confirm(0, 0, monday(8, 1)).skip(0, monday(8, 2));
    expect(departure.steps[0].outcome, Outcome.skipped);
    expect(departure.steps[0].confirmed.single.name, 'Chave');
    departure = departure.confirm(1, 0, monday(8, 3));
    expect(departure.finishedAt, monday(8, 3));
    expect(departure.steps[0].outcome, Outcome.skipped);
  });

  test('pular não desfaz o que já foi feito', () {
    final departure = Departure.start(
      market,
      monday(8),
    ).confirm(1, 0, monday(8, 1)).skip(1, monday(8, 2));
    expect(departure.steps[1].outcome, Outcome.done);
  });

  test('dá para voltar a um item pulado e conferir', () {
    var departure = Departure.start(
      market,
      monday(8),
    ).skip(0, monday(8, 1)).skip(1, monday(8, 1));
    expect(departure.finishedAt, monday(8, 1));
    departure = departure.confirm(1, 0, monday(8, 4));
    expect(departure.steps[1].outcome, Outcome.done);
    expect(departure.finishedAt, monday(8, 4));
  });

  test('confirmar de novo mantém o primeiro horário', () {
    final departure = Departure.start(
      market,
      monday(8),
    ).confirm(1, 0, monday(8, 1)).confirm(1, 0, monday(9));
    expect(departure.steps[1].parts.single.confirmedAt, monday(8, 1));
  });

  test('o registro sobrevive à ida e volta do banco', () {
    final departure = Departure.start(work, monday(8))
        .confirm(0, 0, monday(8, 1))
        .attachPhoto(0, '1.jpg')
        .confirm(1, 0, monday(8, 2))
        .skip(1, monday(8, 3));
    final restored = Departure.fromJson(departure.toJson());
    expect(restored.toJson(), departure.toJson());
    expect(restored.steps[1].outcome, Outcome.skipped);
  });
}
