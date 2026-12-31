import { Component, computed, inject } from '@angular/core';
import { Outing } from '../outing';
import { whenItWas } from '../shared/wording';
import { outcomeOf } from './departure';

@Component({
  selector: 'app-finished-page',
  template: `
    <h2 tabindex="-1">Pode ir.</h2>
    @if (skipped().length) {
      <p>Ficou gravado o que você conferiu. O que você pulou está como pulado:</p>
      <ul>
        @for (item of skipped(); track item.index) {
          <li>
            <strong>{{ item.name }}</strong>
            <button
              type="button"
              class="plate"
              [attr.aria-label]="'Conferir agora ' + item.name"
              (click)="outing.check(item.index)"
            >
              Conferir agora
            </button>
          </li>
        }
      </ul>
    } @else {
      <p>Tudo gravado {{ recorded() }}. Se bater a dúvida na rua, toque em “Tô na dúvida”.</p>
    }
    <button type="button" class="plate enamel leave" (click)="outing.leave()">Sair de casa</button>
  `,
  styleUrl: './finished-page.css',
})
export class FinishedPage {
  protected readonly outing = inject(Outing);
  protected readonly recorded = computed(() => {
    const at = this.outing.departure()?.finishedAt;
    return at ? whenItWas(at, new Date()) : '';
  });
  protected readonly skipped = computed(() =>
    (this.outing.departure()?.steps ?? [])
      .map((step, index) => ({ index, name: step.item.name, outcome: outcomeOf(step) }))
      .filter(({ outcome }) => outcome === 'skipped'),
  );
}
