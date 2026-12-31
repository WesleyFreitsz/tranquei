import {
  afterNextRender,
  Component,
  DestroyRef,
  effect,
  ElementRef,
  inject,
  input,
  signal,
  viewChild,
} from '@angular/core';
import { HouseDrawing } from './house-drawing';
import type { HouseState } from './house-state';
import type { HouseScene } from './scene';

@Component({
  selector: 'app-house',
  imports: [HouseDrawing],
  template: `
    <app-house-drawing [state]="state()" />
    <canvas #canvas></canvas>
  `,
  styleUrl: './house.css',
  host: { 'aria-hidden': 'true', '[class.ready]': '!!scene()' },
})
export class House {
  readonly state = input.required<HouseState>();
  protected readonly scene = signal<HouseScene | undefined>(undefined);

  private readonly host = inject<ElementRef<HTMLElement>>(ElementRef).nativeElement;
  private readonly canvas = viewChild.required<ElementRef<HTMLCanvasElement>>('canvas');
  private readonly closed = new AbortController();

  constructor() {
    inject(DestroyRef).onDestroy(() => this.closed.abort());
    effect(() => this.scene()?.show(this.state()));
    afterNextRender(() => {
      const context = this.canvas().nativeElement.getContext('webgl2', { antialias: true });
      if (context) this.build(context).catch(() => this.scene.set(undefined));
    });
  }

  private async build(context: WebGL2RenderingContext): Promise<void> {
    const [{ createHouseScene }] = await Promise.all([
      import('./scene'),
      document.fonts.load("700 104px 'Sansita'"),
    ]);
    const closed = this.closed.signal;
    if (closed.aborted) return;

    const canvas = this.canvas().nativeElement;
    const still = matchMedia('(prefers-reduced-motion: reduce)').matches;
    const scene = createHouseScene(canvas, context, still);
    const frame = () => {
      const free = this.host.querySelector('app-house-drawing');
      if (!free) return;
      const [outer, inner] = [this.host.getBoundingClientRect(), free.getBoundingClientRect()];
      scene.frame({
        width: Math.round(outer.width),
        height: Math.round(outer.height),
        top: inner.top - outer.top,
        right: outer.right - inner.right,
        bottom: outer.bottom - inner.bottom,
        left: inner.left - outer.left,
      });
    };
    const resizing = new ResizeObserver(frame);
    const watching = new IntersectionObserver(([entry]) => scene.run(entry.isIntersecting));
    closed.addEventListener('abort', () => {
      resizing.disconnect();
      watching.disconnect();
      scene.dispose();
    });
    scene.show(this.state());
    frame();
    resizing.observe(this.host);
    watching.observe(this.host);

    const options = { signal: closed, passive: true };
    addEventListener(
      'pointermove',
      ({ clientX, pointerType }) => {
        if (pointerType === 'mouse') scene.lean(clientX / innerWidth - 0.5);
      },
      options,
    );
    canvas.addEventListener('webglcontextlost', () => this.scene.set(undefined), options);
    this.scene.set(scene);
  }
}
