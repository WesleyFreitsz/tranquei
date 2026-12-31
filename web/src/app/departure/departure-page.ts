import { Component, computed, DestroyRef, inject, linkedSignal, signal } from '@angular/core';
import type { Gesture } from '../checklist/checklist';
import { Outing } from '../outing';
import { HoldButton } from '../shared/hold-button';
import { whenItWas } from '../shared/wording';
import { latest, outcomeOf } from './departure';
import { CatsGesture } from './gestures/cats-gesture';
import { KeyGesture } from './gestures/key-gesture';
import { PocketGesture } from './gestures/pocket-gesture';
import { WindowGesture } from './gestures/window-gesture';

const LOOK_AT_THE_HOUSE_MS = 1300;

const INSTRUCTIONS: Record<Gesture, string> = {
  key: 'Gire a chave até o trinco entrar.',
  window: 'Puxe a janela para baixo.',
  pocket: 'Arraste cada coisa para o bolso.',
  cats: 'Toque em cada um que você viu dentro de casa.',
};

@Component({
  selector: 'app-departure-page',
  imports: [CatsGesture, HoldButton, KeyGesture, PocketGesture, WindowGesture],
  templateUrl: './departure-page.html',
  styleUrl: './departure-page.css',
})
export class DeparturePage {
  protected readonly outing = inject(Outing);
  protected readonly busy = signal(false);
  protected readonly sureToSkip = linkedSignal({
    source: this.outing.index,
    computation: () => false,
  });
  protected readonly view = computed(() => {
    const [departure, step, index] = [
      this.outing.departure(),
      this.outing.step(),
      this.outing.index(),
    ];
    if (!departure || !step) return null;
    const missing = step.parts.findIndex((part) => !part.confirmedAt);
    const next = missing < 0 ? null : step.parts[missing].name;
    const now = new Date();
    const recorded = latest(step.parts.map((part) => part.confirmedAt));
    return {
      item: step.item,
      parts: step.parts,
      place: [`${index + 1} de ${departure.steps.length}`, step.item.room]
        .filter(Boolean)
        .join(', '),
      done: outcomeOf(step) === 'done',
      missing,
      recorded: next ? '' : `Gravado ${whenItWas(recorded, now)}.`,
      holdLabel: next && step.parts.length > 1 ? `Segure: ${next}` : 'Ou segure aqui',
      holdHint: next ? `Confirmar ${next}` : `${step.item.name}, conferido`,
    };
  });
  protected readonly instruction = computed(() => {
    const view = this.view();
    if (!view) return '';
    if (view.done) return view.recorded;
    if (this.sureToSkip()) return 'Este é importante. Se pular, fica como pulado.';
    return INSTRUCTIONS[view.item.gesture];
  });
  private timer: ReturnType<typeof setTimeout> | undefined;

  constructor() {
    inject(DestroyRef).onDestroy(() => clearTimeout(this.timer));
  }

  protected confirm(part: number): void {
    if (this.busy() || part < 0) return;
    this.outing.confirm(part);
    if (!this.view()?.done) return;
    this.busy.set(true);
    this.timer = setTimeout(() => {
      this.busy.set(false);
      this.outing.advance();
    }, LOOK_AT_THE_HOUSE_MS);
  }

  protected skip(): void {
    if (this.busy()) return;
    if (this.view()?.item.critical && !this.sureToSkip()) this.sureToSkip.set(true);
    else this.outing.skip();
  }
}
