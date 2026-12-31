import { Component, computed, ElementRef, inject, input, output, signal } from '@angular/core';

const TRAVEL = 118;
const SHUT_AT = 0.94;

@Component({
  selector: 'app-window-gesture',
  templateUrl: './window-gesture.html',
  styleUrl: './gesture.css',
  host: {
    style: '--nudge: translateY(12px)',
    '(pointerdown)': 'grab($event)',
    '(pointermove)': 'move($event)',
    '(pointerup)': 'release()',
    '(pointercancel)': 'release()',
  },
})
export class WindowGesture {
  readonly done = input.required<boolean>();
  readonly moved = output<number>();
  readonly finished = output();

  protected readonly held = signal(false);
  protected readonly drop = computed(() => (this.done() ? 1 : this.dragged()) * TRAVEL);
  private readonly dragged = signal(0);
  private readonly host = inject<ElementRef<HTMLElement>>(ElementRef).nativeElement;
  private start = 0;

  protected grab(event: PointerEvent): void {
    if (this.done()) return;
    this.host.setPointerCapture(event.pointerId);
    this.start = event.clientY;
    this.held.set(true);
  }

  protected move({ clientY }: PointerEvent): void {
    if (!this.held()) return;
    const scale = this.host.querySelector('svg')?.getScreenCTM()?.a ?? 1;
    const pulled = (clientY - this.start) / (TRAVEL * scale * 0.92);
    this.dragged.set(Math.min(1, Math.max(-0.04, pulled)));
    this.moved.emit(this.dragged());
    if (this.dragged() < SHUT_AT) return;
    this.held.set(false);
    navigator.vibrate?.(20);
    this.finished.emit();
  }

  protected release(): void {
    if (!this.held()) return;
    this.held.set(false);
    this.dragged.set(0);
    this.moved.emit(0);
  }
}
