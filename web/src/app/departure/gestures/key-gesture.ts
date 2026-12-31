import { Component, computed, ElementRef, input, output, signal, viewChild } from '@angular/core';
import { turnKey } from './turn';

const LOCKED_AT = 0.9;

@Component({
  selector: 'app-key-gesture',
  templateUrl: './key-gesture.html',
  styleUrl: './gesture.css',
  host: {
    '(pointerdown)': 'grab($event)',
    '(pointermove)': 'move($event)',
    '(pointerup)': 'release()',
    '(pointercancel)': 'release()',
  },
})
export class KeyGesture {
  readonly done = input.required<boolean>();
  readonly moved = output<number>();
  readonly finished = output();

  protected readonly held = signal(false);
  protected readonly turn = computed(() => (this.done() ? 1 : this.dragged()));
  protected readonly angle = computed(() => this.turn() * 180);
  protected readonly bolt = computed(
    () => Math.min(1, Math.max(0, (this.turn() - 0.45) / 0.5)) * 36,
  );
  private readonly dragged = signal(0);
  private readonly rim = viewChild.required<ElementRef<SVGElement>>('rim');
  private grip = 0;

  protected grab(event: PointerEvent): void {
    if (this.done()) return;
    (event.currentTarget as Element).setPointerCapture(event.pointerId);
    this.grip = this.angleOf(event);
    this.held.set(true);
  }

  protected move(event: PointerEvent): void {
    if (!this.held()) return;
    const angle = this.angleOf(event);
    this.dragged.update((turn) => turnKey(turn, this.grip, angle));
    this.grip = angle;
    this.moved.emit(this.dragged());
    if (this.dragged() < LOCKED_AT) return;
    this.held.set(false);
    navigator.vibrate?.(30);
    this.finished.emit();
  }

  protected release(): void {
    if (!this.held()) return;
    this.held.set(false);
    this.dragged.set(0);
    this.moved.emit(0);
  }

  private angleOf({ clientX, clientY }: PointerEvent): number {
    const box = this.rim().nativeElement.getBoundingClientRect();
    return Math.atan2(clientY - box.top - box.height / 2, clientX - box.left - box.width / 2);
  }
}
