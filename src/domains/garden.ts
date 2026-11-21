import { random, type ParticlePoint } from '../seeds.ts';

// 감합암예정: a gymnasium drawn as glowing red wire, seen from one end. In the middle of it hangs a blue mass,
// an upside-down jellyfish whose tendrils sprawl over the ceiling toward the viewer; a cyan tentacle sweeps in
// from the left and flicks up before the mass; a small dark figure crouches in front of the mass; a huge shaggy
// shikigami stands in the right foreground with its back to us, jaws open toward the mass, one clawed arm reaching in.
//
// Depths (k is how large a thing appears: 1 on the screen plane, 0.2 at the far wall, 2 right before the eye):
//   the room runs from k = 0.2 to k = 2.7; the mass and the figure hang at k = 0.39; the tendrils start there
//   and end anywhere from k = 0.2 to k = 2 (the nearest droop across the top of the picture); the figure is at
//   k = 0.43; the tentacle comes from k = 1.38 down to k = 0.4; the beast is at k = 1.85, close enough to be out
//   of focus.
//
// Materials:
//    1 floor grid                      q = resting place (room units; the shader narrows x on a phone)
//    2 court lines                     q = resting place
//    3 wall and ceiling lattice        q = resting place
//    4 tendrils                        q.x the middle of the grain's stretch along the tendril (0 root, 1 tip),
//                                      q.y place across (-1 to 1), q.z tendril number + branch / 4;
//                                      extra = distance from the bright core
//    5 flares where tendrils knot      q.x flare number (0 and 1 are the glare over the crown of the mass),
//                                      q.yz offset inside the flare (a soft round bloom)
//    6 the mass: cloth of the skirts   q.x angle around, q.y place down the skirt (0 top, 1 hem), q.z skirt (0 crown,
//                                      widest, to 2; each off the middle and tilted); extra = how light the cloth is
//    7 the mass: the pale hems         same as 6
//    8 the mass: oral arms             q.x arm (0 to 6), q.y place down, q.z across (-1 to 1); extra 0 ribbon, 0.5 edge
//    9 the cyan tentacle               q.x place along, q.y angle around the tube, q.z unused;
//                                      extra 0 skin, 0.5 the sheen on top, 0.75 a wide soft glow around it
//   10 the beast's outline             q.xy place in beast units, q.z a little depth; extra = how much light it catches
//   11 the beast's fur strokes         same as 10 (the lit outer edges of locks lying over the row below)
//   12 the beast's claws and teeth     same as 10; extra 0 claws, 0.5 teeth
//   13 the crouching figure            q.xy place from its feet, q.z depth; extra 0 body, 0.5 rim
//   14 shadow on the floor             q.x angle around (or place across), q.y stream phase, q.z pool 0 to 3
//                                      (dim specks over the pool, a quarter on its edge), or 4 to 6 a stream
//                                      creeping from a pool toward the mass
//   15 motes in the air                q.x screen x, q.y rise phase, q.z depth factor k
//   16 the mass: column under skirts   q.x angle around, q.y place down the column (0 to 1)
//   17 the mass: disc where it opens   q.x angle (spoke) or oval number, q.y place out along the spoke or round the
//                                      oval, q.z 0 spoke, 1 rim oval; extra 0 spoke, 0.5 rim (mint)

const TAU = Math.PI * 2;
const EYE = 3.5;
export const FLOOR = -1.05, CEIL = 2.3, WALL = 3.6, BACK = -14;
export const TENDRILS = 36, FLARES = 14;

// ---- The room: straight wires. Each is kept by its two ends on the screen and their depth factor k, so that
// grains can be spread evenly over what is seen instead of piling up in the distance.
type Wires = { ends: Float64Array; upTo: Float64Array; count: number };
type Add = (ax: number, ay: number, az: number, bx: number, by: number, bz: number, weight?: number) => void;

function wires(build: (add: Add) => void): Wires {
  const ends: number[] = [], upTo: number[] = [];
  let total = 0;
  build((ax, ay, az, bx, by, bz, weight = 1) => {
    const ka = EYE / (EYE - az), kb = EYE / (EYE - bz);
    const a = [ax * ka, ay * ka, ka], b = [bx * kb, by * kb, kb];
    // Keep the part a moving eye can see.
    let from = 0, to = 1;
    const below = (start: number, end: number, limit: number) => {
      const change = end - start;
      if (Math.abs(change) < 1e-9) { if (start > limit) to = -1; return; }
      const at = (limit - start) / change;
      if (change > 0) to = Math.min(to, at); else from = Math.max(from, at);
    };
    below(a[0], b[0], 2.6); below(-a[0], -b[0], 2.6);
    below(a[1], b[1], 1.35); below(-a[1], -b[1], 1.35);
    below(a[2], b[2], 2.4);
    if (to <= from) return;
    const p = a.map((value, i) => value + (b[i] - value) * from), q = a.map((value, i) => value + (b[i] - value) * to);
    const seen = Math.hypot(q[0] - p[0], q[1] - p[1]);
    if (seen < 1e-4) return;
    total += seen * weight * (.4 + .6 * Math.min(1, (p[2] + q[2]) / 2));
    ends.push(...p, ...q);
    upTo.push(total);
  });
  return { ends: new Float64Array(ends), upTo: new Float64Array(upTo), count: upTo.length };
}

function onWire(list: Wires, next: () => number, material: number): ParticlePoint {
  const pick = next() * list.upTo[list.count - 1];
  let low = 0, high = list.count - 1;
  while (low < high) {
    const middle = (low + high) >> 1;
    if (list.upTo[middle] < pick) low = middle + 1; else high = middle;
  }
  const o = low * 6, t = next(), e = list.ends;
  const k = e[o + 2] + (e[o + 5] - e[o + 2]) * t;
  const thick = .008;
  return [(e[o] + (e[o + 3] - e[o]) * t) / k + (next() - .5) * thick, (e[o + 1] + (e[o + 4] - e[o + 1]) * t) / k + (next() - .5) * thick,
    EYE - EYE / k + (next() - .5) * thick, material];
}

const RAILS = [-.70, .05, .20, 1.00, 1.15, 1.95];
const FRAMES = [-11.8, -9.6, -7.4, -5.2, -3.0, -.8, 1.4];
const NEAR = 2.2;
// The floor grid's cell. garden.sky.glsl draws the same grid faintly: keep the two alike.
const CELL = .36;

const floorWires = wires(add => {
  for (let i = -10; i <= 10; i++) add(i * CELL, FLOOR, BACK, i * CELL, FLOOR, NEAR);
  for (let j = 0; j <= 45; j++) {
    const z = BACK + j * CELL, k = EYE / (EYE - z);
    // Far rows lie almost on top of each other: give them fewer grains.
    add(-WALL, FLOOR, z, WALL, FLOOR, z, Math.min(1, Math.max(.12, 6.75 * k * k)));
  }
});

const courtWires = wires(add => {
  const y = FLOOR + .004;
  const ring = (cz: number, r: number, weight: number) => {
    for (let i = 0; i < 64; i++) {
      const a = i / 64 * TAU, b = (i + 1) / 64 * TAU;
      add(Math.cos(a) * r, y, cz + Math.sin(a) * r, Math.cos(b) * r, y, cz + Math.sin(b) * r, weight);
    }
  };
  // The basketball court: side lines, the far end line, the middle line and its circle.
  add(-3, y, -13, -3, y, NEAR); add(3, y, -13, 3, y, NEAR); add(-3, y, -13, 3, y, -13);
  add(-3, y, -5.5, 3, y, -5.5, 1.3);
  ring(-5.5, 1.35, 1.5);
  // The key at our end and the one at the far end.
  add(-1.05, y, -1.1, -1.05, y, NEAR); add(1.05, y, -1.1, 1.05, y, NEAR); add(-1.05, y, -1.1, 1.05, y, -1.1);
  ring(-1.1, 1.05, 1);
  add(-1.05, y, -13, -1.05, y, -9.9); add(1.05, y, -13, 1.05, y, -9.9); add(-1.05, y, -9.9, 1.05, y, -9.9);
  ring(-9.9, 1.05, 1);
  // A second, smaller court painted over the first, as school gyms have.
  add(-1.9, y, -10.8, -1.9, y, -.4, .7); add(1.9, y, -10.8, 1.9, y, -.4, .7); add(-1.9, y, -10.8, 1.9, y, -10.8, .7);
  add(0, y, -5.5, 0, y, NEAR, .7);
});

const latticeWires = wires(add => {
  for (const side of [-1, 1]) {
    const x = side * WALL;
    for (const y of [FLOOR, ...RAILS, CEIL]) add(x, y, BACK, x, y, NEAR);
    for (const z of FRAMES) add(x, FLOOR, z, x, CEIL, z);
    // A zigzag of braces between the upper rails.
    for (let i = 0; i + 1 < FRAMES.length; i++) add(x, i % 2 ? 1.15 : 1.95, FRAMES[i], x, i % 2 ? 1.95 : 1.15, FRAMES[i + 1], .7);
  }
  for (const z of FRAMES) add(-WALL, CEIL, z, WALL, CEIL, z, .9);
  for (const x of [-2.4, -1.2, 0, 1.2, 2.4]) add(x, CEIL, BACK, x, CEIL, NEAR, .9);
  for (const y of [FLOOR, ...RAILS, CEIL]) add(-WALL, y, BACK, WALL, y, BACK, .8);
  for (let i = -4; i <= 4; i++) add(i * .9, FLOOR, BACK, i * .9, CEIL, BACK, .8);
});

// ---- The tendrils. Those that stay far away are short on the screen and get fewer grains; every third is a trunk.
const tendrilPick: number[] = [];
for (let id = 0; id < TENDRILS; id++) {
  const kind = id % 6, share = (kind === 0 ? 4 : kind === 4 ? 17 : kind === 2 || kind === 5 ? 11 : 9) * (id % 3 === 1 ? 1.8 : 1);
  for (let i = 0; i < share; i++) tendrilPick.push(id);
}

function tendrilPoint(next: () => number): ParticlePoint {
  const id = tendrilPick[Math.floor(next() * tendrilPick.length)];
  const part = next();
  const branch = part < .64 ? 0 : part < .83 ? 1 : part < .95 ? 2 : 3;
  // Most grains make the bright core (the inner third); the rest are a wide, dim sheath of blue around it.
  const across = next() < .28 ? next() * 2 - 1 : ((next() + next() + next()) / 1.5 - 1) * .34;
  return [next(), across, id + branch * .25 + .05, 4 + Math.min(.99, Math.abs(across))];
}

// ---- The mass: an upside-down jellyfish. Three skirts, widest at the crown and narrowing downward, whose hems
// hang in ruffled lappets; a ribbed column under them and frilled oral arms hanging from it.
const LAPPETS = [5, 4, 4];

function massPoint(next: () => number): ParticlePoint {
  const part = next(), around = next() * TAU;
  if (part < .70) {
    const pick = next();
    const tier = pick < .42 ? 0 : pick < .74 ? 1 : 2;
    // The pale hem.
    if (part >= .50) return [around, 1 - .09 * next() ** 2, tier, 7];
    // The cloth is fuller toward the hem and dark in the creases between the lappets and in ten folds running
    // down the bell.
    const down = next() ** .6, lappet = Math.abs(Math.sin(around * LAPPETS[tier] / 2));
    const fold = .55 + .45 * Math.abs(Math.sin(around * 5 + tier));
    return [around, down, tier, 6 + Math.min(.99, Math.min(1, lappet / .30) ** 1.5 * (.35 + .65 * down) * fold)];
  }
  if (part < .82) {
    // The column: most of it gathered into ribs.
    const rib = next() < .6 ? Math.round(around / TAU * 10) / 10 * TAU + (next() - .5) * .06 : around;
    return [rib, next(), 3, 16];
  }
  if (part < .92) {
    // The disc where the mass opens, under the column: sixteen spokes from the middle, and a rim of twelve small
    // ovals. q.x angle (or oval number), q.y place out along a spoke (or round an oval), q.z 0 spoke, 1 rim.
    if (next() < .55) return [Math.round(around / TAU * 16) / 16 * TAU + (next() - .5) * .03, next() ** .8, 0, 17];
    return [Math.floor(next() * 12), around, 1, 17.5];
  }
  // Seven oral arms: frilled ribbons hanging from the bottom of the column. q.x arm, q.y place down, q.z across.
  const edge = next() < .6;
  return [Math.floor(next() * 7), next(), edge ? (next() < .5 ? -1 : 1) : next() * 2 - 1, edge ? 8.5 : 8];
}

// ---- The beast, in its own units: x grows to the right (its back, off the screen), y up. It is seen from behind
// and the side, its head raised at the top left with the jaws open toward the mass, ears up, its arm bent at the
// elbow and reaching in.
//
// KEEP IN SYNC: the outline is drawn again in garden.look.glsl (which hides grains behind it) and garden.sky.glsl
// (its body and pale strokes). Both chunks hold the same block between `<garden:beast>` markers, built from the
// tables below: GARDEN_OVAL / GARDEN_OVAL_S = BODY_OVALS, GARDEN_LIMB / GARDEN_LIMB_R = BODY_LIMBS, GARDEN_GAP = GAP,
// GARDEN_TOOTH = TEETH, GARDEN_ROW_AB / GARDEN_ROW_FORM = ROWS, GARDEN_PALM = PALM and the claws (5, angles
// 2.55 + .3 i, segments .12 and .10, hook .55). Where the beast stands (gardenBeastFrame / gardenBeastSpot) is in
// all three GLSL chunks. A check that the copies agree: scratch script garden-tools/check.mjs (see the report).
type Shard = readonly [x: number, y: number, dx: number, dy: number, length: number, width: number];
type Limb = readonly [ax: number, ay: number, bx: number, by: number, ra: number, rb: number];
type Oval = readonly [cx: number, cy: number, rx: number, ry: number, scale: number];

// The torso, the shoulder hump, the back running off the screen, the head.
export const BODY_OVALS: Oval[] = [[.72, .12, .40, .58, .40], [.55, .52, .30, .24, .24], [1.25, -.05, .70, .95, .70], [.22, .76, .15, .12, .12]];
export const PALM: readonly [number, number] = [-.46, .31];
// The head's limbs come first (the outline spends more grains on them).
export const BODY_LIMBS: Limb[] = [
  [.42, .56, .26, .74, .13, .10],                                               // neck
  [.18, .78, -.20, .80, .07, .035],                                             // upper jaw, long, toward the mass
  [.15, .66, -.12, .58, .05, .025],                                             // lower jaw, dropped open
  [.27, .84, .34, 1.06, .03, .003], [.16, .85, .12, 1.07, .03, .003],           // ears, tall spikes
  [.66, -.20, .68, -.55, .32, .30],                                             // hips
  [.52, -.55, .34, -.88, .17, .13], [.34, -.88, .18, -1.30, .13, .10],          // leg
  [.42, .36, .08, .08, .11, .075],                                              // upper arm, down to the elbow
  [.08, .08, -.34, .28, .055, .085],                                            // forearm, thickening to the wrist
  [-.34, .28, PALM[0], PALM[1], .085, .075],                                    // palm
];
export const HEAD_LIMBS = 5;
// The open mouth: a wedge between the jaws, cut out of everything. Corner, then the upper and lower front points.
export const GAP: readonly (readonly [number, number])[] = [[.12, .715], [-.27, .770], [-.19, .595]];
// Six sawtooth teeth: base on a jaw's edge, tip in the gap. Drawn pale.
export const TEETH: Limb[] = [
  [-.20, .760, -.19, .700, .022, .002], [-.12, .749, -.11, .690, .022, .002], [-.04, .738, -.03, .685, .020, .002],
  [-.14, .614, -.13, .668, .020, .002], [-.07, .641, -.06, .690, .020, .002], [.00, .668, .01, .706, .016, .002],
];
// Five hooked claws, each two strokes, the second bent down.
const CLAWS: Limb[] = [];
for (let i = 0; i < 5; i++) {
  const angle = 2.55 + .3 * i, kx = PALM[0] + Math.cos(angle) * .12, ky = PALM[1] + Math.sin(angle) * .12;
  CLAWS.push([PALM[0], PALM[1], kx, ky, .024, .014], [kx, ky, kx + Math.cos(angle + .55) * .10, ky + Math.sin(angle + .55) * .10, .014, .002]);
}
// Rows of long ragged locks, top to bottom: a crest standing up along the neck and back, then four rows hanging
// down and to the left like a shaggy curtain, each row's tips lying over the roots of the next.
// Root line (ax, ay) to (bx, by), how many, which way they point, how long, how wide.
export const ROWS = [
  [.36, .88, 1.00, .70, 8, 2.20, .22, .050],
  [.34, .74, 1.00, .62, 9, 3.75, .36, .085],
  [.30, .48, 1.00, .36, 9, 3.95, .40, .080],
  [.40, .12, 1.00, .02, 8, 4.10, .36, .075],
  [.38, -.28, 1.00, -.40, 9, 4.25, .44, .080],
] as const;
function lockRow(r: number): Shard[] {
  const [ax, ay, bx, by, count, lean, length, width] = ROWS[r], seed = r * 2.3 + 1;
  return Array.from({ length: count }, (_, n) => {
    const t = (n + .5) / count, angle = lean + .35 * Math.sin(n * 1.7 + seed);
    return [ax + (bx - ax) * t + .03 * Math.sin(n * 3.1 + seed), ay + (by - ay) * t + .03 * Math.cos(n * 2.3 + seed), Math.cos(angle), Math.sin(angle),
      length * (.72 + .28 * (1 + Math.sin(n * 2.399 + seed))), width * (.85 + .15 * Math.sin(n * 3.7 + seed))] as const;
  });
}
const LOCKS = ROWS.map((_, r) => lockRow(r));
const COAT = LOCKS.flat();

function shardDistance(x: number, y: number, [sx, sy, dx, dy, length, width]: Shard) {
  const ex = x - sx, ey = y - sy, u = ex * dx + ey * dy, v = Math.abs(ey * dx - ex * dy);
  return Math.max(-u - .10, (v - width * (1 - u / length)) * .94);
}
function limbDistance(x: number, y: number, [ax, ay, bx, by, ra, rb]: Limb) {
  const abx = bx - ax, aby = by - ay;
  const h = Math.min(1, Math.max(0, ((x - ax) * abx + (y - ay) * aby) / (abx * abx + aby * aby)));
  return Math.hypot(x - ax - abx * h, y - ay - aby * h) - (ra + (rb - ra) * h);
}
// The mouth wedge: negative inside. Each edge's distance, outward; the largest is how far out of the wedge.
export function gapDistance(x: number, y: number) {
  let d = -Infinity;
  for (let i = 0; i < 3; i++) {
    const [ax, ay] = GAP[i], [bx, by] = GAP[(i + 1) % 3], length = Math.hypot(bx - ax, by - ay);
    // The corners go round counter-clockwise, so the outward normal is (dy, -dx).
    d = Math.max(d, ((x - ax) * (by - ay) - (y - ay) * (bx - ax)) / length);
  }
  return d;
}
const rowDistance = (x: number, y: number, r: number) => LOCKS[r].reduce((d, shard) => Math.min(d, shardDistance(x, y, shard)), Infinity);
export function beastDistance(x: number, y: number) {
  let d = Infinity;
  for (const [cx, cy, rx, ry, scale] of BODY_OVALS) d = Math.min(d, (Math.hypot((x - cx) / rx, (y - cy) / ry) - 1) * scale);
  for (const shard of COAT) d = Math.min(d, shardDistance(x, y, shard));
  for (const limb of BODY_LIMBS) d = Math.min(d, limbDistance(x, y, limb));
  for (const claw of CLAWS) d = Math.min(d, limbDistance(x, y, claw));
  return Math.max(d, -gapDistance(x, y));
}

// A place on one of a shard's two long edges (side -1 or 1), from `from` along it to its tip.
function shardEdge(next: () => number, [sx, sy, dx, dy, length, width]: Shard, side: number, from = 0): [number, number, number] {
  const t = from + (1 - from) * next(), u = length * t, v = side * width * (1 - t);
  return [sx + dx * u - dy * v, sy + dy * u + dx * v, t];
}
function limbEdge(next: () => number, [ax, ay, bx, by, ra, rb]: Limb): [number, number] {
  const h = next(), side = next() < .5 ? -1 : 1, length = Math.hypot(bx - ax, by - ay), r = ra + (rb - ra) * h;
  return [ax + (bx - ax) * h - (by - ay) / length * side * r, ay + (by - ay) * h + (bx - ax) / length * side * r];
}
// The part of the beast an eye can ever see (the eye goes left as well as right).
const seenOfBeast = (x: number, y: number) => x < 1.6 && y > -1.5;
// The light comes from the tendrils, up and to the left. An edge that faces it is drawn strongly, the others
// faintly, and the outline is broken into strokes. The result rides in `extra`.
const LIGHT_X = -.6 * .035, LIGHT_Y = .8 * .035;
const stroke = (x: number, y: number) => Math.sin(x * 31 + y * 19) > -.55 ? 1 : .25;

// Both kinds of beast grain are found by trial, which is slow: do it once, and let each grain take one from the store.
function store(count: number, seed: number, fallback: readonly [number, number, number], find: (next: () => number) => readonly [number, number, number] | null) {
  const next = random(seed), kept = new Float32Array(count * 3);
  for (let i = 0; i < count; i++) {
    let found = find(next);
    for (let tries = 0; !found && tries < 40; tries++) found = find(next);
    kept.set(found ?? fallback, i * 3);
  }
  return kept;
}
const OUTLINE_STORE = 10000, STROKE_STORE = 4000;
const outlineStore = store(OUTLINE_STORE, 0xbea57, [PALM[0], PALM[1], .5], next => {
  // A place on one part's edge that no other part covers. The head, jaws, mouth and ears get a large share.
  const pick = next();
  let x: number, y: number;
  if (pick < .46) [x, y] = shardEdge(next, COAT[Math.floor(next() * COAT.length)], next() < .5 ? -1 : 1);
  else if (pick < .52) {
    const angle = next() * TAU, [cx, cy, rx, ry] = BODY_OVALS[Math.floor(next() * BODY_OVALS.length)];
    [x, y] = [cx + rx * Math.cos(angle), cy + ry * Math.sin(angle)];
  } else if (pick < .60) {
    const i = Math.floor(next() * 3), [ax, ay] = GAP[i], [bx, by] = GAP[(i + 1) % 3], t = next();
    [x, y] = [ax + (bx - ax) * t, ay + (by - ay) * t];
  } else if (pick < .80) [x, y] = limbEdge(next, BODY_LIMBS[Math.floor(next() * HEAD_LIMBS)]);
  else [x, y] = limbEdge(next, BODY_LIMBS[Math.floor(next() * BODY_LIMBS.length)]);
  if (!seenOfBeast(x, y) || Math.abs(beastDistance(x, y)) > .012) return null;
  const facing = beastDistance(x + LIGHT_X, y + LIGHT_Y) > .006 ? 1 : .22;
  // Unlit edges are mostly left out: the dark side of the beast melts into the dark.
  if (facing < .5 && next() < .6) return null;
  return [x, y, Math.min(.99, facing * stroke(x, y))];
});
const strokeStore = store(STROKE_STORE, 0xf0e2, [.6, .3, .1], next => {
  // The lit edge of a lock that lies inside the body, where no lock of a row above covers it: only the outer part
  // of the lock, so each stroke is one long line running out to the tip, brightest where it starts.
  const r = Math.floor(next() * LOCKS.length), row = LOCKS[r];
  const [x, y, t] = shardEdge(next, row[Math.floor(next() * row.length)], next() < .5 ? -1 : 1, .35);
  if (!seenOfBeast(x, y) || beastDistance(x, y) > -.03) return null;
  if (Math.abs(rowDistance(x, y, r)) > .012 || rowDistance(x + LIGHT_X, y + LIGHT_Y, r) < .006) return null;
  for (let above = 0; above < r; above++) if (rowDistance(x, y, above) < -.004) return null;
  return [x, y, Math.min(.99, .95 - .55 * (t - .35) / .65)];
});

function beastPoint(next: () => number): ParticlePoint {
  const part = next(), depth = (next() - .5) * .03;
  if (part < .60) {
    const o = Math.floor(next() * OUTLINE_STORE) * 3;
    return [outlineStore[o] + (next() - .5) * .008, outlineStore[o + 1] + (next() - .5) * .008, depth, 10 + outlineStore[o + 2]];
  }
  if (part < .80) {
    const o = Math.floor(next() * STROKE_STORE) * 3;
    return [strokeStore[o] + (next() - .5) * .006, strokeStore[o + 1] + (next() - .5) * .006, depth, 11 + strokeStore[o + 2]];
  }
  if (part < .91) {
    const [x, y] = limbEdge(next, CLAWS[Math.floor(next() * CLAWS.length)]);
    return [x, y, depth, 12];
  }
  // The teeth: filled, pale. extra .5 tells them from the claws.
  const [ax, ay, bx, by, ra, rb] = TEETH[Math.floor(next() * TEETH.length)], h = next(), length = Math.hypot(bx - ax, by - ay);
  const across = (next() * 2 - 1) * (ra + (rb - ra) * h);
  return [ax + (bx - ax) * h - (by - ay) / length * across, ay + (by - ay) * h + (bx - ax) / length * across, depth, 12.5];
}

// ---- The figure crouching in front of the mass, measured from its feet: torso bent forward, one knee up and
// the other down, one hand on the floor, spiky hair. Mostly a thin rim: garden.sky.glsl fills it with shadow and
// garden.look.glsl hides the wires behind it. KEEP IN SYNC with gardenFigure in both chunks.
const FIGURE_HEAD: readonly [number, number, number] = [.05, .29, .045];
const FIGURE_LIMBS: Limb[] = [
  [-.04, .11, .05, .24, .050, .045],                                            // torso, 35 degrees forward
  [-.04, .10, .08, .15, .038, .036], [.08, .15, .09, .015, .032, .028],         // the knee that is up
  [-.04, .09, -.03, .02, .038, .034], [-.03, .02, -.15, .015, .030, .024],      // the knee that is down
  [.05, .23, .11, .12, .022, .020], [.11, .12, .14, .01, .020, .018],           // the arm down to the floor
  [.03, .22, .10, .17, .020, .018],                                             // the arm on the knee
];
for (let i = 0; i < 6; i++) {
  const angle = .45 + .44 * i;
  FIGURE_LIMBS.push([FIGURE_HEAD[0] + Math.cos(angle) * .03, FIGURE_HEAD[1] + Math.sin(angle) * .03,
    FIGURE_HEAD[0] + Math.cos(angle) * .115, FIGURE_HEAD[1] + Math.sin(angle) * .115, .022, .002]);
}
function figureDistance(x: number, y: number) {
  let d = Math.hypot(x - FIGURE_HEAD[0], y - FIGURE_HEAD[1]) - FIGURE_HEAD[2];
  for (const limb of FIGURE_LIMBS) d = Math.min(d, limbDistance(x, y, limb));
  return d;
}
const FIGURE_STORE = 2500;
const figureStore = store(FIGURE_STORE, 0xf16, [0, .15, 0], next => {
  if (next() < .88) {
    // The rim: a place on one part's edge that no other part covers.
    let x: number, y: number;
    const pick = Math.floor(next() * (FIGURE_LIMBS.length + 2));
    if (pick >= FIGURE_LIMBS.length) {
      const angle = next() * TAU;
      [x, y] = [FIGURE_HEAD[0] + Math.cos(angle) * FIGURE_HEAD[2], FIGURE_HEAD[1] + Math.sin(angle) * FIGURE_HEAD[2]];
    } else [x, y] = limbEdge(next, FIGURE_LIMBS[pick]);
    return Math.abs(figureDistance(x, y)) < .004 ? [x, y, .5] : null;
  }
  const x = -.18 + .36 * next(), y = .42 * next();
  return figureDistance(x, y) < -.008 ? [x, y, 0] : null;
});
function figurePoint(next: () => number): ParticlePoint {
  const o = Math.floor(next() * FIGURE_STORE) * 3;
  return [figureStore[o] + (next() - .5) * .004, figureStore[o + 1] + (next() - .5) * .004, (next() - .5) * .04, 13 + figureStore[o + 2]];
}

export function gardenPoint(next: () => number, slot: number): ParticlePoint {
  if (slot < .090) return onWire(floorWires, next, 1);
  if (slot < .140) return onWire(courtWires, next, 2);
  if (slot < .240) return onWire(latticeWires, next, 3);
  if (slot < .675) return tendrilPoint(next);
  if (slot < .795) return massPoint(next);
  if (slot < .845) {
    // The tentacle: skin, the sheen along its top, and a wide soft glow around it.
    const kind = next();
    return [next(), next() * TAU, next(), kind < .22 ? 9.5 : kind < .42 ? 9.75 : 9];
  }
  if (slot < .930) return beastPoint(next);
  if (slot < .938) return figurePoint(next);
  if (slot < .970) {
    // Pools of shadow (0 to 3) and the streams that creep from them along the floor toward the mass (4 to 6).
    const pick = next();
    return [(next() * 2 - 1) * Math.PI, next(), pick < .40 ? 0 : pick < .52 ? 1 : pick < .64 ? 2 : pick < .76 ? 3 : pick < .84 ? 4 : pick < .92 ? 5 : 6, 14];
  }
  if (slot < .986) return [(next() * 2 - 1) * 2.7, next(), .28 + 2.3 * next() ** 1.6, 15];
  const reach = next() ** 1.5, angle = next() * TAU;
  return [Math.floor(next() * FLARES), Math.cos(angle) * reach, Math.sin(angle) * reach, 5];
}
