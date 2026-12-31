import type { PerspectiveCamera } from 'three';
import type { Shot } from './house-state';

const VALUES = ['x', 'y', 'z', 'yaw', 'pitch', 'width', 'height', 'fov'] as const;

export type View = Record<(typeof VALUES)[number], number>;

export interface Framing {
  readonly width: number;
  readonly height: number;
  readonly top: number;
  readonly right: number;
  readonly bottom: number;
  readonly left: number;
}

export const VIEWS: Record<Shot, View> = {
  front: { x: 0, y: 2.1, z: -1, yaw: 0.36, pitch: 0.13, width: 9.6, height: 6.4, fov: 27 },
  window: { x: -1.45, y: 1.85, z: -0.2, yaw: 0.16, pitch: 0.12, width: 3.7, height: 2.9, fov: 27 },
  cats: { x: -1.45, y: 1.6, z: -0.6, yaw: 0.08, pitch: 0.12, width: 3, height: 2.3, fov: 27 },
  pocket: { x: 2.3, y: 1.3, z: 0.3, yaw: 0.3, pitch: 0.32, width: 2.2, height: 2.1, fov: 27 },
  key: { x: 1.32, y: 1.4, z: 0, yaw: -0.3, pitch: 0.08, width: 1.35, height: 1.35, fov: 27 },
  street: { x: 0.6, y: 2, z: 0, yaw: 0.98, pitch: 0.045, width: 16, height: 8, fov: 38 },
  answer: { x: 0.1, y: 1.95, z: -0.6, yaw: 0.2, pitch: 0.08, width: 8.6, height: 5.4, fov: 24 },
};

export function blend(from: View, to: View, share: number): View {
  const view = { ...from };
  for (const key of VALUES) view[key] += (to[key] - from[key]) * share;
  return view;
}

export function frameCamera(
  camera: PerspectiveCamera,
  framing: Framing,
  view: View,
  sway: number,
  bob: number,
): void {
  const freeWidth = Math.max(120, framing.width - framing.left - framing.right);
  const freeHeight = Math.max(120, framing.height - framing.top - framing.bottom);
  const scale = Math.min(freeWidth / view.width, freeHeight / view.height);
  const distance = framing.height / (2 * Math.tan((view.fov * Math.PI) / 360) * scale);
  const yaw = view.yaw + sway;
  camera.fov = view.fov;
  camera.aspect = framing.width / framing.height;
  camera.position.set(
    view.x + Math.sin(yaw) * Math.cos(view.pitch) * distance,
    view.y + Math.sin(view.pitch) * distance + bob,
    view.z + Math.cos(yaw) * Math.cos(view.pitch) * distance,
  );
  camera.lookAt(view.x, view.y, view.z);
  camera.setViewOffset(
    framing.width,
    framing.height,
    (framing.right - framing.left) / 2,
    (framing.bottom - framing.top) / 2,
    framing.width,
    framing.height,
  );
}
