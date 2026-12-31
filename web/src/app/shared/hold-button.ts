import { Component, DestroyRef, inject, input, output, signal } from '@angular/core';

const HOLD_MS = 1000;

@Component({
  selector: 'app-hold-button',
  template: `
    <button
      type="button"
      class="plate"
      [class.holding]="holding()"
      [attr.aria-label]="hint()"
      [attr.aria-disabled]="disabled()"
      (pointerdown)="press()"
      (pointerup)="release()"
      (pointerleave)="release()"
      (pointercancel)="release()"
      (contextmenu)="$event.preventDefault()"
      (click)="activate($event)"
    >
      <span class="fill"></span>
      <span class="label">{{ label() }}</span>
    </button>
  `,
  styleUrl: './hold-button.css',
})
export class HoldButton {
  readonly label = input.required<string>();
  readonly hint = input.required<string>();
  readonly disabled = input(false);
  readonly held = output();

  protected readonly holding = signal(false);
  private timer: ReturnType<typeof setTimeout> | undefined;

  constructor() {
    inject(DestroyRef).onDestroy(() => clearTimeout(this.timer));
  }

  protected press(): void {
    if (this.disabled()) return;
    this.holding.set(true);
    this.timer = setTimeout(() => {
      this.release();
      this.held.emit();
    }, HOLD_MS);
  }

  protected release(): void {
    clearTimeout(this.timer);
    this.holding.set(false);
  }

  protected activate({ detail }: MouseEvent): void {
    const fromKeyboard = detail === 0;
    if (fromKeyboard && !this.disabled()) this.held.emit();
  }
}
