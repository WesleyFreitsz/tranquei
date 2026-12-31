import { Outing } from './outing';

function confirmStep(outing: Outing): void {
  outing.step()?.parts.forEach((_, part) => outing.confirm(part));
  outing.advance();
}

describe('saída', () => {
  it('na resposta só acende o que foi conferido, e o pulado fica como ficou', () => {
    const outing = new Outing();
    outing.start();
    outing.skip();
    outing.confirm(0);
    expect(outing.house().cats).toEqual([true, false]);
    expect(outing.house().lit.cats).toBe(false);
    confirmStep(outing);
    confirmStep(outing);
    confirmStep(outing);
    expect(outing.screen()).toBe('finished');

    outing.leave();
    expect(outing.house().shot).toBe('street');
    expect(Object.values(outing.house().lit)).toEqual([false, false, false, false]);

    outing.ask();
    expect(outing.house().lit).toEqual({ window: false, cats: true, pocket: true, key: true });
    expect(outing.house().window).toBe(0);
    expect(outing.answer()?.headline).toBe('Ficou sem conferir: Janela da sala.');
  });

  it('parar no meio não perde o que já foi feito, e voltar para casa guarda o registro', () => {
    const outing = new Outing();
    outing.start();
    confirmStep(outing);
    outing.stop();
    outing.start();
    expect(outing.index()).toBe(1);
    outing.skip();
    outing.skip();
    outing.skip();
    outing.leave();
    outing.ask();
    outing.closeAnswer();
    expect(outing.house().window).toBe(0);
    outing.ask();
    expect(outing.house().window).toBe(1);
  });
});
