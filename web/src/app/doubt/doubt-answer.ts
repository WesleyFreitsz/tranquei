import type { ChecklistItem, Gesture } from '../checklist/checklist';
import {
  confirmedParts,
  type Departure,
  type DepartureStep,
  lastTouchedAt,
  latest,
  missingParts,
  type Outcome,
  outcomeOf,
} from '../departure/departure';
import { joinNames, sameDay, whenItWas } from '../shared/wording';

const HOUR = 60 * 60 * 1000;
const DEPARTURE_WINDOW = HOUR;
const OVERNIGHT = 6 * HOUR;

export interface AnswerLine {
  readonly item: ChecklistItem;
  readonly detail: string;
  readonly outcome: Outcome;
  readonly photo: string | null;
}

export interface DoubtAnswer {
  readonly headline: string;
  readonly note: string | null;
  readonly lines: readonly AnswerLine[];
}

interface Moment {
  readonly now: Date;
  readonly photos?: ReadonlySet<string>;
  readonly lastExit?: Date | null;
}

const NO_PHOTOS: ReadonlySet<string> = new Set();

export function answerDoubt(last: Departure, moment: Moment): DoubtAnswer {
  const { now, photos = NO_PHOTOS, lastExit = null } = moment;
  const rank = (step: DepartureStep) =>
    (outcomeOf(step) === 'done' ? 2 : 0) + (step.item.critical ? 0 : 1);
  return {
    ...headlineOf(last, now, lastExit),
    lines: last.steps
      .toSorted((a, b) => rank(a) - rank(b))
      .map((step) => ({
        item: step.item,
        detail: detailOf(step, now, photos),
        outcome: outcomeOf(step),
        photo: step.photo && photos.has(step.photo) ? step.photo : null,
      })),
  };
}

function headlineOf(last: Departure, now: Date, lastExit: Date | null) {
  const recordedAt = lastTouchedAt(last);
  const recorded = whenItWas(recordedAt, now);
  if (lastExit && lastExit.getTime() - recordedAt.getTime() > DEPARTURE_WINDOW) {
    return {
      headline: `Você saiu ${whenItWas(lastExit, now)} sem conferir.`,
      note: `O último registro é de antes: ${recorded}.`,
    };
  }
  if (!sameDay(recordedAt, now) && now.getTime() - recordedAt.getTime() > OVERNIGHT) {
    return {
      headline: 'Hoje você ainda não conferiu.',
      note: `O último registro é de ${recorded}.`,
    };
  }
  const open = last.steps.filter((step) => outcomeOf(step) !== 'done');
  if (!open.length) return { headline: `Você conferiu tudo ${recorded}.`, note: null };
  return {
    headline: `Ficou sem conferir: ${joinNames(open.map((step) => step.item.name))}.`,
    note: open.length === last.steps.length ? null : `O resto você conferiu ${recorded}.`,
  };
}

function detailOf(step: DepartureStep, now: Date, photos: ReadonlySet<string>): string {
  const outcome = outcomeOf(step);
  const confirmed = confirmedParts(step);
  if (!confirmed.length) {
    return outcome === 'skipped'
      ? 'Você pulou. Não dá para dizer como ficou.'
      : 'Você não chegou a conferir.';
  }
  const at = whenItWas(latest(confirmed.map((part) => part.confirmedAt)), now);
  const names = joinNames(confirmed.map((part) => part.name));
  if (outcome !== 'done') {
    const missing = missingParts(step).map((part) => part.name);
    const verb = missing.length === 1 ? 'ficou' : 'ficaram';
    return `Você confirmou ${names} ${at}. ${joinNames(missing)} ${verb} sem conferir.`;
  }
  const named = step.item.parts.length ? `: ${names}` : '';
  const sentences: Record<Gesture, string> = {
    key: `Você girou a chave ${at}.`,
    window: `Você puxou até fechar ${at}.`,
    pocket: `Você guardou no bolso ${at}${named}.`,
    cats: `Você contou ${at}${named}.`,
  };
  const photoGone = step.photo && !photos.has(step.photo);
  return sentences[step.item.gesture] + (photoGone ? ' A foto já foi apagada.' : '');
}
