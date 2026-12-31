import { WORK } from '../checklist/checklist';
import {
  attachPhoto,
  confirmPart,
  type Departure,
  skipStep,
  startDeparture,
} from '../departure/departure';
import { MARKET, monday } from '../departure/fixtures';
import { answerDoubt } from './doubt-answer';

function complete(): Departure {
  const gestures = [
    [0, 0, 10],
    [1, 0, 11],
    [1, 1, 11],
    [2, 0, 11],
    [2, 1, 11],
    [2, 2, 11],
    [3, 0, 12],
  ];
  const departure = gestures.reduce(
    (next, [step, part, minute]) => confirmPart(next, step, part, monday(8, minute)),
    startDeparture(WORK, monday(8, 10)),
  );
  return attachPhoto(departure, 0, '1.jpg');
}

describe('resposta da dúvida', () => {
  it('tudo conferido: diz a hora de cada gesto', () => {
    const answer = answerDoubt(complete(), { now: monday(8, 40), photos: new Set(['1.jpg']) });
    expect(answer.headline).toBe('Você conferiu tudo às 08h12.');
    expect(answer.note).toBeNull();
    expect(answer.lines.map((line) => line.detail)).toEqual([
      'Você puxou até fechar às 08h10.',
      'Você contou às 08h11: Mia e Tom.',
      'Você girou a chave às 08h12.',
      'Você guardou no bolso às 08h11: Chave, Carteira e Documento.',
    ]);
    expect(answer.lines[0].photo).toBe('1.jpg');
  });

  it('foto apagada não aparece e a resposta avisa', () => {
    const [line] = answerDoubt(complete(), { now: monday(9) }).lines;
    expect(line.photo).toBeNull();
    expect(line.detail).toMatch(/A foto já foi apagada\.$/);
  });

  it('item pulado vem primeiro e nunca aparece como feito', () => {
    let last = confirmPart(startDeparture(WORK, monday(8)), 0, 0, monday(8, 1));
    last = confirmPart(last, 1, 0, monday(8, 2));
    last = skipStep(last, 1, monday(8, 2));
    last = skipStep(last, 2, monday(8, 2));
    last = confirmPart(last, 3, 0, monday(8, 3));
    const answer = answerDoubt(last, { now: monday(8, 30) });
    expect(answer.headline).toBe('Ficou sem conferir: Gatos e No bolso.');
    expect(answer.note).toBe('O resto você conferiu às 08h03.');
    expect(answer.lines.map((line) => line.outcome)).toEqual([
      'skipped',
      'skipped',
      'done',
      'done',
    ]);
    expect(answer.lines[0].detail).toBe('Você confirmou Mia às 08h02. Tom ficou sem conferir.');
    expect(answer.lines[1].detail).toBe('Você pulou. Não dá para dizer como ficou.');
  });

  it('saiu no meio da conferência: o que faltou aparece como não feito', () => {
    const last = confirmPart(startDeparture(MARKET, monday(8)), 1, 0, monday(8, 1));
    const [line] = answerDoubt(last, { now: monday(8, 5) }).lines;
    expect(line.item.name).toBe('No bolso');
    expect(line.detail).toBe('Você não chegou a conferir.');
  });

  it('registro de ontem não responde pela saída de hoje', () => {
    const answer = answerDoubt(complete(), { now: new Date(2026, 11, 22, 8, 30) });
    expect(answer.headline).toBe('Hoje você ainda não conferiu.');
    expect(answer.note).toBe('O último registro é de ontem, às 08h12.');
    expect(answer.lines[2].detail).toBe('Você girou a chave ontem, às 08h12.');
  });

  it('quem saiu perto da meia-noite ainda recebe a resposta', () => {
    let last = skipStep(startDeparture(MARKET, monday(23, 50)), 0, monday(23, 50));
    last = confirmPart(last, 1, 0, monday(23, 51));
    const answer = answerDoubt(last, { now: new Date(2026, 11, 22, 0, 20) });
    expect(answer.headline).toBe('Ficou sem conferir: No bolso.');
    expect(answer.note).toBe('O resto você conferiu ontem, às 23h51.');
  });

  it('saída detectada depois do registro derruba o "conferiu tudo"', () => {
    const answer = answerDoubt(complete(), { now: monday(13, 30), lastExit: monday(13, 2) });
    expect(answer.headline).toBe('Você saiu às 13h02 sem conferir.');
    expect(answer.note).toBe('O último registro é de antes: às 08h12.');
  });
});
