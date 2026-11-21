import type { ParticlePoint } from '../seeds.ts';

// Placeholder until the domain is drawn: a loose shell of grains.
export function perfectionPoint(next: () => number, slot: number): ParticlePoint {
  const angle = next() * Math.PI * 2, r = .3 + .6 * Math.sqrt(slot);
  return [Math.cos(angle) * r, Math.sin(angle) * r, (next() - .5) * .4, 1];
}
