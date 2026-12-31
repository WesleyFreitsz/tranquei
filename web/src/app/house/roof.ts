import {
  BufferGeometry,
  Color,
  CylinderGeometry,
  DoubleSide,
  Float32BufferAttribute,
  Group,
  InstancedMesh,
  Matrix4,
  Vector3,
} from 'three';
import { add, paint } from './parts';
import { random, roofRows } from './textures';

const TILE = { width: 0.25, length: 0.46 };

interface Slope {
  readonly from: Vector3;
  readonly to: Vector3;
  readonly ridgeFrom: Vector3;
  readonly ridgeTo: Vector3;
}

function halfPipe(bottom: number, top: number, length: number): CylinderGeometry {
  return new CylinderGeometry(top, bottom, length, 7, 1, true, -Math.PI / 2, Math.PI);
}

function placeTiles(slope: Slope, seed: number): { place: Matrix4; shade: Color }[] {
  const next = random(seed);
  const along = slope.to.clone().sub(slope.from).normalize();
  const middle = slope.from.clone().add(slope.to).multiplyScalar(0.5);
  const ridge = slope.ridgeFrom.clone().add(slope.ridgeTo).multiplyScalar(0.5);
  const up = ridge.clone().sub(middle);
  const height = up.length();
  up.normalize();
  const out = along.clone().cross(up).normalize();
  const [low, high] = [
    slope.from.distanceTo(slope.to) / 2,
    slope.ridgeFrom.distanceTo(slope.ridgeTo) / 2,
  ];
  const rows = Math.ceil(height / (TILE.length * 0.86));
  const tiles = [];
  for (let row = 0; row < rows; row++) {
    const at = ((row + 0.5) / rows) * height;
    const reach = low + (high - low) * (at / height);
    for (let x = TILE.width / 2; x < reach + TILE.width * 0.3; x += TILE.width) {
      for (const side of [-1, 1]) {
        const spot = middle
          .clone()
          .addScaledVector(along, side * x)
          .addScaledVector(up, at)
          .addScaledVector(out, 0.03);
        const lift = up.clone().addScaledVector(out, -0.07).normalize();
        const place = new Matrix4()
          .makeBasis(along, lift, along.clone().cross(lift))
          .setPosition(spot);
        const shade = new Color().setHSL(
          0.03 + next() * 0.02,
          0.48 + next() * 0.14,
          0.33 + next() * 0.12,
        );
        tiles.push({ place, shade });
      }
    }
  }
  return tiles;
}

function capTiles(from: Vector3, to: Vector3): { place: Matrix4; shade: Color }[] {
  const line = to.clone().sub(from);
  const count = Math.max(1, Math.round(line.length() / 0.4));
  const direction = line.clone().normalize();
  const side = new Vector3(0, 1, 0).cross(direction).normalize();
  const top = direction.clone().cross(side).normalize();
  return Array.from({ length: count }, (_, index) => ({
    place: new Matrix4().makeBasis(side.clone().negate(), direction, top).setPosition(
      from
        .clone()
        .addScaledVector(line, (index + 0.5) / count)
        .addScaledVector(top, 0.03),
    ),
    shade: new Color().setHSL(0.035, 0.52, index % 2 ? 0.4 : 0.36),
  }));
}

function instances(tiles: { place: Matrix4; shade: Color }[], shape: CylinderGeometry) {
  const clay = paint('#ffffff', { roughness: 0.82 });
  clay.side = DoubleSide;
  const mesh = new InstancedMesh(shape, clay, tiles.length);
  tiles.forEach(({ place, shade }, index) => {
    mesh.setMatrixAt(index, place);
    mesh.setColorAt(index, shade);
  });
  mesh.castShadow = mesh.receiveShadow = true;
  return mesh;
}

export function buildRoof(width: number, depth: number, rise: number, detailed: boolean): Group {
  const roof = new Group();
  const [x, z] = [width / 2, depth / 2];
  const ridge = x - z;
  const corners = {
    frontLeft: new Vector3(-x, 0, z),
    frontRight: new Vector3(x, 0, z),
    backRight: new Vector3(x, 0, -z),
    backLeft: new Vector3(-x, 0, -z),
    left: new Vector3(-ridge, rise, 0),
    right: new Vector3(ridge, rise, 0),
  };
  const { frontLeft, frontRight, backRight, backLeft, left, right } = corners;
  const faces = [
    [frontLeft, frontRight, right, left],
    [frontRight, backRight, right, right],
    [backRight, backLeft, left, right],
    [backLeft, frontLeft, left, left],
  ];
  const points: number[] = [];
  const places: number[] = [];
  for (const [a, b, c, d] of faces) {
    const span = a.distanceTo(b);
    const inset = (span - c.distanceTo(d)) / 2;
    const corner = (vertex: Vector3, u: number, v: number) => {
      points.push(...vertex.toArray());
      places.push(u, v);
    };
    const height = a
      .clone()
      .add(b)
      .multiplyScalar(0.5)
      .distanceTo(c.clone().add(d).multiplyScalar(0.5));
    corner(a, 0, 0);
    corner(b, span, 0);
    corner(c, span - inset, height);
    corner(a, 0, 0);
    corner(c, span - inset, height);
    corner(d, inset, height);
  }
  const shell = new BufferGeometry();
  shell.setAttribute('position', new Float32BufferAttribute(points, 3));
  shell.setAttribute('uv', new Float32BufferAttribute(places, 2));
  shell.computeVertexNormals();
  const rows = roofRows();
  rows.repeat.set(0.5, 0.55);
  add(roof, shell, paint(detailed ? '#7c4a38' : '#ffffff', { map: rows }));

  const caps = [
    ...capTiles(frontLeft, left),
    ...capTiles(frontRight, right),
    ...capTiles(backRight, right),
    ...capTiles(left, right),
  ];
  roof.add(instances(caps, halfPipe(0.17, 0.14, 0.48)));
  if (detailed) {
    const tiles = [
      ...placeTiles({ from: frontLeft, to: frontRight, ridgeFrom: left, ridgeTo: right }, 3),
      ...placeTiles({ from: frontRight, to: backRight, ridgeFrom: right, ridgeTo: right }, 9),
    ];
    roof.add(instances(tiles, halfPipe(0.13, 0.108, TILE.length * 1.1)));
  }
  return roof;
}
