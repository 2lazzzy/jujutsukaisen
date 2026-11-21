import type { ParticlePoint } from '../seeds.ts';

// 감합암예정: a sea of shadow under a ceiling of ribs, with shikigami rising out of it:
// the two divine dogs, the great serpent, and a ring of rabbits.
// Materials: 1 ribs and spine, 2 the shadow's surface, 3 the white dog, 4 the black dog, 5 rising wisps,
// 6 the serpent, 7 rabbits, 8 the dogs' eyes and marks, 9 the serpent's eye.
// Ribs, surface and wisps store their place in the depth cycle in z. The serpent stores its length in x and
// its width in y. Each rabbit's number rides in the fraction of the material.

const TAU = Math.PI * 2;
export const FLOOR = -.56, RIBS = 10, RABBITS = 22;
export const DOG_X = 1.12;

// Half of a wolf's face seen from the front, from the crown down to the chin.
const HALF: [number, number][] = [[0, .62], [.16, .66], [.30, 1.0], [.42, .60], [.50, .30], [.58, .02], [.36, -.10], [.30, -.38], [.14, -.62], [0, -.70]];
const FACE: [number, number][] = [...HALF, ...HALF.slice(1, -1).reverse().map(([x, y]): [number, number] => [-x, y])];

function insideFace(x: number, y: number) {
  let inside = false;
  for (let i = 0, j = FACE.length - 1; i < FACE.length; j = i++) {
    const [xi, yi] = FACE[i], [xj, yj] = FACE[j];
    if (yi > y !== yj > y && x < (xj - xi) * (y - yi) / (yj - yi) + xi) inside = !inside;
  }
  return inside;
}
// The slanted eye sockets and the nose stay empty.
const hollow = (x: number, y: number) => {
  const ex = Math.abs(x) - .19, ey = y - .20 - .28 * (Math.abs(x) - .19);
  return (ex / .105) ** 2 + (ey / .042) ** 2 < 1 || (Math.abs(x) < .075 * (y + .60) / .12 && y > -.60 && y < -.48);
};

function dogPoint(next: () => number, white: boolean): [number, number, number] {
  const material = white ? 3 : 4;
  const part = next();
  if (part < .035) {
    const side = next() < .5 ? -1 : 1, angle = next() * TAU, reach = Math.sqrt(next()) * .024;
    return [side * .19 + Math.cos(angle) * reach, .20 + Math.sin(angle) * reach, 8];
  }
  if (part < .06) {
    // A small diamond on the brow.
    const x = (next() - .5) * .09, y = (next() - .5) * .13;
    if (Math.abs(x) / .045 + Math.abs(y) / .065 < 1) return [x, .43 + y, 8];
  }
  if (part < (white ? .36 : .58)) {
    const i = Math.floor(next() * FACE.length), t = next();
    const [ax, ay] = FACE[i], [bx, by] = FACE[(i + 1) % FACE.length];
    return [ax + (bx - ax) * t + (next() - .5) * .02, ay + (by - ay) * t + (next() - .5) * .02, material];
  }
  for (let tries = 0; tries < 12; tries++) {
    // The white dog is solid fur; the black dog is only strands of it.
    const x = white ? (next() * 2 - 1) * .58 : Math.round((next() * 2 - 1) * 14) / 14 * .58 + (next() - .5) * .012;
    const y = -.70 + 1.70 * next();
    if (insideFace(x, y) && !hollow(x, y)) return [x, y, material];
  }
  return [0, .5, material];
}

function rabbitPoint(next: () => number): [number, number] {
  const part = next();
  const disc = (cx: number, cy: number, rx: number, ry: number): [number, number] => {
    const angle = next() * TAU, reach = Math.sqrt(next());
    return [cx + Math.cos(angle) * reach * rx, cy + Math.sin(angle) * reach * ry];
  };
  if (part < .48) return disc(0, .36, .50, .36);
  if (part < .70) return disc(.44, .66, .24, .22);
  if (part < .94) {
    const t = next(), lean = next() < .5 ? -.10 : -.34;
    return [.42 + lean * t + (next() - .5) * .09 * Math.sin(Math.PI * Math.min(1, t + .15)), .82 + .58 * t];
  }
  return disc(-.50, .42, .10, .10);
}

export function gardenPoint(next: () => number, slot: number): ParticlePoint {
  if (slot < .28) {
    if (next() < .14) return [(next() - .5) * .05, .84 + (next() - .5) * .03, next(), 1];
    const rib = Math.floor(next() * RIBS) / RIBS;
    if (next() < .12) {
      // A vertebra where each pair of ribs meets.
      const angle = next() * TAU, reach = Math.sqrt(next());
      return [Math.cos(angle) * reach * .075, .84 + Math.sin(angle) * reach * .06 + (next() < .3 ? .07 * next() : 0), rib, 1];
    }
    const side = next() < .5 ? -1 : 1, t = next(), sweep = t * 2.0;
    const thick = .034 - .020 * t;
    return [side * (1.0 * Math.sin(sweep) + .04) + (next() - .5) * thick * 2, .80 - .92 * (1 - Math.cos(sweep)) + (next() - .5) * thick, rib, 1];
  }
  if (slot < .48) return [(next() * 2 - 1) * 2.4, FLOOR, next(), 2];
  if (slot < .66) {
    const white = slot >= .57;
    const [x, y, material] = dogPoint(next, white);
    return [(white ? DOG_X : -DOG_X) + x * .48, -.30 + y * .48, .3, material];
  }
  if (slot < .78) {
    if (next() < .012) return [.925 + (next() - .5) * .012, .42 + (next() - .5) * .22, 0, 9];
    const s = next();
    const banded = next() < .3;
    const edge = next() < .55 ? (next() < .5 ? -1 : 1) * (1 - .12 * next()) : next() * 2 - 1;
    return [banded ? Math.round(s * 80) / 80 : s, edge, 0, 6];
  }
  if (slot < .87) {
    const id = Math.floor(next() * RABBITS);
    const [x, y] = rabbitPoint(next);
    return [x * .075, y * .075, 0, 7 + (id + .5) / (RABBITS + 1)];
  }
  return [(next() * 2 - 1) * 2.3, FLOOR + next() * 1.5, next(), 5];
}
