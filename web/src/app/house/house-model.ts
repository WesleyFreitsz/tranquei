import {
  AdditiveBlending,
  BackSide,
  BoxGeometry,
  CylinderGeometry,
  ExtrudeGeometry,
  Group,
  LatheGeometry,
  Mesh,
  MeshBasicMaterial,
  type MeshStandardMaterial,
  Path,
  PlaneGeometry,
  PointLight,
  Shape,
  SphereGeometry,
  Sprite,
  SpriteMaterial,
  TorusGeometry,
  Vector2,
  Vector3,
} from 'three';
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js';
import type { Gesture } from '../checklist/checklist';
import { buildCat, type Cat, COATS } from './cat';
import { add, brass, enamel, paint } from './parts';
import { buildRoof } from './roof';
import { glow, identityCard, plaque, plaster, wood } from './textures';

const FLOOR = 0.3;
const WALL = 3.05;
const WINDOW = { x: -1.45, width: 2.2, bottom: 1, top: 2.7 };
const DOOR = { left: 0.5, width: 1, top: 2.42 };
const BENCH = { x: 2.42, z: 0.33, top: 0.82 };
const SASH_TRAVEL = 0.8;

export const SILL = [new Vector3(-1.95, 1.03, -0.36), new Vector3(-0.98, 1.03, -0.36)];
export const SOFA = [new Vector3(-2.12, 0.86, -1.7), new Vector3(-1.32, 0.86, -1.7)];

export interface Lamp {
  readonly light: PointLight;
  readonly bulb: MeshStandardMaterial;
  readonly halo: SpriteMaterial;
  readonly strength: number;
}

export interface House {
  readonly group: Group;
  readonly door: Group;
  readonly key: Group;
  readonly tag: Group;
  readonly bolt: Mesh;
  readonly cats: readonly Cat[];
  readonly things: readonly Group[];
  readonly lamps: Readonly<Record<Gesture, Lamp>>;
  readonly hall: MeshBasicMaterial;
  pullSash(closed: number): void;
}

const timber = (seed: number, width = 1, height = 1) => {
  const map = wood('#81573a', '#38200f', seed);
  map.repeat.set(width, height);
  return paint('#ffffff', { map, roughness: 0.55 });
};

function walls(house: Group): void {
  const front = new Shape();
  front.moveTo(-3.2, 0);
  front.lineTo(3.2, 0);
  front.lineTo(3.2, WALL);
  front.lineTo(-3.2, WALL);
  front.closePath();
  const hole = (left: number, bottom: number, right: number, top: number) => {
    const path = new Path();
    path.moveTo(left, bottom);
    path.lineTo(left, top);
    path.lineTo(right, top);
    path.lineTo(right, bottom);
    path.closePath();
    front.holes.push(path);
  };
  const half = WINDOW.width / 2;
  hole(WINDOW.x - half, WINDOW.bottom, WINDOW.x + half, WINDOW.top);
  hole(DOOR.left - 0.06, FLOOR, DOOR.left + DOOR.width + 0.06, DOOR.top);

  const lime = plaster();
  lime.repeat.set(0.5, 0.5);
  const skin = paint('#f3f0ea', { map: lime, roughness: 0.92 });
  add(house, new ExtrudeGeometry(front, { depth: 0.2, bevelEnabled: false }), skin, [0, 0, -0.2]);
  for (const side of [-1, 1]) {
    add(house, new BoxGeometry(0.2, WALL, 4), skin, [side * 3.1, WALL / 2, -2.2]);
    add(house, new BoxGeometry(0.03, 0.62, 4.22), enamel(), [side * 3.2, 0.31, -2.1]);
  }
  add(house, new BoxGeometry(6.4, WALL, 0.2), skin, [0, WALL / 2, -4.1]);

  const band = enamel();
  add(house, new BoxGeometry(3.64, 0.62, 0.03), band, [-1.4, 0.31, 0.005]);
  add(house, new BoxGeometry(1.6, 0.62, 0.03), band, [2.42, 0.31, 0.005]);
  add(house, new BoxGeometry(7.5, 0.1, 5.3), paint('#e9ecee'), [0, WALL + 0.03, -2.1]);
  add(house, new BoxGeometry(7.56, 0.17, 0.05), band, [0, WALL + 0.07, 0.56]);
  add(house, new BoxGeometry(0.05, 0.17, 5.32), band, [3.77, WALL + 0.07, -2.1]);

  const roof = buildRoof(7.7, 5.5, 1.55, true);
  roof.position.set(0, WALL + 0.12, -2.1);
  house.add(roof);
}

function livingRoom(house: Group): void {
  const wall = paint('#dcae72', { roughness: 0.95 });
  wall.side = BackSide;
  const floor = timber(8, 2, 2);
  floor.side = BackSide;
  const box = new BoxGeometry(3.2, WALL - FLOOR, 2.3);
  const room = add(house, box, [wall, wall, wall, floor, wall, wall], [-1.4, 1.675, -1.36]);
  room.castShadow = false;

  const cloth = paint('#2f6695', { roughness: 0.95 });
  const sofa = new Group();
  sofa.position.set(-1.7, FLOOR, -1.85);
  add(sofa, new RoundedBoxGeometry(2.3, 0.9, 0.34, 4, 0.13), cloth, [0, 0.78, -0.4]);
  for (const side of [-1, 1]) {
    add(sofa, new RoundedBoxGeometry(0.95, 0.26, 0.82, 4, 0.09), cloth, [side * 0.48, 0.44, 0]);
    add(sofa, new RoundedBoxGeometry(0.26, 0.62, 0.92, 4, 0.11), cloth, [side * 1.08, 0.46, 0]);
    add(sofa, new CylinderGeometry(0.03, 0.02, 0.2, 10), timber(3), [side * 0.98, 0.1, 0.3]);
  }
  add(sofa, new RoundedBoxGeometry(2, 0.22, 0.8, 3, 0.05), cloth, [0, 0.27, -0.02]);
  house.add(sofa);

  const picture = new Group();
  picture.position.set(-1.6, 2.16, -2.46);
  add(picture, new BoxGeometry(0.86, 0.56, 0.05), timber(5));
  add(picture, new PlaneGeometry(0.74, 0.44), paint('#7fa6c4'), [0, 0, 0.03]);
  add(picture, new SphereGeometry(0.09, 16, 12), paint('#ffd07a'), [0.17, 0.06, 0.03]).scale.z =
    0.1;
  const hill = new Shape();
  hill.moveTo(-0.37, -0.22);
  hill.quadraticCurveTo(-0.12, 0.2, 0.08, -0.06);
  hill.quadraticCurveTo(0.24, 0.08, 0.37, -0.22);
  add(
    picture,
    new ExtrudeGeometry(hill, { depth: 0.005, bevelEnabled: false }),
    paint('#4d6b52'),
    [0, 0, 0.032],
  );
  house.add(picture);

  const curtain = paint('#f1e3c6', { roughness: 1 });
  for (const side of [-1, 1]) {
    for (let fold = 0; fold < 4; fold++) {
      const x = WINDOW.x + side * (WINDOW.width / 2 - 0.02 - fold * 0.075);
      add(house, new CylinderGeometry(0.05, 0.06, 1.8, 10), curtain, [x, 1.84, -0.62]);
    }
  }
}

function slidingWindow(house: Group): (closed: number) => void {
  const { x, width, bottom, top } = WINDOW;
  const height = top - bottom;
  const frame = timber(21);
  const opening = new Group();
  opening.position.set(x, bottom, 0);
  for (const side of [-1, 1]) {
    add(opening, new BoxGeometry(0.13, height + 0.26, 0.3), frame, [
      side * (width / 2 + 0.03),
      height / 2,
      -0.06,
    ]);
    const shutter = new Group();
    shutter.position.set(side * (width / 2 + 0.34), height / 2, 0.05);
    const blue = enamel();
    for (const edge of [-1, 1]) {
      add(shutter, new BoxGeometry(0.06, height + 0.1, 0.06), blue, [edge * 0.21, 0, 0]);
      add(shutter, new BoxGeometry(0.46, 0.08, 0.06), blue, [0, edge * (height / 2 + 0.01), 0]);
    }
    for (let slat = 0; slat < 15; slat++) {
      const y = -height / 2 + 0.1 + slat * ((height - 0.2) / 14);
      add(shutter, new BoxGeometry(0.38, 0.085, 0.016), blue, [0, y, 0], [0.62, 0, 0]);
    }
    opening.add(shutter);
  }
  add(opening, new BoxGeometry(width + 0.32, 0.14, 0.32), frame, [0, height + 0.06, -0.06]);
  add(opening, new BoxGeometry(width + 0.4, 0.09, 0.52), timber(22), [0, -0.03, 0.02]);
  add(opening, new BoxGeometry(width, 0.05, 0.52), timber(23), [0, 0.005, -0.42]);

  const sash = (z: number, handle: boolean) => {
    const group = new Group();
    const tall = height / 2 + 0.03;
    const glass = paint('#cfe3f2', { roughness: 0.04, metalness: 0.1, opacity: 0.08 });
    add(group, new PlaneGeometry(width - 0.12, tall - 0.12), glass).castShadow = false;
    for (const side of [-1, 1]) {
      add(group, new BoxGeometry(0.085, tall, 0.06), frame, [side * (width / 2 - 0.08), 0, 0]);
      add(group, new BoxGeometry(width - 0.08, 0.085, 0.06), frame, [
        0,
        side * (tall / 2 - 0.04),
        0,
      ]);
    }
    add(group, new BoxGeometry(0.05, tall, 0.05), frame);
    if (handle) {
      const grip = new RoundedBoxGeometry(0.34, 0.05, 0.06, 3, 0.02);
      add(group, grip, brass(), [0, -tall / 2 + 0.045, 0.05]);
    }
    group.position.set(0, tall / 2, z);
    opening.add(group);
    return group;
  };
  sash(-0.13, false).position.y += height / 2 - 0.03;
  const lower = sash(-0.05, true);
  const shut = lower.position.y;
  house.add(opening);
  return (closed) => (lower.position.y = shut + SASH_TRAVEL * (1 - closed));
}

function keyBow(): Mesh {
  const bow = new Shape();
  bow.moveTo(-0.055, 0.03);
  bow.quadraticCurveTo(-0.055, 0.06, 0, 0.06);
  bow.quadraticCurveTo(0.055, 0.06, 0.055, 0.03);
  bow.lineTo(0.068, -0.15);
  bow.absarc(0, -0.15, 0.068, 0, -Math.PI, true);
  bow.closePath();
  const eye = new Path();
  eye.absarc(0, -0.155, 0.03, 0, Math.PI * 2);
  bow.holes.push(eye);
  const plate = new ExtrudeGeometry(bow, {
    depth: 0.018,
    bevelEnabled: true,
    bevelSize: 0.008,
    bevelThickness: 0.008,
    bevelSegments: 3,
    curveSegments: 20,
  });
  return new Mesh(plate, brass());
}

function keyTag(): Group {
  const tag = new Group();
  add(tag, new TorusGeometry(0.042, 0.007, 8, 24), brass(), [0, -0.035, 0]);
  add(tag, new RoundedBoxGeometry(0.1, 0.17, 0.018, 3, 0.008), enamel(), [0, -0.155, 0]);
  const cat = new Mesh(new SphereGeometry(0.024, 14, 10), paint('#ffffff'));
  cat.position.set(0, -0.15, 0.006);
  cat.scale.set(1, 1.2, 0.3);
  tag.add(cat);
  return tag;
}

function entrance(house: Group) {
  const frame = timber(31);
  const [left, right] = [DOOR.left - 0.06, DOOR.left + DOOR.width + 0.06];
  const middle = (left + right) / 2;
  for (const x of [left - 0.05, right + 0.05]) {
    add(house, new BoxGeometry(0.15, DOOR.top - FLOOR + 0.1, 0.3), frame, [x, 1.38, -0.06]);
  }
  add(house, new BoxGeometry(1.46, 0.16, 0.32), frame, [middle, DOOR.top + 0.06, -0.06]);

  const hall = new MeshBasicMaterial({ color: '#ffc069', side: BackSide });
  const passage = new BoxGeometry(1.3, 2.3, 1.6);
  add(house, passage, hall, [middle, FLOOR + 1.12, -1.02]).castShadow = false;

  const door = new Group();
  door.position.set(DOOR.left, FLOOR, -0.08);
  const [wide, tall] = [DOOR.width - 0.035, DOOR.top - FLOOR - 0.02];
  add(door, new BoxGeometry(wide, tall, 0.09), timber(33, 0.9, 1.2), [wide / 2, tall / 2, 0]);
  for (const [x, y, height] of [
    [0.27, 1.47, 0.98],
    [0.7, 1.68, 0.56],
    [0.27, 0.47, 0.68],
    [0.7, 0.38, 0.5],
  ]) {
    const panel = new BoxGeometry(0.32, height, 0.03);
    add(door, panel, timber(35, 0.4, 0.6), [x, y, 0.052]);
    const rim = new BoxGeometry(0.38, height + 0.06, 0.015);
    add(door, rim, paint('#4a2a15', { roughness: 0.7 }), [x, y, 0.045]);
  }
  const lock = new Group();
  lock.position.set(wide - 0.17, 1.03, 0.05);
  add(lock, new RoundedBoxGeometry(0.2, 0.5, 0.04, 4, 0.018), brass());
  add(
    lock,
    new CylinderGeometry(0.062, 0.066, 0.05, 28),
    brass(),
    [0, 0.06, 0.03],
    [Math.PI / 2, 0, 0],
  );
  add(
    lock,
    new CylinderGeometry(0.028, 0.028, 0.09, 16),
    brass(),
    [0, -0.15, 0.05],
    [Math.PI / 2, 0, 0],
  );
  add(lock, new RoundedBoxGeometry(0.3, 0.045, 0.045, 3, 0.02), brass(), [-0.12, -0.15, 0.1]);
  const key = new Group();
  key.position.set(0, 0.06, 0.06);
  add(
    key,
    new CylinderGeometry(0.017, 0.017, 0.12, 14),
    brass(),
    [0, 0, 0.05],
    [Math.PI / 2, 0, 0],
  );
  const bow = keyBow();
  bow.position.z = 0.1;
  const tag = keyTag();
  tag.position.set(0, -0.155, 0.125);
  key.add(bow, tag);
  lock.add(key);
  door.add(lock);
  const bolt = add(door, new BoxGeometry(0.16, 0.11, 0.045), brass(), [wide - 0.1, 1.09, 0]);
  house.add(door);

  const number = paint('#ffffff', { map: plaque('214'), roughness: 0.3 });
  add(house, new RoundedBoxGeometry(0.42, 0.27, 0.03, 3, 0.01), number, [1.98, 2.02, 0.02]);
  return { door, key, tag, bolt, hall };
}

function pocketThings(house: Group): Group[] {
  const bench = new Group();
  bench.position.set(BENCH.x, 0, BENCH.z);
  const plank = timber(44, 0.4, 0.5);
  for (const z of [-0.13, 0.13]) {
    add(bench, new RoundedBoxGeometry(1.16, 0.06, 0.24, 3, 0.02), plank, [0, BENCH.top - 0.03, z]);
  }
  for (const side of [-1, 1]) {
    add(bench, new BoxGeometry(0.07, 0.48, 0.42), plank, [side * 0.44, FLOOR + 0.24, 0]);
  }
  add(bench, new BoxGeometry(0.84, 0.06, 0.05), plank, [0, FLOOR + 0.22, 0]);
  house.add(bench);

  const key = new Group();
  const tag = keyTag();
  tag.position.set(0, -0.155, 0.02);
  tag.rotation.z = -0.5;
  key.add(keyBow(), tag);
  add(key, new BoxGeometry(0.032, 0.25, 0.024), brass(), [0, 0.17, 0.01]);
  add(key, new BoxGeometry(0.08, 0.035, 0.022), brass(), [0.05, 0.27, 0.01]);
  add(key, new BoxGeometry(0.06, 0.03, 0.022), brass(), [0.04, 0.21, 0.01]);

  const wallet = new Group();
  const leather = paint('#6d3a22', { roughness: 0.6 });
  add(wallet, new RoundedBoxGeometry(0.32, 0.24, 0.045, 4, 0.02), leather, [0, 0, 0.02]);
  add(wallet, new RoundedBoxGeometry(0.31, 0.23, 0.035, 4, 0.016), paint('#84492c'), [0, 0, 0.05]);
  add(
    wallet,
    new CylinderGeometry(0.02, 0.02, 0.012, 14),
    brass(),
    [0.11, 0, 0.07],
    [Math.PI / 2, 0, 0],
  );

  const card = new Group();
  const print = paint('#ffffff', { map: identityCard(), roughness: 0.4 });
  add(card, new BoxGeometry(0.32, 0.21, 0.012), print, [0, 0, 0.01]);

  const things = [key, wallet, card];
  house.add(...things);
  return things;
}

export const THINGS = [-0.37, 0.02, 0.38].map(
  (x) => new Vector3(BENCH.x + x, BENCH.top + 0.125, BENCH.z - 0.1),
);

function lampOf(light: PointLight, bulb: MeshStandardMaterial, size: number): Lamp {
  const halo = new SpriteMaterial({ map: glow(), blending: AdditiveBlending, depthWrite: false });
  const sprite = new Sprite(halo);
  sprite.scale.setScalar(size);
  light.add(sprite);
  bulb.emissive.set('#ffb95c');
  const strength = light.intensity;
  return { light, bulb, halo, strength };
}

function sconce(house: Group, x: number, y: number, strength: number): Lamp {
  const lamp = new Group();
  lamp.position.set(x, y, 0);
  add(lamp, new CylinderGeometry(0.06, 0.07, 0.04, 20), brass(), [0, 0, 0.02], [Math.PI / 2, 0, 0]);
  const arm = new TorusGeometry(0.11, 0.014, 8, 20, Math.PI);
  add(lamp, arm, brass(), [0, 0, 0.13], [0, Math.PI / 2, 0]);
  const hood = [
    [0.03, 0.09],
    [0.07, 0.075],
    [0.16, 0],
    [0.165, -0.015],
  ].map(([radius, height]) => new Vector2(radius, height));
  const shade = enamel();
  shade.side = 2;
  add(lamp, new LatheGeometry(hood, 28), shade, [0, -0.05, 0.24]);
  const bulb = paint('#fff1d6');
  add(lamp, new SphereGeometry(0.055, 16, 12), bulb, [0, -0.075, 0.24]).castShadow = false;
  const light = new PointLight('#ffb35a', strength, 4.6, 1.9);
  light.position.set(0, -0.14, 0.34);
  lamp.add(light);
  house.add(lamp);
  return lampOf(light, bulb, 1.5);
}

function floorLamp(house: Group): Lamp {
  const lamp = new Group();
  lamp.position.set(-2.72, FLOOR, -1.2);
  add(lamp, new CylinderGeometry(0.016, 0.016, 1.5, 10), brass(), [0, 0.75, 0]);
  add(lamp, new CylinderGeometry(0.15, 0.16, 0.03, 24), brass(), [0, 0.015, 0]);
  const shade = paint('#ffe2ad');
  add(lamp, new CylinderGeometry(0.13, 0.24, 0.32, 28, 1, true), shade, [0, 1.6, 0]).castShadow =
    false;
  shade.side = 2;
  const light = new PointLight('#ffb35a', 9, 6, 1.6);
  light.position.set(0.5, 1.75, 0.35);
  lamp.add(light);
  house.add(lamp);
  return lampOf(light, shade, 1.7);
}

export function buildHouse(): House {
  const group = new Group();
  walls(group);
  livingRoom(group);
  const pullSash = slidingWindow(group);
  const { door, key, tag, bolt, hall } = entrance(group);
  const cats = COATS.map(buildCat);
  group.add(...cats.map((cat) => cat.group));
  return {
    group,
    door,
    key,
    tag,
    bolt,
    hall,
    cats,
    things: pocketThings(group),
    pullSash,
    lamps: {
      window: sconce(group, WINDOW.x, 2.98, 7),
      cats: floorLamp(group),
      key: sconce(group, DOOR.left + DOOR.width / 2, 2.84, 6),
      pocket: sconce(group, BENCH.x + 0.2, 2.5, 6),
    },
  };
}
