import {
  AdditiveBlending,
  BackSide,
  BoxGeometry,
  BufferGeometry,
  Color,
  CylinderGeometry,
  DirectionalLight,
  DoubleSide,
  Float32BufferAttribute,
  Fog,
  Group,
  HemisphereLight,
  IcosahedronGeometry,
  InstancedMesh,
  type Material,
  Matrix4,
  Mesh,
  MeshBasicMaterial,
  PlaneGeometry,
  Quaternion,
  Scene,
  Shape,
  ShapeGeometry,
  SphereGeometry,
  Sprite,
  SpriteMaterial,
  Vector3,
} from 'three';
import { add, enamel, paint } from './parts';
import { buildRoof } from './roof';
import { asphalt, glow, grass, mosaicPavement, plaster, random } from './textures';

const SUN = new Vector3(-0.72, 0.5, 0.62).normalize();
const DAY = {
  sky: new Color('#ffffff'),
  haze: new Color('#e2b48b'),
  sun: new Color('#ffc78c'),
  above: new Color('#a9c3e4'),
};
const NIGHT = {
  sky: new Color('#8391b4'),
  haze: new Color('#56607f'),
  sun: new Color('#7d9ad6'),
  above: new Color('#5f7fb8'),
};

export interface Street {
  readonly scene: Scene;
  readonly sky: Mesh;
  darken(night: number): void;
}

function dome(): Mesh<SphereGeometry, MeshBasicMaterial> {
  const shape = new SphereGeometry(110, 48, 40);
  const spots = shape.getAttribute('position');
  const stops: [number, Color][] = [
    [-0.02, new Color('#e79f63')],
    [0.02, new Color('#f7be84')],
    [0.07, new Color('#dfb19b')],
    [0.13, new Color('#93a3bf')],
    [0.24, new Color('#4b6d9c')],
    [0.5, new Color('#274a7a')],
    [1, new Color('#1c365f')],
  ];
  const colors: number[] = [];
  const spot = new Vector3();
  for (let index = 0; index < spots.count; index++) {
    spot.fromBufferAttribute(spots, index).normalize();
    const above = stops.findIndex(([height]) => spot.y <= height);
    const high = Math.max(1, above < 0 ? stops.length - 1 : above);
    const [[from, low], [to, top]] = [stops[high - 1], stops[high]];
    const share = Math.min(1, Math.max(0, (spot.y - from) / (to - from)));
    colors.push(...low.clone().lerp(top, share).toArray());
  }
  shape.setAttribute('color', new Float32BufferAttribute(colors, 3));
  const air = new MeshBasicMaterial({ vertexColors: true, side: BackSide, fog: false });
  return new Mesh(shape, air);
}

function ground(scene: Scene): void {
  const lawn = grass();
  lawn.repeat.set(40, 26);
  add(
    scene,
    new PlaneGeometry(140, 80),
    paint('#ffffff', { map: lawn, roughness: 1 }),
    [8, 0, -35.6],
    [-Math.PI / 2, 0, 0],
  );
  const stones = mosaicPavement();
  stones.repeat.set(54, 1);
  const pavement = paint('#ffffff', { map: stones, roughness: 0.85 });
  add(scene, new BoxGeometry(110, 0.1, 2.05), pavement, [8, 0, 5.4]);
  add(scene, new BoxGeometry(110, 0.2, 0.18), paint('#b9b6b0'), [8, -0.05, 6.5]);
  const tar = asphalt();
  tar.repeat.set(40, 12);
  add(
    scene,
    new PlaneGeometry(140, 40),
    paint('#ffffff', { map: tar, roughness: 0.95 }),
    [8, -0.12, 26.5],
    [-Math.PI / 2, 0, 0],
  );

  const slab = paint('#c9c3b8', { roughness: 0.9 });
  add(scene, new BoxGeometry(3.1, 0.3, 1.25), slab, [1.68, 0.15, 0.62]);
  add(scene, new BoxGeometry(1.5, 0.15, 0.36), slab, [1, 0.075, 1.42]);
  for (let step = 0; step < 4; step++) {
    const stone = new CylinderGeometry(0.42, 0.44, 0.06, 9);
    add(
      scene,
      stone,
      slab,
      [1 + (step % 2 ? 0.08 : -0.06), 0.02, 2.05 + step * 0.66],
      [0, step * 0.8, 0],
    ).scale.x = 1.35;
  }
}

interface Bush {
  readonly spot: Vector3;
  readonly size: number;
}

function leafShape(): BufferGeometry {
  const leaf = new BufferGeometry();
  const outline = [-0.5, 0, 0, 0, -0.32, 0.07, 0.5, 0, 0, 0, 0.32, 0.07];
  leaf.setAttribute('position', new Float32BufferAttribute(outline, 3));
  leaf.setAttribute('normal', new Float32BufferAttribute([0, 0, 1, 0, 0, 1, 0, 0, 1, 0, 0, 1], 3));
  leaf.setIndex([0, 1, 2, 0, 2, 3]);
  return leaf;
}

function foliage(
  scene: Scene,
  tone: string,
  bushes: readonly Bush[],
  { leaf, density }: { leaf: number; density: number },
): void {
  const next = random(bushes.length + 3);
  const heart = paint(tone, { roughness: 1 });
  heart.color.multiplyScalar(0.42);
  const cores = new InstancedMesh(new IcosahedronGeometry(1, 2), heart, bushes.length);
  const greens = paint('#ffffff', { roughness: 0.75 });
  greens.side = DoubleSide;
  const leaves = new InstancedMesh(leafShape(), greens, bushes.length * density);
  const base = new Color(tone);
  const front = new Vector3(0, 0, 1);
  bushes.forEach(({ spot, size }, index) => {
    const core = new Vector3().setScalar(size * 0.9);
    cores.setMatrixAt(index, new Matrix4().compose(spot, new Quaternion(), core));
    for (let blade = 0; blade < density; blade++) {
      const height = 1 - ((blade + 0.5) / density) * 2;
      const angle = blade * 2.4 + index;
      const reach = Math.sqrt(1 - height * height);
      const out = new Vector3(Math.cos(angle) * reach, height, Math.sin(angle) * reach);
      const place = out
        .clone()
        .multiplyScalar(size * (0.92 + next() * 0.22))
        .add(spot);
      const lean = new Vector3(next() - 0.5, next() - 0.2, next() - 0.5).multiplyScalar(0.9);
      const turn = new Quaternion()
        .setFromUnitVectors(front, out.add(lean).normalize())
        .multiply(new Quaternion().setFromAxisAngle(front, next() * 6));
      const scale = new Vector3().setScalar(leaf * (0.75 + next() * 0.5));
      const at = index * density + blade;
      leaves.setMatrixAt(at, new Matrix4().compose(place, turn, scale));
      const shade = (next() - 0.5) * 0.13;
      leaves.setColorAt(at, base.clone().offsetHSL((next() - 0.5) * 0.03, 0, shade));
    }
  });
  for (const mesh of [cores, leaves]) {
    mesh.castShadow = mesh.receiveShadow = true;
    scene.add(mesh);
  }
}

function tree(scene: Scene, x: number, z: number, size: number, seed: number): void {
  const next = random(seed);
  const bark = paint('#6a4a35', { roughness: 1 });
  add(scene, new CylinderGeometry(0.09 * size, 0.17 * size, 2.4 * size, 9), bark, [
    x,
    1.2 * size,
    z,
  ]);
  const crown = Array.from({ length: 13 }, (_, index) => {
    const height = 1 - (index / 12) * 1.7;
    const angle = index * 2.4 + seed;
    const reach = Math.sqrt(1 - height * height) * 0.92;
    return {
      spot: new Vector3(
        x + Math.cos(angle) * reach * size,
        (3.1 + height * 0.85) * size,
        z + Math.sin(angle) * reach * size,
      ),
      size: (0.52 + next() * 0.2) * size,
    };
  });
  foliage(scene, '#5b7d40', crown, { leaf: 0.24 * size, density: 130 });
}

function garden(scene: Scene): void {
  const next = random(19);
  const bed = Array.from({ length: 15 }, (_, index) => ({
    spot: new Vector3(-3 + index * 0.2, 0.2 + next() * 0.12, 0.42 + next() * 0.24),
    size: 0.2 + next() * 0.07,
  }));
  foliage(scene, '#64893f', bed, { leaf: 0.12, density: 60 });
  const petals = bed.map(({ spot }) => ({
    spot: spot.clone().add(new Vector3(next() * 0.1, 0.24, 0.14 - next() * 0.1)),
    size: 0.03,
  }));
  foliage(scene, '#f3d9a8', petals, { leaf: 0.09, density: 9 });
  const hedge = (from: number, to: number) =>
    Array.from({ length: Math.round((to - from) * 4) }, (_, index) => ({
      spot: new Vector3(from + index / 4, 0.24 + next() * 0.08, 3.96 + (next() - 0.5) * 0.1),
      size: 0.27 + next() * 0.05,
    }));
  const look = { leaf: 0.13, density: 80 };
  foliage(scene, '#4d7340', [...hedge(-6.6, 0), ...hedge(2.2, 6.2)], look);
}

function neighbour(scene: Scene, x: number, tone: string, lit: boolean): void {
  const house = new Group();
  house.position.set(x, 0, -2.4);
  const lime = plaster();
  add(house, new BoxGeometry(5.8, 2.9, 4), paint(tone, { map: lime }), [0, 1.45, 0]);
  const roof = buildRoof(6.8, 5, 1.4, false);
  roof.position.y = 2.95;
  house.add(roof);
  const glass = lit
    ? new MeshBasicMaterial({ color: '#f7b85c' })
    : paint('#3b4f66', { roughness: 0.2 });
  const frame = paint('#f0ede6');
  for (const left of [-1.7, 1.7]) {
    add(house, new BoxGeometry(1.36, 1.2, 0.06), frame, [left, 1.6, 2]);
    for (const [column, row] of [
      [-1, -1],
      [1, -1],
      [-1, 1],
      [1, 1],
    ]) {
      const pane = new PlaneGeometry(0.56, 0.48);
      add(house, pane, glass, [left + column * 0.31, 1.6 + row * 0.27, 2.035]);
    }
  }
  add(house, new BoxGeometry(0.95, 2.05, 0.08), paint('#5d3b24'), [0, 1.02, 2]);
  scene.add(house);
}

function horizon(scene: Scene) {
  const ridges = [
    [-62, '#8d93a8', 11, 0],
    [-46, '#69788c', 7, 9],
  ] as const;
  return ridges.map(([z, tone, height, shift]) => {
    const ridge = new Shape();
    ridge.moveTo(-110, -2);
    for (let x = -110; x <= 110; x += 4) {
      const y = height * (0.55 + 0.28 * Math.sin((x + shift) * 0.07) + 0.17 * Math.sin(x * 0.19));
      ridge.lineTo(x, y);
    }
    ridge.lineTo(110, -2);
    const rock = new MeshBasicMaterial({ color: tone, fog: false });
    const mesh = new Mesh(new ShapeGeometry(ridge), rock);
    mesh.position.z = z;
    scene.add(mesh);
    return { rock, tone: new Color(tone) };
  });
}

function streetLamp(scene: Scene, x: number): Material[] {
  const post = enamel();
  add(scene, new CylinderGeometry(0.05, 0.08, 4.2, 12), post, [x, 2.1, 6.1]);
  add(scene, new BoxGeometry(0.08, 0.06, 0.9), post, [x, 4.2, 5.75]);
  add(scene, new BoxGeometry(0.24, 0.09, 0.46), post, [x, 4.17, 5.3]);
  const bulb = new MeshBasicMaterial({ color: '#fff0cf' });
  add(scene, new BoxGeometry(0.18, 0.03, 0.38), bulb, [x, 4.115, 5.3]).castShadow = false;
  const shine = { map: glow(), blending: AdditiveBlending, transparent: true, depthWrite: false };
  const pool = new MeshBasicMaterial(shine);
  const spill = new Mesh(new PlaneGeometry(7, 5), pool);
  spill.position.set(x, 0.07, 5.2);
  spill.rotation.x = -Math.PI / 2;
  const halo = new SpriteMaterial({ map: glow(), blending: AdditiveBlending, depthWrite: false });
  const flare = new Sprite(halo);
  flare.position.set(x, 4.08, 5.3);
  flare.scale.setScalar(2.4);
  scene.add(spill, flare);
  return [pool, halo];
}

export function buildStreet(): Street {
  const scene = new Scene();
  const sky = dome();
  scene.add(sky);
  scene.fog = new Fog(DAY.haze.getHex(), 24, 120);
  const ridges = horizon(scene);
  ground(scene);
  garden(scene);
  tree(scene, -5.7, 0.8, 1.15, 13);
  tree(scene, 5.6, -5.4, 1.35, 17);
  tree(scene, 7.4, 0.9, 0.85, 23);
  tree(scene, 17.6, 0.6, 1, 31);
  neighbour(scene, -12.6, '#cfd8cf', true);
  neighbour(scene, 13.6, '#d8c7b2', true);
  neighbour(scene, 23.4, '#b9c7d6', false);
  const shines = [-8, 6.7, 20].flatMap((x) => streetLamp(scene, x));

  const air = new HemisphereLight(DAY.above, '#8a7358', 1.9);
  const sun = new DirectionalLight(DAY.sun, 3.4);
  sun.position.copy(SUN).multiplyScalar(22);
  sun.castShadow = true;
  sun.shadow.mapSize.set(2048, 2048);
  sun.shadow.radius = 4;
  sun.shadow.bias = -0.0005;
  sun.shadow.normalBias = 0.03;
  Object.assign(sun.shadow.camera, { left: -9, right: 9, top: 8, bottom: -8, near: 4, far: 40 });
  scene.add(air, sun);

  const tint = new Color();
  return {
    scene,
    sky,
    darken(night) {
      const mix = (from: Color, to: Color) => tint.lerpColors(from, to, night);
      sky.material.color.copy(mix(DAY.sky, NIGHT.sky));
      scene.fog?.color.copy(mix(DAY.haze, NIGHT.haze));
      sun.color.copy(mix(DAY.sun, NIGHT.sun));
      sun.intensity = 3.4 - 2.75 * night;
      air.color.copy(mix(DAY.above, NIGHT.above));
      air.intensity = 1.9 - 1.1 * night;
      for (const { rock, tone } of ridges) {
        rock.color.copy(tone).multiply(mix(DAY.sky, NIGHT.sky));
      }
      for (const shine of shines) shine.opacity = 0.1 + 0.6 * night;
    },
  };
}
