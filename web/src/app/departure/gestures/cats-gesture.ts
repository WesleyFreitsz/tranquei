import { Component, input, output } from '@angular/core';
import { Cat } from '../../shared/cat';
import type { Part } from '../departure';

@Component({
  selector: 'app-cats-gesture',
  imports: [Cat],
  template: `
    <svg class="sofa" viewBox="0 0 336 330" aria-hidden="true">
      <path d="M44 262H58V304H44ZM278 262H292V304H278Z" fill="url(#wood)" />
      <rect
        x="24"
        y="104"
        width="288"
        height="160"
        rx="26"
        fill="url(#enamel)"
        filter="url(#lift)"
      />
      <path d="M168 112V214" stroke="#0f2c48" stroke-width="3" opacity="0.6" />
      <rect
        x="30"
        y="206"
        width="138"
        height="66"
        rx="14"
        fill="url(#enamel)"
        filter="url(#lift-low)"
      />
      <rect
        x="168"
        y="206"
        width="138"
        height="66"
        rx="14"
        fill="url(#enamel)"
        filter="url(#lift-low)"
      />
      <rect x="4" y="164" width="38" height="116" rx="16" fill="url(#enamel)" filter="url(#lift)" />
      <rect
        x="294"
        y="164"
        width="38"
        height="116"
        rx="16"
        fill="url(#enamel)"
        filter="url(#lift)"
      />
      <path
        d="M46 262H152M184 262H290"
        stroke="#ffffff"
        stroke-width="1.4"
        stroke-dasharray="5 4"
        opacity="0.4"
      />
    </svg>
    <div class="seats">
      @for (cat of cats(); track cat.name; let index = $index) {
        <button
          type="button"
          [class.seen]="cat.confirmedAt"
          [attr.aria-pressed]="!!cat.confirmedAt"
          [attr.aria-label]="cat.name + ' está dentro de casa'"
          (click)="seen.emit(index)"
        >
          <svg app-cat aria-hidden="true" [index]="index" [calm]="!!cat.confirmedAt"></svg>
          <span>{{ cat.name }}</span>
        </button>
      }
    </div>
  `,
  styleUrl: './cats-gesture.css',
})
export class CatsGesture {
  readonly cats = input.required<readonly Part[]>();
  readonly seen = output<number>();
}
