import {
  type BufferGeometry,
  type Material,
  Mesh,
  MeshStandardMaterial,
  type Object3D,
  type Texture,
} from 'three';

type Spot = readonly [number, number, number];

export interface Finish {
  readonly roughness?: number;
  readonly metalness?: number;
  readonly map?: Texture;
  readonly opacity?: number;
}

export function paint(color: string, finish: Finish = {}): MeshStandardMaterial {
  const { roughness = 0.8, opacity = 1, ...rest } = finish;
  return new MeshStandardMaterial({ color, roughness, opacity, transparent: opacity < 1, ...rest });
}

export const brass = () => paint('#e8bd5a', { roughness: 0.3, metalness: 0.72 });
export const enamel = () => paint('#1f5280', { roughness: 0.35 });

export function add(
  parent: Object3D,
  shape: BufferGeometry,
  material: Material | Material[],
  spot: Spot = [0, 0, 0],
  turn: Spot = [0, 0, 0],
): Mesh {
  const mesh = new Mesh(shape, material);
  mesh.position.set(...spot);
  mesh.rotation.set(...turn);
  mesh.castShadow = mesh.receiveShadow = true;
  parent.add(mesh);
  return mesh;
}

export function disposeOf(root: Object3D): void {
  root.traverse((child) => {
    if (!(child instanceof Mesh)) return;
    child.geometry.dispose();
    for (const material of [child.material].flat() as MeshStandardMaterial[]) {
      material.map?.dispose();
      material.dispose();
    }
  });
}
