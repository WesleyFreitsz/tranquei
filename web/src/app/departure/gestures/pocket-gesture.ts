import { Component, computed, ElementRef, inject, input, output, signal } from '@angular/core';
import type { Part } from '../departure';

interface Drag {
  readonly index: number;
  readonly fromX: number;
  readonly fromY: number;
  readonly x: number;
  readonly y: number;
}

const TRAY_Y = 58;
const COLUMN = 104;
const REACHES_POCKET = 88;

@Component({
  selector: 'app-pocket-gesture',
  templateUrl: './pocket-gesture.html',
  styleUrl: './gesture.css',
  host: {
    '(pointerdown)': 'grab($event)',
    '(pointermove)': 'move($event)',
    '(pointerup)': 'drop()',
    '(pointercancel)': 'drop()',
  },
})
export class PocketGesture {
  readonly things = input.required<readonly Part[]>();
  readonly kept = output<number>();

  protected readonly drag = signal<Drag | null>(null);
  protected readonly spots = computed(() =>
    this.things().map(({ name, confirmedAt }, index) => {
      const held = this.drag()?.index === index ? this.drag() : null;
      const home = 168 + (index - 1) * COLUMN;
      const transform = confirmedAt
        ? `translate(${168 + (index - 1) * 62}px, 212px) scale(0.86)`
        : `translate(${home + (held?.x ?? 0)}px, ${TRAY_Y + (held?.y ?? 0)}px)`;
      return { name, home, transform, kept: !!confirmedAt, held: !!held };
    }),
  );
  private readonly host = inject<ElementRef<HTMLElement>>(ElementRef).nativeElement;

  protected grab(event: PointerEvent): void {
    const target = event.target as Element;
    const index = Number(target.closest('[data-thing]')?.getAttribute('data-thing') ?? -1);
    if (index < 0 || this.things()[index].confirmedAt) return;
    this.host.setPointerCapture(event.pointerId);
    this.drag.set({ index, fromX: event.clientX, fromY: event.clientY, x: 0, y: 0 });
  }

  protected move({ clientX, clientY }: PointerEvent): void {
    const scale = this.host.querySelector('svg')?.getScreenCTM()?.a ?? 1;
    this.drag.update(
      (drag) =>
        drag && {
          ...drag,
          x: (clientX - drag.fromX) / scale,
          y: (clientY - drag.fromY) / scale,
        },
    );
  }

  protected drop(): void {
    const drag = this.drag();
    this.drag.set(null);
    if (!drag || drag.y < REACHES_POCKET) return;
    navigator.vibrate?.(20);
    this.kept.emit(drag.index);
  }
}
