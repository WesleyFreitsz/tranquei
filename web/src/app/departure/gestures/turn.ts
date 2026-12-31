export function turnKey(turn: number, from: number, to: number): number {
  const circle = 2 * Math.PI;
  const delta = ((((to - from + Math.PI) % circle) + circle) % circle) - Math.PI;
  return Math.min(1, Math.max(-0.05, turn + delta / Math.PI));
}
