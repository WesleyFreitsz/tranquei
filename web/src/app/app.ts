import {
  afterRenderEffect,
  Component,
  computed,
  ElementRef,
  inject,
  viewChild,
} from '@angular/core';
import { DeparturePage } from './departure/departure-page';
import { FinishedPage } from './departure/finished-page';
import { DoubtPage } from './doubt/doubt-page';
import { HomePage } from './home/home-page';
import { House } from './house/house';
import { LINKS } from './links';
import { Outing } from './outing';
import { Materials } from './shared/materials';

@Component({
  selector: 'app-root',
  imports: [DeparturePage, DoubtPage, FinishedPage, HomePage, House, Materials],
  templateUrl: './app.html',
  styleUrl: './app.css',
})
export class App {
  protected readonly outing = inject(Outing);
  protected readonly links = LINKS;
  protected readonly sure = computed(
    () => this.outing.screen() === 'doubt' && this.outing.house().lit.key,
  );
  protected readonly caption = computed(() => {
    const { screen, leftAt, previous, answer } = this.outing;
    switch (screen()) {
      case 'check':
        return 'O que você faz no celular acontece na casa. Conferiu, a luz acende.';
      case 'finished':
        return 'Casa conferida. Agora é sair.';
      case 'doubt':
        if (!answer()) return 'Sem conferência não há resposta.';
        return answer()?.lines.every((line) => line.outcome === 'done')
          ? 'Está aceso tudo o que você conferiu antes de sair.'
          : 'Aceso é o que você conferiu. O que você pulou ficou no escuro.';
      default:
        if (leftAt()) return 'Já na rua, bate a dúvida. O celular lembra por você.';
        return previous()
          ? 'Faça de novo e pule alguma coisa: ela não acende na resposta.'
          : 'A memória não grava o que é automático. Confira com um gesto para cada coisa: comece pela chave.';
    }
  });
  private readonly phone = viewChild.required<ElementRef<HTMLElement>>('phone');

  constructor() {
    let shown = this.outing.screen();
    afterRenderEffect(() => {
      const screen = this.outing.screen();
      if (screen === shown) return;
      shown = screen;
      this.phone().nativeElement.querySelector('h2')?.focus({ preventScroll: true });
    });
  }
}
