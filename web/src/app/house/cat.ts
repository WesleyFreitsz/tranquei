import {
  CapsuleGeometry,
  CatmullRomCurve3,
  ConeGeometry,
  CylinderGeometry,
  Group,
  LatheGeometry,
  SphereGeometry,
  TorusGeometry,
  TubeGeometry,
  Vector2,
  Vector3,
} from 'three';
import { add, brass, paint } from './parts';
import { fur } from './textures';

export interface Coat {
  readonly base: string;
  readonly dark: string;
  readonly chest: string;
  readonly eyes: string;
  readonly striped: boolean;
}

export const COATS: readonly Coat[] = [
  { base: '#2f323d', dark: '#1a1c24', chest: '#e9edf2', eyes: '#e9c64b', striped: false },
  { base: '#dc8436', dark: '#9a5019', chest: '#fbe3c2', eyes: '#86b354', striped: true },
];

export interface Cat {
  readonly group: Group;
  readonly tail: Group;
  readonly eyes: Group;
}

export function buildCat({ base, dark, chest, eyes: iris, striped }: Coat): Cat {
  const group = new Group();
  const coat = paint('#ffffff', { map: fur(base, striped ? dark : null), roughness: 0.9 });
  const plain = paint(base, { roughness: 0.9 });
  const pale = paint(chest, { roughness: 0.9 });

  const profile = [
    [0, 0],
    [0.17, 0.01],
    [0.215, 0.08],
    [0.21, 0.18],
    [0.165, 0.32],
    [0.115, 0.43],
    [0, 0.5],
  ].map(([x, y]) => new Vector2(x, y));
  add(group, new LatheGeometry(profile, 28), coat).scale.z = 1.08;
  add(group, new SphereGeometry(0.105, 20, 16), pale, [0, 0.27, 0.095]).scale.set(1, 1.5, 0.75);
  for (const side of [-1, 1]) {
    add(group, new CapsuleGeometry(0.042, 0.2, 4, 12), plain, [side * 0.062, 0.13, 0.17]);
    add(group, new SphereGeometry(0.05, 14, 10), pale, [side * 0.062, 0.03, 0.2]).scale.y = 0.65;
  }

  const head = new Group();
  head.position.set(0, 0.555, 0.045);
  add(head, new SphereGeometry(0.155, 28, 20), coat).scale.set(1.1, 0.92, 0.94);
  add(head, new SphereGeometry(0.062, 16, 12), pale, [0, -0.05, 0.125]).scale.set(1.15, 0.75, 0.6);
  add(head, new SphereGeometry(0.017, 10, 8), paint('#c4736c'), [0, -0.022, 0.162]);
  const eyes = new Group();
  for (const side of [-1, 1]) {
    const ear = new ConeGeometry(0.068, 0.15, 4, 1);
    add(head, ear, plain, [side * 0.098, 0.155, 0], [0, 0, side * -0.24]).scale.z = 0.6;
    const inner = new ConeGeometry(0.04, 0.1, 4, 1);
    add(head, inner, paint('#d99a93'), [side * 0.096, 0.146, 0.022], [0, 0, side * -0.24]).scale.z =
      0.5;
    const eye = paint(iris, { roughness: 0.2 });
    eye.emissive.set(iris);
    eye.emissiveIntensity = 0.35;
    add(eyes, new SphereGeometry(0.034, 16, 12), eye, [side * 0.064, 0.02, 0.122]).scale.z = 0.5;
    const pupil = add(
      eyes,
      new SphereGeometry(0.017, 12, 10),
      paint('#10131a', { roughness: 0.2 }),
    );
    pupil.position.set(side * 0.064, 0.02, 0.134);
    pupil.scale.set(0.6, 1.45, 0.5);
  }
  head.add(eyes);
  group.add(head);

  const collar = paint('#a23b2e', { roughness: 0.6 });
  add(group, new TorusGeometry(0.108, 0.018, 8, 28), collar, [0, 0.43, 0.02], [1.45, 0, 0]);
  const medal = new CylinderGeometry(0.03, 0.03, 0.01, 18);
  add(group, medal, brass(), [0, 0.375, 0.16], [Math.PI / 2, 0, 0]);

  const tail = new Group();
  tail.position.set(0.1, 0.05, -0.12);
  const curve = new CatmullRomCurve3(
    [
      [0, 0, 0],
      [0.18, -0.01, 0.02],
      [0.31, 0.05, 0.1],
      [0.33, 0.19, 0.14],
      [0.27, 0.27, 0.15],
    ].map(([x, y, z]) => new Vector3(x, y, z)),
  );
  add(tail, new TubeGeometry(curve, 24, 0.036, 10), plain);
  add(tail, new SphereGeometry(0.037, 12, 10), striped ? paint(dark) : plain, [0.27, 0.27, 0.15]);
  group.add(tail);
  return { group, tail, eyes };
}
