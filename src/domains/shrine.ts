import { random, type ParticlePoint } from '../seeds.ts';

// 복마어주자: a horned shrine with a mouth full of teeth, standing on skulls in a pool of blood,
// while cuts keep crossing the air.
// Materials: 1 timber, 2 bone, 3 the pool and what it reflects, 4 cuts, 5 rising embers, 6 the glow in the mouth.
// Cuts store their place along the cut in x (-1 to 1), their thickness in y and their lane in z.
// The shrine's reflection is 3.5, so the shader can tell it from the open water.

const TAU = Math.PI * 2;
export const POOL = -.42, LANES = 8;

type Solid = [number, number, number];

// Skulls heaped under the shrine, row on row.
const skulls: [number, number, number][] = (() => {
  const next = random(0x5c0115);
  const list: [number, number, number][] = [];
  for (let row = 0; row < 4; row++) {
    const half = 1.02 - row * .21, count = Math.floor(half * 2 / .105);
    for (let i = 0; i < count; i++) {
      list.push([-half + (i + .5 + (next() - .5) * .5) * half * 2 / count, POOL + .04 + row * .052 + (next() - .5) * .014, .044 + next() * .012]);
    }
  }
  return list;
})();

function skullPoint(next: () => number): Solid {
  const [cx, cy, r] = skulls[Math.floor(next() * skulls.length)];
  for (let tries = 0; tries < 6; tries++) {
    const angle = next() * TAU, reach = Math.sqrt(next());
    const x = Math.cos(angle) * reach, y = Math.sin(angle) * reach * .92;
    // Leave the eye sockets and the nose dark.
    if (Math.hypot(Math.abs(x) - .40, y - .10) < .26 || (Math.abs(x) < .10 && y < -.22 && y > -.48)) continue;
    return [cx + x * r, cy + y * r, 2];
  }
  return [cx, cy + r * .6, 2];
}

function horn(next: () => number, baseX: number, baseY: number, side: number, size: number): Solid {
  const t = next() ** 1.4, sweep = t * 1.9;
  const thick = (.034 * (1 - t) + .004) * size;
  return [baseX + side * size * (.30 * Math.sin(sweep)) + (next() - .5) * thick * 2,
    baseY + size * .36 * (1 - Math.cos(sweep)) + (next() - .5) * thick, 2];
}

function tooth(next: () => number, upper: boolean): Solid {
  const count = upper ? 12 : 11;
  const i = Math.floor(next() * count);
  const x = -.50 + (i + .5) * 1.0 / count;
  const long = upper ? (i % 3 === 0 ? 1.45 : 1) : (i % 4 === 1 ? 1.35 : 1);
  const t = 1 - Math.sqrt(next());
  const y = upper ? .118 - .085 * long * t : -.198 + .075 * long * t;
  return [x + (next() - .5) * .062 * (1 - t), y, 2];
}

function timber(next: () => number): Solid {
  const part = next();
  if (part < .17) {
    // The lower eave sweeps up at both ends.
    const x = (next() * 2 - 1) * .99;
    return [x, .15 + .17 * Math.abs(x / .99) ** 2.4 + (next() - .5) * .05, 1];
  }
  if (part < .32) {
    const t = next(), rib = Math.round((next() * 2 - 1) * 10) / 10;
    return [rib * (.86 - .42 * t) + (next() - .5) * .012, .185 + .155 * t + .05 * (1 - t) * Math.abs(rib) ** 2.4, 1];
  }
  if (part < .40) {
    const lattice = next() < .5;
    const x = lattice ? Math.round((next() * 2 - 1) * 7) / 7 * .43 + (next() - .5) * .01 : (next() * 2 - 1) * .44;
    return [x, lattice ? .345 + .105 * next() : (next() < .5 ? .345 : .45) + (next() - .5) * .016, 1];
  }
  if (part < .50) {
    const x = (next() * 2 - 1) * .62;
    return [x, .455 + .13 * Math.abs(x / .62) ** 2.4 + (next() - .5) * .042, 1];
  }
  if (part < .58) {
    const t = next(), rib = Math.round((next() * 2 - 1) * 6) / 6;
    return [rib * (.52 - .30 * t) + (next() - .5) * .012, .485 + .135 * t, 1];
  }
  if (part < .62) return [(next() * 2 - 1) * .23, .635 + (next() - .5) * .032, 1];
  if (part < .82) {
    const x = [-.56, -.20, .20, .56][Math.floor(next() * 4)];
    return [x + (next() - .5) * .05, -.215 + .37 * next(), 1];
  }
  return [(next() * 2 - 1) * .64, (next() < .5 ? .14 : -.22) + (next() - .5) * .04, 1];
}

function bone(next: () => number): Solid {
  const part = next();
  if (part < .46) return skullPoint(next);
  if (part < .70) return tooth(next, next() < .52);
  const side = next() < .5 ? -1 : 1;
  if (part < .86) return horn(next, side * .20, .645, side, 1);
  if (part < .93) return horn(next, side * .97, .31, side, .42);
  // One horned skull watches from under the upper roof.
  const angle = next() * TAU, reach = Math.sqrt(next());
  const x = Math.cos(angle) * reach, y = Math.sin(angle) * reach;
  if (Math.hypot(Math.abs(x) - .42, y - .08) < .25) return horn(next, side * .045, .425, side, .30);
  return [x * .052, .398 + y * .048, 2];
}

export function shrinePoint(next: () => number, slot: number): ParticlePoint {
  if (slot < .56) {
    const [x, y, material] = slot < .33 ? timber(next) : bone(next);
    // Some of the shrine lies upside down in the pool.
    if (next() < .17) return [x, POOL - (y - POOL) * .72, 0, 3.5];
    return [x, y, 0, material];
  }
  if (slot < .63) {
    if (next() < .3) return [(next() * 2 - 1) * 2.4, POOL + (next() - .5) * .006, 0, 3];
    const fall = next() ** 1.4;
    return [(next() * 2 - 1) * 2.3, POOL - .01 - fall * .58, 0, 3];
  }
  if (slot < .67) return [(next() * 2 - 1) * .50, -.19 + .30 * next(), -.03, 6];
  if (slot < .76) return [(next() * 2 - 1) * 2.3, (next() * 2 - 1) * 1.1, (next() - .5) * .8, 5];
  const lane = Math.floor(next() * LANES);
  return [next() * 2 - 1, next() * 2 - 1, (lane + .5) / LANES, 4];
}
