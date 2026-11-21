import type { ParticlePoint } from '../seeds.ts';

// 무량공처: a black sphere ringed with light, a slow galaxy around it, and light rushing past without end.
// Materials: 1 the sphere's rim, 2 the disk of light, 3 galaxy arms, 4 rushing streaks, 5 still stars, 6 the flare.
// The disk and the arms store radius and turn (0 to 1) instead of x and y, so the shader can keep them orbiting.
// Streaks store their place in the depth cycle in z.

const TAU = Math.PI * 2;
export const CORE_R = .40;

export function voidPoint(next: () => number, slot: number): ParticlePoint {
  if (slot < .13) {
    const angle = next() * TAU;
    const reach = next() < .45 ? Math.abs(next() - next()) * .008 : -Math.log(1 - next() * .999) * .035;
    const r = CORE_R + .004 + reach;
    return [Math.cos(angle) * r, Math.sin(angle) * r, 0, 1];
  }
  if (slot < .36) return [.50 + .85 * next() ** 1.8, next(), (next() - .5) * .02, 2];
  if (slot < .60) {
    const r = .55 + 2.2 * next() ** 1.3;
    const arm = Math.floor(next() * 3) / 3;
    return [r, arm + .30 * Math.log(r) + (next() + next() + next() - 1.5) * .07, (next() - .5) * .3, 3];
  }
  if (slot < .88) return [(next() * 2 - 1) * 1.8, (next() * 2 - 1) * 1.15, next(), 4];
  if (slot < .95) return [(next() * 2 - 1) * 2.3, (next() * 2 - 1) * 1.05, (next() - .5) * .4, 5];
  const reach = -Math.log(1 - next() * .999) * .42;
  return [(next() < .5 ? -1 : 1) * reach, (next() - .5) * .007, 0, 6];
}
