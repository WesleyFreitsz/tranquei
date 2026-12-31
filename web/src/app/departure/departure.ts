import type { Checklist, ChecklistItem } from '../checklist/checklist';

export type Outcome = 'pending' | 'done' | 'skipped';

export interface Part {
  readonly name: string;
  readonly confirmedAt: Date | null;
}

export interface DepartureStep {
  readonly item: ChecklistItem;
  readonly parts: readonly Part[];
  readonly skipped: boolean;
  readonly photo: string | null;
}

export interface Departure {
  readonly startedAt: Date;
  readonly finishedAt: Date | null;
  readonly steps: readonly DepartureStep[];
}

export function startDeparture(checklist: Checklist, startedAt: Date): Departure {
  return {
    startedAt,
    finishedAt: null,
    steps: checklist.items.map((item) => ({
      item,
      parts: (item.parts.length ? item.parts : [item.name]).map((name) => ({
        name,
        confirmedAt: null,
      })),
      skipped: false,
      photo: null,
    })),
  };
}

export const confirmedParts = (step: DepartureStep) =>
  step.parts.filter((part) => part.confirmedAt);
export const missingParts = (step: DepartureStep) => step.parts.filter((part) => !part.confirmedAt);

export function outcomeOf(step: DepartureStep): Outcome {
  if (!missingParts(step).length) return 'done';
  return step.skipped ? 'skipped' : 'pending';
}

export function latest(dates: readonly (Date | null)[]): Date {
  return new Date(Math.max(...dates.map((date) => date?.getTime() ?? -Infinity)));
}

export function lastTouchedAt({ startedAt, finishedAt, steps }: Departure): Date {
  const parts = steps.flatMap((step) => step.parts.map((part) => part.confirmedAt));
  return latest([startedAt, finishedAt, ...parts]);
}

export function nextPending(departure: Departure): number {
  return departure.steps.findIndex((step) => outcomeOf(step) === 'pending');
}

export function confirmPart(
  departure: Departure,
  index: number,
  part: number,
  at: Date,
): Departure {
  const step = departure.steps[index];
  if (step.parts[part].confirmedAt) return departure;
  const parts = step.parts.with(part, { ...step.parts[part], confirmedAt: at });
  return replaceStep(departure, index, { ...step, parts, skipped: false }, at);
}

export function skipStep(departure: Departure, index: number, at: Date): Departure {
  const step = departure.steps[index];
  if (outcomeOf(step) === 'done') return departure;
  return replaceStep(departure, index, { ...step, skipped: true }, at);
}

export function attachPhoto(departure: Departure, index: number, photo: string): Departure {
  const steps = departure.steps.with(index, { ...departure.steps[index], photo });
  return { ...departure, steps };
}

function replaceStep(
  departure: Departure,
  index: number,
  step: DepartureStep,
  at: Date,
): Departure {
  const next = { ...departure, steps: departure.steps.with(index, step) };
  return { ...next, finishedAt: nextPending(next) < 0 ? at : null };
}
