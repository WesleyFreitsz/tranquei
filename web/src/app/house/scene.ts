import {
  NeutralToneMapping,
  PCFShadowMap,
  PerspectiveCamera,
  PMREMGenerator,
  Scene,
  Vector3,
  WebGLRenderer,
} from 'three';
import type { Gesture } from '../checklist/checklist';
import { buildHouse, SILL, SOFA, THINGS } from './house-model';
import type { HouseState, Shot } from './house-state';
import { disposeOf } from './parts';
import { blend, frameCamera, type Framing, type View, VIEWS } from './shots';
import { buildStreet } from './street';

interface Motion {
  value: number;
  target: number;
}

const LAMPS: readonly Gesture[] = ['window', 'cats', 'pocket', 'key'];
const EMPTY_HOUSE_GLOW = 0.5;
const DOOR_AJAR = 0.55;
const MOVE_SECONDS = 1.15;
const RETURN_SECONDS = 2.2;
const WALK_SECONDS = 4;
const SECONDS: Partial<Record<Shot, number>> = { street: WALK_SECONDS, answer: RETURN_SECONDS };
const JUMP_SECONDS = 0.8;
const FIRST_LAMP = 1.3;
const LAMP_GAP = 0.42;
const SLOW_FRAME_MS = 24;
const MIN_PIXEL_RATIO = 0.75;

const settle = (share: number) => 1 - (1 - share) ** 4;
const stroll = (share: number) => 0.5 - Math.cos(share * Math.PI) / 2;
const window01 = (value: number, from: number, to: number) =>
  Math.min(1, Math.max(0, (value - from) / (to - from)));

export function createHouseScene(
  canvas: HTMLCanvasElement,
  context: WebGL2RenderingContext,
  still: boolean,
) {
  const renderer = new WebGLRenderer({ canvas, context, antialias: true });
  renderer.toneMapping = NeutralToneMapping;
  renderer.shadowMap.enabled = true;
  renderer.shadowMap.type = PCFShadowMap;
  renderer.shadowMap.autoUpdate = false;

  const street = buildStreet();
  const house = buildHouse();
  const { scene } = street;
  const generator = new PMREMGenerator(renderer);
  const reflections = generator.fromScene(new Scene().add(street.sky), 0, 0.1, 300);
  generator.dispose();
  scene.environment = reflections.texture;
  scene.add(street.sky, house.group);
  const camera = new PerspectiveCamera(27, 1, 0.3, 260);

  const motion = (value = 0): Motion => ({ value, target: value });
  const sash = motion();
  const lock = motion();
  const swing = motion(DOOR_AJAR);
  const night = motion();
  const sway = motion();
  const cats = SILL.map(() => motion());
  const things = THINGS.map(() => motion());
  const lamps = LAMPS.map((gesture) => ({
    ...motion(gesture === 'cats' ? EMPTY_HOUSE_GLOW : 0),
    wait: 0,
  }));
  const walk = { from: VIEWS.front, to: VIEWS.front, share: 1, seconds: MOVE_SECONDS };
  const tail = { value: 0, speed: 0 };

  let state: HouseState | undefined;
  let framing: Framing = { width: 1, height: 1, top: 0, right: 0, bottom: 0, left: 0 };
  let active = false;
  let frameId = 0;
  let previous = 0;
  let sharpness = 1;
  let frameCost = 16;
  let measured = 0;

  const pixelRatio = () => Math.min(devicePixelRatio, 1.75) * sharpness;
  const walking = () => walk.to === VIEWS.street;
  const viewNow = (): View => {
    return blend(walk.from, walk.to, walking() ? stroll(walk.share) : settle(walk.share));
  };

  function show(next: HouseState): void {
    const first = !state;
    if (next.shot !== state?.shot) {
      Object.assign(walk, {
        from: viewNow(),
        to: VIEWS[next.shot],
        share: 0,
        seconds: SECONDS[next.shot] ?? MOVE_SECONDS,
      });
    }
    const outside = next.shot === 'street' || next.shot === 'answer';
    LAMPS.forEach((gesture, index) => {
      const lamp = lamps[index];
      const idle = gesture === 'cats' && !outside ? EMPTY_HOUSE_GLOW : 0;
      lamp.target = next.lit[gesture] ? 1 : idle;
      lamp.wait =
        next.shot === 'answer' && state?.shot !== 'answer' ? FIRST_LAMP + index * LAMP_GAP : 0;
    });
    state = next;
    sash.target = next.window;
    lock.target = next.lock;
    swing.target = next.shot === 'key' || next.lock ? 0 : DOOR_AJAR;
    night.target = outside ? 1 : 0;
    cats.forEach((cat, index) => (cat.target = Number(next.cats[index])));
    things.forEach((thing, index) => (thing.target = Number(next.pocket[index])));
    if (still || first) finish();
    wake();
  }

  function finish(): void {
    for (const item of [sash, lock, swing, night, ...cats, ...things, ...lamps]) {
      item.value = item.target;
    }
    walk.share = 1;
    renderer.shadowMap.needsUpdate = true;
  }

  function follow(item: Motion, rate: number, seconds: number): boolean {
    const gap = item.target - item.value;
    if (Math.abs(gap) < 0.0015) {
      item.value = item.target;
      return false;
    }
    item.value += gap * (1 - Math.exp(-rate * seconds));
    return true;
  }

  function step(item: Motion, seconds: number): boolean {
    if (item.value === item.target) return false;
    const way = Math.sign(item.target - item.value);
    item.value = Math.min(1, Math.max(0, item.value + (way * seconds) / JUMP_SECONDS));
    return true;
  }

  function advance(seconds: number): boolean {
    const objects = [
      follow(sash, 16, seconds),
      follow(lock, 16, seconds),
      follow(swing, 5, seconds),
      ...[...cats, ...things].map((item) => step(item, seconds)),
    ].includes(true);
    if (objects) renderer.shadowMap.needsUpdate = true;

    let moving = objects;
    for (const lamp of lamps) {
      lamp.wait -= seconds;
      moving = lamp.wait > 0 || follow(lamp, 5, seconds) || moving;
    }
    moving = follow(night, 1.3, seconds) || moving;
    moving = follow(sway, 5, seconds) || moving;
    if (walk.share < 1) {
      walk.share = Math.min(1, walk.share + seconds / walk.seconds);
      moving = true;
    }
    tail.speed += (-60 * tail.value - 5 * tail.speed) * seconds;
    tail.value += tail.speed * seconds;
    return moving || Math.abs(tail.speed) + Math.abs(tail.value) > 0.01;
  }

  function placeCats(): void {
    house.cats.forEach(({ group, tail: end, eyes }, index) => {
      const jump = cats[index].value;
      const flight = window01(jump, 0.18, 0.82);
      group.position.lerpVectors(SILL[index], SOFA[index], flight);
      group.position.y += Math.sin(flight * Math.PI) * 0.42;
      const crouch = Math.sin(window01(jump, 0, 0.2) * Math.PI);
      const landing = Math.sin(window01(jump, 0.8, 1) * Math.PI);
      group.scale.set(1, 1 - 0.18 * (crouch + landing), 1);
      group.rotation.y = Math.PI * (window01(jump, 0.05, 0.25) + window01(jump, 0.78, 1));
      end.rotation.y = tail.value * (index ? -1 : 1);
      eyes.scale.y = 1 - 0.8 * window01(jump, 0.9, 1);
    });
  }

  const pocketSpot = new Vector3();
  function placeThings(): void {
    house.things.forEach((thing, index) => {
      const taken = things[index].value;
      const ease = taken * taken * (3 - 2 * taken);
      pocketSpot.copy(camera.position).lerp(THINGS[index], 0.35);
      pocketSpot.y -= 0.75;
      thing.position.lerpVectors(THINGS[index], pocketSpot, ease);
      thing.position.y += Math.sin(ease * Math.PI) * 0.4;
      thing.rotation.set(-0.3 + ease * 0.5, ease * 2.4, index === 0 ? 0.5 : 0);
      thing.visible = taken < 1;
    });
  }

  function draw(): void {
    street.darken(night.value);
    scene.environmentIntensity = 0.4 - 0.28 * night.value;
    house.pullSash(sash.value);
    house.door.rotation.y = swing.value;
    house.key.rotation.z = -lock.value * Math.PI;
    house.key.visible = state?.shot === 'key';
    house.tag.rotation.z = lock.value * Math.PI;
    house.bolt.position.x = 0.865 + 0.13 * window01(lock.value, 0.45, 0.95);
    house.hall.color.set('#ffc069').multiplyScalar(1 - 0.94 * night.value);
    placeCats();
    LAMPS.forEach((gesture, index) => {
      const { light, bulb, halo, strength } = house.lamps[gesture];
      const level = lamps[index].value;
      light.intensity = strength * level * (1 + 0.5 * night.value);
      bulb.emissiveIntensity = level * 1.5;
      halo.opacity = level * (0.55 + 0.4 * night.value);
    });
    const strides = walking() ? Math.sin(walk.share * Math.PI) : 0;
    const bob = Math.sin(walk.share * Math.PI * 14) * 0.035 * strides;
    frameCamera(camera, framing, viewNow(), sway.value, bob);
    placeThings();
    renderer.render(scene, camera);
  }

  function tick(now: number): void {
    const elapsed = previous ? now - previous : 16;
    previous = now;
    const busy = advance(Math.min(elapsed, 50) / 1000);
    draw();
    frameCost += (Math.min(elapsed, 80) - frameCost) * 0.08;
    if (++measured > 30 && frameCost > SLOW_FRAME_MS && pixelRatio() > MIN_PIXEL_RATIO) {
      sharpness *= 0.82;
      measured = 0;
      frameCost = 16;
      resize();
    }
    frameId = busy && active ? requestAnimationFrame(tick) : 0;
    if (!frameId) previous = 0;
  }

  function wake(): void {
    if (still) draw();
    else if (active && !frameId) frameId = requestAnimationFrame(tick);
  }

  function resize(): void {
    renderer.setPixelRatio(pixelRatio());
    renderer.setSize(framing.width, framing.height, false);
  }

  const flick = setInterval(() => {
    if (still || !active || state?.shot === 'street') return;
    tail.speed += 3.4;
    wake();
  }, 4600);

  return {
    show,
    frame(next: Framing) {
      framing = next;
      resize();
      renderer.shadowMap.needsUpdate = true;
      draw();
    },
    lean(share: number) {
      if (still) return;
      sway.target = share * 0.07;
      wake();
    },
    run(next: boolean) {
      active = next;
      if (active) wake();
      else {
        cancelAnimationFrame(frameId);
        frameId = previous = 0;
      }
    },
    dispose() {
      clearInterval(flick);
      cancelAnimationFrame(frameId);
      disposeOf(scene);
      reflections.dispose();
      renderer.dispose();
    },
  };
}

export type HouseScene = ReturnType<typeof createHouseScene>;
