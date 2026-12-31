import { computed, Injectable, signal } from '@angular/core';
import { WORK } from './checklist/checklist';
import {
  confirmPart,
  type Departure,
  nextPending,
  outcomeOf,
  skipStep,
  startDeparture,
} from './departure/departure';
import { answerDoubt } from './doubt/doubt-answer';
import { houseStateOf, type Shot } from './house/house-state';

export type Screen = 'home' | 'check' | 'finished' | 'doubt';

@Injectable({ providedIn: 'root' })
export class Outing {
  readonly screen = signal<Screen>('home');
  readonly index = signal(0);
  readonly pull = signal(0);
  readonly departure = signal<Departure | null>(null);
  readonly previous = signal<Departure | null>(null);
  readonly leftAt = signal<Date | null>(null);
  private readonly askedAt = signal(new Date());

  readonly step = computed(() => this.departure()?.steps[this.index()]);
  readonly answer = computed(() => {
    const record = this.departure() ?? this.previous();
    return record && answerDoubt(record, { now: this.askedAt(), lastExit: this.leftAt() });
  });
  readonly house = computed(() => {
    const asking = this.screen() === 'doubt';
    const shown = asking ? (this.departure() ?? this.previous()) : this.departure();
    return houseStateOf(shown, this.shot(), this.pull());
  });
  private readonly shot = computed<Shot>(() => {
    const [screen, step] = [this.screen(), this.step()];
    if (screen === 'doubt') return 'answer';
    if (this.leftAt()) return 'street';
    return screen === 'check' && step ? step.item.gesture : 'front';
  });

  start(): void {
    const unfinished = this.departure();
    this.departure.set(unfinished ?? startDeparture(WORK, new Date()));
    this.advance();
  }

  check(index: number): void {
    this.pull.set(0);
    this.index.set(index);
    this.screen.set('check');
  }

  confirm(part: number): void {
    this.departure.update((now) => now && confirmPart(now, this.index(), part, new Date()));
  }

  skip(): void {
    this.departure.update((now) => now && skipStep(now, this.index(), new Date()));
    this.advance();
  }

  advance(): void {
    const departure = this.departure();
    const next = departure ? nextPending(departure) : -1;
    if (next < 0) this.screen.set('finished');
    else this.check(next);
  }

  stop(): void {
    this.screen.set('home');
  }

  leave(): void {
    this.leftAt.set(new Date());
    this.screen.set('home');
  }

  ask(): void {
    this.askedAt.set(new Date());
    this.screen.set('doubt');
  }

  closeAnswer(): void {
    if (this.leftAt()) {
      this.previous.set(this.departure());
      this.departure.set(null);
      this.leftAt.set(null);
    }
    this.screen.set('home');
  }

  isDone(index: number): boolean {
    const step = this.departure()?.steps[index];
    return !!step && outcomeOf(step) === 'done';
  }
}
