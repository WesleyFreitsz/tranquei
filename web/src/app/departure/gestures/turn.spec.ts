import { turnKey } from './turn';

describe('giro da chave', () => {
  it('meia-volta tranca, mesmo passando pelo ponto em que o ângulo troca de sinal', () => {
    const degrees = [120, 160, -160, -120, -80, -60];
    const turn = degrees
      .slice(1)
      .reduce(
        (now, degree, index) =>
          turnKey(now, (degrees[index] * Math.PI) / 180, (degree * Math.PI) / 180),
        0,
      );
    expect(turn).toBeCloseTo(1);
  });

  it('não gira para trás', () => {
    expect(turnKey(0, 1, 0)).toBe(-0.05);
  });
});
