import { Component, computed, input } from '@angular/core';
import { Cat } from '../shared/cat';
import type { HouseState, Shot } from './house-state';

const CAMERA: Record<Shot, string> = {
  front: 'none',
  window: 'translate(150px, -20px) scale(1.75)',
  cats: 'translate(170px, -30px) scale(2)',
  pocket: 'translate(-290px, -150px) scale(2.05)',
  key: 'translate(-130px, -110px) scale(2.2)',
  street: 'translate(-110px, 74px) scale(0.42)',
  answer: 'translate(0, -8px) scale(1.12)',
};
const SASH_TRAVEL = 46;

@Component({
  selector: 'app-house-drawing',
  imports: [Cat],
  templateUrl: './house-drawing.html',
  styleUrl: './house-drawing.css',
  host: { 'aria-hidden': 'true' },
})
export class HouseDrawing {
  readonly state = input.required<HouseState>();

  protected readonly camera = computed(() => CAMERA[this.state().shot]);
  protected readonly night = computed(() => ['street', 'answer'].includes(this.state().shot));
  protected readonly sash = computed(
    () => `translateY(${-SASH_TRAVEL * (1 - this.state().window)}px)`,
  );
  protected readonly door = computed(() =>
    this.state().shot === 'key' || this.state().lock ? 'none' : 'scaleX(0.84) skewY(-3deg)',
  );
  protected readonly keyTurn = computed(() => `rotate(${this.state().lock * 180}deg)`);
  protected readonly cats = computed(() =>
    this.state().cats.map((inside, index) => ({
      inside,
      transform: inside
        ? `translate(${-122 + index * 42}px, 15px) scale(0.34)`
        : `translate(${-138 + index * 58}px, 5px) scale(0.46)`,
    })),
  );
  protected readonly lamps = computed(() => {
    const { lit } = this.state();
    return [
      { on: lit.window, x: -85, y: -42, spill: 74 },
      { on: lit.cats, x: -85, y: 14, spill: 66 },
      { on: lit.key, x: 55, y: -38, spill: 82 },
      { on: lit.pocket, x: 146, y: -16, spill: 82 },
    ];
  });
}
