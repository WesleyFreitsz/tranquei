import type { Gesture } from '../checklist/checklist';
import { type Departure, outcomeOf } from '../departure/departure';

export type Shot = 'front' | Gesture | 'street' | 'answer';

export interface HouseState {
  readonly shot: Shot;
  readonly window: number;
  readonly lock: number;
  readonly cats: readonly boolean[];
  readonly pocket: readonly boolean[];
  readonly lit: Readonly<Record<Gesture, boolean>>;
}

export function houseStateOf(departure: Departure | null, shot: Shot, pull: number): HouseState {
  const stepOf = (gesture: Gesture) =>
    departure?.steps.find((step) => step.item.gesture === gesture);
  const done = (gesture: Gesture) => {
    const step = stepOf(gesture);
    return !!step && outcomeOf(step) === 'done';
  };
  const confirmed = (gesture: Gesture, count: number) =>
    Array.from({ length: count }, (_, index) => !!stepOf(gesture)?.parts[index]?.confirmedAt);
  const progress = (gesture: Gesture) => (done(gesture) ? 1 : shot === gesture ? pull : 0);
  const remembered = (gesture: Gesture) => shot !== 'street' && done(gesture);
  return {
    shot,
    window: progress('window'),
    lock: progress('key'),
    cats: confirmed('cats', 2),
    pocket: confirmed('pocket', 3),
    lit: {
      window: remembered('window'),
      cats: remembered('cats'),
      pocket: remembered('pocket'),
      key: remembered('key'),
    },
  };
}
