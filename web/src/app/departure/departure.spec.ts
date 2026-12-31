import { WORK } from '../checklist/checklist';
import {
  confirmedParts,
  confirmPart,
  type Departure,
  outcomeOf,
  skipStep,
  startDeparture,
} from './departure';
import { MARKET, monday } from './fixtures';

const outcomes = (departure: Departure) => departure.steps.map(outcomeOf);

describe('conferência', () => {
  it('passo com vários itens só fica feito quando todos são confirmados', () => {
    let departure = startDeparture(WORK, monday(8));
    departure = confirmPart(departure, 1, 0, monday(8, 1));
    expect(outcomes(departure)[1]).toBe('pending');
    departure = confirmPart(departure, 1, 1, monday(8, 2));
    expect(outcomes(departure)[1]).toBe('done');
  });

  it('item pulado fica pulado e nunca vira feito', () => {
    let departure = startDeparture(MARKET, monday(8));
    departure = confirmPart(departure, 0, 0, monday(8, 1));
    departure = skipStep(departure, 0, monday(8, 2));
    expect(outcomes(departure)[0]).toBe('skipped');
    expect(confirmedParts(departure.steps[0]).map((part) => part.name)).toEqual(['Chave']);
    departure = confirmPart(departure, 1, 0, monday(8, 3));
    expect(departure.finishedAt).toEqual(monday(8, 3));
    expect(outcomes(departure)[0]).toBe('skipped');
  });

  it('pular não desfaz o que já foi feito', () => {
    let departure = confirmPart(startDeparture(MARKET, monday(8)), 1, 0, monday(8, 1));
    departure = skipStep(departure, 1, monday(8, 2));
    expect(outcomes(departure)[1]).toBe('done');
  });

  it('dá para voltar a um item pulado e conferir', () => {
    let departure = skipStep(startDeparture(MARKET, monday(8)), 0, monday(8, 1));
    departure = skipStep(departure, 1, monday(8, 1));
    expect(departure.finishedAt).toEqual(monday(8, 1));
    departure = confirmPart(departure, 1, 0, monday(8, 4));
    expect(outcomes(departure)[1]).toBe('done');
    expect(departure.finishedAt).toEqual(monday(8, 4));
  });

  it('confirmar de novo mantém o primeiro horário', () => {
    let departure = confirmPart(startDeparture(MARKET, monday(8)), 1, 0, monday(8, 1));
    departure = confirmPart(departure, 1, 0, monday(9));
    expect(departure.steps[1].parts[0].confirmedAt).toEqual(monday(8, 1));
  });
});
