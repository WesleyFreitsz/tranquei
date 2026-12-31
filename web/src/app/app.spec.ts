import { TestBed } from '@angular/core/testing';
import { App } from './app';

describe('prévia', () => {
  beforeEach(() => {
    vi.useFakeTimers();
    vi.spyOn(HTMLCanvasElement.prototype, 'getContext').mockReturnValue(null);
  });
  afterEach(() => vi.useRealTimers());

  it('dá para conferir, sair e ver a resposta só com o teclado', () => {
    const fixture = TestBed.createComponent(App);
    const page: HTMLElement = fixture.nativeElement;
    const press = (label: string) => {
      const button = [...page.querySelectorAll('button')].find((candidate) =>
        (candidate.getAttribute('aria-label') ?? candidate.textContent).includes(label),
      );
      if (!button) throw new Error(`Sem botão "${label}"`);
      button.click();
      vi.advanceTimersByTime(1500);
      fixture.detectChanges();
    };
    fixture.detectChanges();

    press('Trabalho');
    press('Confirmar Janela da sala');
    press('Pular Gatos');
    expect(page.textContent).toContain('Se pular, fica como pulado.');
    press('Pular mesmo Gatos');
    ['Chave', 'Carteira', 'Documento', 'Porta da frente'].forEach((name) =>
      press(`Confirmar ${name}`),
    );
    press('Sair de casa');
    press('Tô na dúvida');

    expect(page.querySelector('h1')?.textContent).toBe('Tranquei a porta.');
    expect(page.querySelector('app-doubt-page h2')?.textContent).toBe('Ficou sem conferir: Gatos.');
    const lines = [...page.querySelectorAll('app-doubt-page li')];
    expect(lines.map((line) => !!line.querySelector('.lit'))).toEqual([false, true, true, true]);
  });
});
