import { random, type ParticlePoint } from '../seeds.ts';

// 복마어주자 (伏魔御廚子): a horned shrine with a maw of teeth, standing on a dark mound in still teal water that
// mirrors it whole, under a black sky marbled with red cloud. The shrine stands far back from the screen; skull
// heaps, loose skulls, ripples and embers lie between it and the eye, and a few bones sit right under the eye.
//
// Materials (the whole number) and what x, y, z hold:
//    1 timber: pillars, beams, lintel, brackets, rafters     x, height above the waterline, depth
//    2 roof tiles, the eave's gold lip, the gold bracket tier, "
//      the carved gold curls and twigs at the heads of the posts
//    9 the side walls that run back from the posts: only      "
//      shown when the eye moves aside (a lattice seen in parallax)
//    3 green ridge, gable and finial                          "
//    4 the round emblem in the gable                          "
//    5 teeth and gums of the great maw and the side mouths    "
//    6 the four horns                                         "
//    7 the mound under the shrine (skull bumps, curls, foam)  "
//    8 the small figure standing in the maw                   "
//   10 rings leaving the island          place round the ring (0 to 1), phase of the ring, 0
//   11 ripples scattered over the lake   place round the ring (0 to 1), which of three rings (0, 1/3, 2/3), site
//   12 glints on the swell               across the screen (-1 to 1), 0, depth of the swell line
//   13 skull heaps that stay on a phone  x from the middle of its bone, height above the water, depth (see below)
//   14 the two bones under the eye that stay on a phone      "
//   19 the other heaps and the loose skulls (gone on a phone) "
//   20 the other bones under the eye (gone on a phone)        "
//      (the depth of 13, 14, 19 and 20 also carries where the bone stands)
//   15 rising embers                     across the screen (-1 to 1; 3 + x for those over the island), phase, depth
//   16 cuts                              along the cut (-1 to 1), thickness (-1 to 1), lane (0, 1, 2);
//                                        the fraction is the lane / 10, so the look chunk knows its clock
//   17 red motes deep in the cloud       x, y, depth (x and y as the resting eye sees them)
//   18 shimmer along the far shore       across the screen (-1 to 1), height, 0
// Fraction: for 1 to 9, 13, 14, 19 and 20 a shade from 0 (dim) to .45 (hot), plus .5 when the grain belongs to the mirror
// image in the water.
// x and heights of 1 to 9, 13, 14 and 17 are where the grain should appear to the resting eye on a wide screen; the
// field chunk divides by the perspective of its depth, so the picture stays composed while its layers sit at
// different depths and slide against each other when the eye moves.
// Bones (13, 14, 19, 20): z is the depth in steps of 1/32, and its remainder says where the skull's middle rests (x from
// -2.5 to 2.5), so that on a narrow screen a whole skull can step inward without being squeezed.

const TAU = Math.PI * 2;
// The same three numbers stand at the top of the field and sky chunks (keep them in sync): the shrine's depth, the
// waterline on screen, and how fast the lake falls away toward the viewer. On a wide screen the GLSL lifts the
// waterline to +.03 and draws the shrine at 94%; on an upright phone it lifts it to +.09 and draws the shrine at 84%
// (so the mirrored gable and emblem clear the title in both). The sampler only uses the waterline to space the
// swell lines, where that makes no visible difference.
//
// Numbers repeated in the GLSL chunks (the shader cannot import them; check all three files after changing any):
//   SHRINE_Z -5, TILT .039, waterline and fit      field: shrineLine/shrineFit, sky: shrineSkyLine/shrineSkyFit,
//                                                  look: shrineLookFit
//   roof(): half-width .47, lip .515, slope .110,  field: shrineBehindRoof, sky: shrineBody
//     corner lift .07; gable foot .632, peak +.2,
//     emblem .700
//   HORNS (base, bend, tip, width)                 sky: shrineSky (the two shrineHorn calls)
//   HEAPS, NEAR                                    field: SHRINE_HEAPS, SHRINE_NEAR; sky: SHRINE_SKY_HEAPS/NEAR
//   moundTop, the maw's gums, pillar x .200        sky: shrineBody
//   the cuts' clock (.7 s beat, lane offsets)       field: shrineCutClock, look: material 16
// A quick check: grep -n "\.470\|\.515\|\.632\|\.700" src/domains/shrine.*
export const SHRINE_Z = -5, WATERLINE = -.02, TILT = .039;
export const RIPPLE_SITES = 16, CUT_LANES = 3;

const perspective = (z: number) => 3.5 / (3.5 - z);
const lake = (z: number) => WATERLINE / perspective(SHRINE_Z) - TILT * (z - SHRINE_Z);

type Next = () => number;
type Spot = [number, number, number, number];
const either = (next: Next) => (next() < .5 ? -1 : 1);

// ---- bones ----

// A skull from the front inside a unit circle, without its lower jaw: x, y and a shade. Lit from above: a bright
// crown, a face that darkens downward, a row of upper teeth; the sockets under a slanting brow and the nose stay empty.
const skullWidth = (y: number) => (y >= .15 ? Math.sqrt(Math.max(0, 1 - ((y - .15) / .85) ** 2)) : y > -.55 ? 1 - .36 * ((.15 - y) / .7) ** 1.3 : .50);
// `bold` widens the sockets, for skulls so small on screen that ordinary sockets would fill in.
function skullHole(x: number, y: number, bold = 1) {
  const a = Math.abs(x), ex = (a - .40) / (.28 * bold), ey = (y - .02) / (.25 * bold);
  if (ex * ex + ey * ey < 1 && y < .13 + .30 * (a - .2)) return true;
  return y < -.16 && y > -.46 && a < .13 * (-.16 - y) / .30;
}
// Heaped skulls are small on screen, so they spend fewer grains on the crown and light the face more: the two
// sockets then read as dark holes in a pale face instead of a dark ball with a bright rim.
function skull(next: Next, rimShare = .24, face = 0, bold = 1): [number, number, number] {
  const kind = next() * (1 - .24 + rimShare) + (.24 - rimShare);
  if (kind < .24) {
    // The crown's rim, brightest at the top.
    const a = next() * Math.PI, s = Math.sin(a), inside = 1 - .12 * next() * next();
    return [Math.cos(a) * inside, .15 + s * .85 * inside, .14 + .28 * s * s];
  }
  if (kind < .32) {
    // Cheeks, down to the teeth.
    const y = .15 - .90 * next();
    return [either(next) * skullWidth(y), y, .09 + face];
  }
  if (kind < .39) {
    // Upper teeth, with gaps.
    const column = Math.floor(next() * 7) - 3;
    return [column / 3 * .40 + (next() - .5) * .07, -.57 - .19 * next() * (column % 2 ? 1 : .8), .15];
  }
  if (kind < .46) {
    // The rims of the sockets catch a little light.
    const a = next() * TAU, x = .40 + Math.cos(a) * .30 * bold, y = Math.min(.02 + Math.sin(a) * .27 * bold, .15 + .30 * (x - .2));
    return [either(next) * x, y, .13];
  }
  for (let tries = 0; tries < 6; tries++) {
    const y = 1 - 1.56 * next() ** 1.2, x = (next() * 2 - 1) * skullWidth(y);
    if (skullHole(x, y, bold)) continue;
    return [x, y, .09 + face + .19 * Math.max(0, Math.min(1, (y + .45) / 1.4)) ** 1.2];
  }
  return [0, .8, .14];
}

const OX_FACE: [number, number][] = [[0, .60], [.52, .50], [.46, .0], [.25, -.92], [0, -1.05]];
// An ox skull from the front: a long face between two horns that sweep out and up.
function oxSkull(next: Next): [number, number, number] {
  const kind = next(), side = either(next);
  if (kind < .40) {
    const t = next(), a = 1 - t, w = .12 * a + .014;
    const rim = next() < .42;
    return [side * (a * a * .45 + 2 * a * t * 1.55 + t * t * 1.42 + (next() - .5) * w * .5),
      a * a * .50 + 2 * a * t * .36 + t * t * 1.30 + (rim ? .5 : next() - .5) * w * 1.6, rim ? .36 : .15];
  }
  if (kind < .48) {
    const at = next() * (OX_FACE.length - 1), i = Math.floor(at), f = at - i;
    return [side * (OX_FACE[i][0] + (OX_FACE[i + 1][0] - OX_FACE[i][0]) * f), OX_FACE[i][1] + (OX_FACE[i + 1][1] - OX_FACE[i][1]) * f, .08 + .14 * Math.max(0, OX_FACE[i][1] + .4)];
  }
  for (let tries = 0; tries < 6; tries++) {
    const y = .56 - 1.56 * next(), reach = y > 0 ? .49 : .46 + y * .22;
    const x = (next() * 2 - 1) * reach;
    // Two deep sockets and a long dark nose cavity.
    if (Math.hypot(Math.abs(x) - .28, y - .14) < .17 || (Math.abs(x) < .10 - .04 * (y + .5) && y < -.42 && y > -.95)) continue;
    return [x, y, .10 + .22 * Math.max(0, (y + .6) / 1.2)];
  }
  return [0, .3, .15];
}

// A long bone from the side: a shaft with a knob at each end, lit from above. x runs along it (-1.2 to 1.2).
function longBone(next: Next): [number, number, number] {
  const kind = next();
  if (kind < .34) {
    // The knobs: two small lobes at each end.
    const end = either(next), lobe = either(next), a = next() * TAU, r = .20 * Math.sqrt(next());
    const y = lobe * .10 + Math.sin(a) * r;
    return [end * 1.12 + Math.cos(a) * r, y, .12 + .16 * Math.max(0, y + .2)];
  }
  const x = (next() * 2 - 1) * 1.05, edge = next() < .4, y = edge ? either(next) * .11 : (next() * 2 - 1) * .11;
  return [x, y, edge && y > 0 ? .30 : edge ? .10 : .15];
}
// A rib: a thin bright arc.
function rib(next: Next): [number, number, number] {
  const a = .35 + 2.3 * next(), r = 1.05 + (next() - .5) * .10;
  return [Math.cos(a) * r, Math.sin(a) * r * .75 - .45, .16 + .14 * Math.sin(a)];
}

// Kinds of bone.
const SKULL = 0, OX = 1, LONG = 2, RIB = 3;
// x where the resting eye sees it, height above the water (in the world), depth, radius (in the world), kind,
// how it leans (cosine and sine), how bright it is, whether it stands in a heap, and its material.
type Bone = { x: number; y: number; z: number; r: number; kind: number; c: number; s: number; lum: number; heaped: boolean; material: number; code: number };
// Depth is kept in steps of 1/32; the remainder of `code` carries x (see the top of the file).
const bone = (x: number, y: number, depth: number, r: number, kind: number, lean: number, lum: number, material: number, heaped = false): Bone => {
  const step = Math.floor(depth * 32), z = (step + .5) / 32;
  return { x, y, z, r, kind, c: Math.cos(lean), s: Math.sin(lean), lum, heaped, material, code: (step + Math.min(.98, Math.max(.02, x * .2 + .5))) / 32 };
};

// A few low, ragged mounds of bones stand in the lake to both sides, each farther one smaller: the lake's depth
// made visible. Rest x, depth, skulls in the bottom row, rows, whether an ox skull crowns it, and whether it stays
// on an upright phone (one per side). The field and sky chunks repeat the list as SHRINE_HEAPS / SHRINE_SKY_HEAPS:
// vec4(x, depth, skulls (negative when it goes on a phone), rows + .5 if crowned). Keep the three in sync.
export const HEAPS: [number, number, number, number, boolean, boolean][] = [
  [-1.30, -3.0, 5, 3, true, true],
  [-.92, -4.3, 3, 2, false, false],
  [1.10, -3.6, 4, 3, true, true],
  [1.62, -2.1, 3, 2, false, false],
];
const heapBones: Bone[] = (() => {
  const next = random(0x5c0116);
  const list: Bone[] = [];
  // Every bone gets grains in proportion to the room it takes on the screen.
  const add = (item: Bone, weight: number) => {
    const k = perspective(item.z), copies = Math.max(1, Math.round(weight * k * k * (item.r / .05) ** 2 / .22));
    for (let copy = 0; copy < copies; copy++) list.push(item);
  };
  for (const [cx, cz, base, rows, crowned, keep] of HEAPS) {
    const k = perspective(cz), material = keep ? 13 : 19;
    let top = 0;
    for (let row = 0; row < rows; row++) {
      // Rows of ragged width; some skulls are missing, so the mound is broken and uneven.
      const n = row === 0 ? base : Math.max(1, Math.round(base * (1 - row / rows) ** .8 + (next() - .5) * 1.4));
      for (let i = 0; i < n; i++) {
        if (row > 0 && next() < .2) continue;
        const x = (i - (n - 1) / 2 + (next() - .5) * .35) * .118;
        const y = .040 + row * .080 + (next() - .5) * .022;
        const ox = row === 0 && base >= 4 && i === 1;
        add(bone(cx + x * k, y + (ox ? .012 : 0), cz + (next() - .5) * .4 - row * .05, ox ? .066 : .064 + .008 * next(), ox ? OX : SKULL, (next() - .5) * .5, .75 + .25 * next(), material, true), 1);
        top = Math.max(top, y);
      }
    }
    // Long bones and ribs lying across the mound.
    for (let i = 0; i < 2 + Math.floor(base / 2); i++) {
      const x = (next() - .5) * base * .09;
      add(bone(cx + x * k, .025 + next() * top, cz + .15 + (next() - .5) * .3, .052, next() < .7 ? LONG : RIB, (next() - .5) * 1.4, .6 + .4 * next(), material, true), .7);
    }
    if (crowned) add(bone(cx + (next() - .5) * .06 * k, top + .075, cz - .1, .068, OX, (next() - .5) * .3, 1, material, true), 1.4);
  }
  // Loose skulls lie half sunk all over the lake, small by the far shore and large toward the viewer; the middle
  // of the lake, where the shrine is mirrored, stays clear.
  for (let i = 0; i < 12; i++) {
    const z = -4.6 + 5.4 * next() ** 1.25, k = perspective(z);
    const x = either(next) * (.62 + .10 * k + (1.35 + .9 * (1 - k)) * next());
    const kind = next() < .16 ? OX : next() < .2 ? LONG : SKULL;
    add(bone(x, (kind === OX ? .02 : -.004) + .016 * next(), z, (kind === OX ? .064 : .050) + .014 * next(), kind, (next() - .5) * 1.1, .5 + .5 * next(), 19, true), .8);
  }
  return list;
})();

// A few bones sit right under the eye, large and out of focus, low in the corners. Rest x, height above the
// water, depth, radius, whether it is an ox skull, and how it leans. The two largest (the first of each side) stay
// on an upright phone, pushed down into the corners. The field and sky chunks repeat the list as SHRINE_NEAR /
// SHRINE_SKY_NEAR (they hide what lies behind): vec4(x, height, depth, radius, negative for an ox skull). Keep in sync.
export const NEAR: [number, number, number, number, boolean, number][] = [
  [-1.56, .050, 1.95, .092, false, .16],
  [-1.22, .030, 1.45, .062, false, -.20],
  [-1.80, .020, 1.25, .058, false, .10],
  [1.62, .100, 1.85, .088, true, -.18],
  [1.20, .026, 1.40, .058, false, .22],
  [1.86, .034, 1.15, .060, false, -.12],
];
const nearBones: Bone[] = (() => {
  const list: Bone[] = [];
  NEAR.forEach(([x, y, z, r, ox, lean], i) => {
    const item = bone(x, y, z, r, ox ? OX : SKULL, lean, r > .08 ? 1 : .8, i === 0 || i === 3 ? 14 : 20), copies = Math.round((r * perspective(z) / .1) ** 2 * 3);
    for (let copy = 0; copy < copies; copy++) list.push(item);
  });
  return list;
})();

// One grain of one bone. `blur` smears it, for bones that are out of focus. What would lie under water is hidden
// (height -1).
function bonePoint(next: Next, list: Bone[], mirror: number, blur: number): ParticlePoint {
  const b = list[Math.floor(next() * list.length)];
  let [x, y, shade] = b.kind === OX ? oxSkull(next) : b.kind === LONG ? longBone(next) : b.kind === RIB ? rib(next) : b.heaped ? skull(next, .06, .12, 1.3) : skull(next, .12, .10, 1.25);
  if (blur > 0) { x += (next() + next() - 1) * blur; y += (next() + next() - 1) * blur; }
  const height = b.y + (x * b.s + y * b.c) * b.r;
  return [(x * b.c - y * b.s) * b.r * perspective(b.z), height < 0 ? -1 : height, b.code, b.material + shade * b.lum + (next() < mirror ? .5 : 0)];
}

// ---- the shrine, as the resting eye sees it: x, height above the waterline, depth, material + shade ----

// The tiled eave: u runs across (-1 to 1), v up the slope (0 at the lip, which is nearest the viewer). It is the
// crown of the picture: wide (half-width .47, far past the posts at .33), narrowing up the slope, its corners curling
// up. The GLSL chunks repeat its numbers (half-width .47, lip .515, .110 up the slope, corner lift .07) in
// shrineBehindRoof and shrineBody.
function roof(u: number, v: number): [number, number, number] {
  const a = Math.abs(u);
  return [u * (.470 - .030 * v), .515 + .110 * v + .070 * a * a * a * (1 - .3 * v), -4.2 - 1.0 * v];
}
const TILE_COLUMNS = 28, TILE_ROWS = 5, TILE_GAP = .15;

// Five rows of round tiles with a dark gap between rows. In each row the tiles run down the slope as ridges and end
// in a small round disc at the row's lower edge; every other row is shifted by half a tile.
function tiles(next: Next): Spot {
  const kind = next(), row = Math.floor(next() ** 1.25 * TILE_ROWS), shift = row % 2 ? .5 : 0;
  const low = (row + TILE_GAP) / TILE_ROWS, high = (row + 1) / TILE_ROWS;
  const column = Math.floor((next() * 2 - 1) * TILE_COLUMNS) + shift;
  let u: number, v: number, shade: number;
  if (kind < .26) {
    // The ridge of a tile, running up from its disc.
    u = (column + .5) / TILE_COLUMNS + (next() - .5) * .006;
    v = low + .05 + (high - low - .05) * next();
    shade = .24 - .02 * row;
  } else if (kind < .74) {
    // The disc at its end: a bright rim and a fill.
    const a = next() * TAU, r = next() < .45 ? 1 : Math.sqrt(next());
    u = (column + .5) / TILE_COLUMNS + Math.cos(a) * r * .40 / TILE_COLUMNS;
    v = low + .055 + Math.sin(a) * r * .050;
    shade = (r === 1 ? .42 : .30) - .045 * row;
  } else {
    // The dim tile face between the ridges.
    u = next() * 2 - 1; v = low + (high - low) * next();
    shade = .08 + .06 * (1 - v);
  }
  if (Math.abs(u) > 1) u = Math.sign(u) * (1 - .01 * next());
  const [x, h, z] = roof(u, v);
  return [x, h, z, 2 + shade];
}

function eaveEdges(next: Next): Spot {
  const kind = next(), side = either(next);
  if (kind < .62) {
    // The gold lip of the eave, a band of three lines, and its corner sweeping out and up to a point.
    const t = next(), line = Math.floor(next() * 3);
    if (t < .78) { const [x, h, z] = roof(t / .78, -.05 - .04 * line); return [side * x, h + (next() - .5) * .005, z, 2.44 - .05 * line]; }
    const s = (t - .78) / .22, [x, h, z] = roof(1, -.05), across = (next() - .5) * .020 * (1 - s) ** 1.2;
    return [side * (x + .100 * s - across * .6), h + .160 * s * s + across - .004 * line * (1 - s), z - .5 * s, 2.42];
  }
  // The green ridge along the top of the tiles, beaded, with an upturned tip.
  const t = next();
  if (t < .80) {
    const u = (Math.round(t / .80 * 38) + (next() - .5) * .5) / 38, [x, h, z] = roof(u, 1.09);
    return [side * x, h + (next() - .5) * .010, z, 3.36];
  }
  const s = (t - .80) / .20, [x, h, z] = roof(1, 1.09);
  return [side * (x + .080 * s), h + .120 * s * s + (next() - .5) * .010 * (1 - s), z, 3.42];
}

function rafters(next: Next): Spot {
  const u = Math.round((next() * 2 - 1) * 34) / 34, a = Math.abs(u);
  return [u * .455 + (next() - .5) * .004, .500 + .016 * next() + .070 * a * a * a, -4.36, 1.14];
}

// The gable sits on the ridge: its foot at .632, its peak .200 higher (the GLSL chunks repeat these heights).
const GABLE = .632, EMBLEM = .700;
const gableEdge = (t: number) => .20 * Math.max(0, 1 - t) ** 1.45;
function gable(next: Next): Spot {
  const kind = next(), side = either(next);
  if (kind < .50) {
    // Two swooping edges, beaded like the ridge, with a dimmer line inside.
    const t = Math.min(1, (Math.round(next() * 34) + (next() - .5) * .5) / 34), inner = next() < .3 ? .020 : 0;
    return [side * Math.max(0, gableEdge(t) - inner * (1 - t)) + (next() - .5) * .006, GABLE + .200 * t, -5.4, 3 + (inner ? .14 : .42)];
  }
  if (kind < .58) {
    // The finial: a small ring on the peak.
    const a = next() * TAU;
    return [Math.cos(a) * .016, GABLE + .223 + Math.sin(a) * .018, -5.4, 3.30];
  }
  // Rows of dark green tiles inside.
  for (let tries = 0; tries < 4; tries++) {
    const t = Math.floor(next() * 12) / 12 + .012 * next(), reach = gableEdge(t) - .024;
    if (reach <= 0) continue;
    const x = next() * reach, h = GABLE + .200 * t;
    if (Math.hypot(x, h - EMBLEM) < .050) continue;
    return [side * x, h, -5.4, 3.06];
  }
  return [side * .1, GABLE + .005, -5.4, 3.06];
}

function emblem(next: Next): Spot {
  const kind = next();
  if (kind < .30) {
    const a = next() * TAU;
    return [Math.cos(a) * .041, EMBLEM + Math.sin(a) * .041, -5.22, 4.30];
  }
  if (kind < .50) {
    // A pale glow filling the disc.
    const a = next() * TAU, r = Math.sqrt(next()) * .039;
    return [Math.cos(a) * r, EMBLEM + Math.sin(a) * r, -5.22, 4.08];
  }
  // Pale strokes down the face of the disc.
  const column = (Math.floor(next() * 7) - 3) / 3.3, reach = Math.sqrt(Math.max(0, 1 - column * column));
  return [column * .037 + (next() - .5) * .004, EMBLEM + (next() * 2 - 1) * reach * .036, -5.22, 4 + .16 + .28 * next()];
}

// Base, bend and tip of the horns on the right side, their depth and thickness. The sky chunk repeats them.
const HORNS = [
  { b: [.130, .645], c: [.305, .825], t: [.122, .890], z: -7.8, w: .060 },
  { b: [.268, .640], c: [.440, .805], t: [.310, .880], z: -6.8, w: .052 },
];
function horn(next: Next): Spot {
  const { b, c, t: tip, z, w } = HORNS[next() < .53 ? 0 : 1], side = either(next);
  // The curve starts a little before its base (t < 0): that part stands behind the roof and shows only when the
  // eye moves aside.
  const t = -.25 + 1.25 * next(), a = 1 - t;
  const x = a * a * b[0] + 2 * a * t * c[0] + t * t * tip[0], y = a * a * b[1] + 2 * a * t * c[1] + t * t * tip[1];
  const dx = a * (c[0] - b[0]) + t * (tip[0] - c[0]), dy = a * (c[1] - b[1]) + t * (tip[1] - c[1]), length = Math.hypot(dx, dy);
  // Heavy at the base, tapering slowly to a point: a blade more than a crescent.
  const width = w * Math.min(1, a) ** .9 + .002;
  const kind = next();
  // A pale rim on the outside of the bend, a pale lilac streak along the inside of the curve, a heavy navy body.
  const across = kind < .15 ? .84 + .16 * next() : kind < .33 ? -.30 + (next() - .5) * .22 : next() * 2 - 1;
  const shade = kind < .15 ? .40 : kind < .33 ? .32 : .12 + .06 * next();
  return [side * (x + dy / length * across * width), y - dx / length * across * width, z, 6 + shade];
}

function beams(next: Next): Spot {
  const kind = next();
  if (kind < .40) {
    // Under the eave a tier of gold brackets in two steps, standing on a thin beam.
    if (next() < .25) return [(next() * 2 - 1) * .40, .462 + (next() - .5) * .004, -4.7, 1.34];
    const i = Math.floor(next() * BRACKETS), tier = next() < .45 ? 0 : 1, w = tier ? .017 : .010;
    const cx = ((i + .5) / BRACKETS * 2 - 1) * .40, y = next();
    const edge = next() < .4;
    const x = edge ? either(next) * w : (next() * 2 - 1) * w;
    return [cx + x, .466 + tier * .016 + .013 * y, -4.62, 2 + (edge || y > .8 ? .42 : .28) - .03 * tier];
  }
  if (kind < .64) {
    const edge = next(), h = edge < .34 ? .458 : edge < .68 ? .438 : .438 + .020 * next();
    return [(next() * 2 - 1) * .275, h + (next() - .5) * .004, -4.8, 1 + (edge < .68 ? .30 : .16)];
  }
  // The lintel over the maw: a short bar that burns.
  if (kind < .86) return [(next() * 2 - 1) * .104, .410 + .024 * next(), -4.7, 1.45];
  // Brackets slanting from the lintel down to the pillars.
  const s = next(), side = either(next);
  return [side * (.104 + .074 * s), (next() < .5 ? .410 - .030 * s : .434 + .004 * s) + (next() - .5) * .004, -4.7, 1.32];
}

const BRACKETS = 15;
function rosette(next: Next): Spot {
  const a = next() * TAU, petal = .55 + .45 * Math.abs(Math.cos(a * 2.5));
  const r = .042 * petal * (next() < .5 ? 1 : Math.sqrt(next()));
  return [either(next) * .200 + Math.cos(a) * r, .450 + Math.sin(a) * r, -4.62, 1.34];
}

const PILLAR = .200, PILLAR_HALF = .030;
function pillars(next: Next): Spot {
  const side = either(next), across = next();
  if (across < .11) {
    // A second pair stands at the back of the hall: seen just inside the front pair, they part from it as the eye moves.
    const edge = next() < .6 ? either(next) * .011 : (next() - .5) * .022;
    return [side * .164 + edge, .100 + .330 * next(), -6.3, 1.12];
  }
  if (across < .17) return [side * PILLAR + (next() - .5) * .086, .082 + .018 * next(), -4.7, 1.26];
  if (across < .45) {
    // Two bright edges.
    return [side * PILLAR + either(next) * PILLAR_HALF + (next() - .5) * .003, .090 + .345 * next(), -4.7, 1.32];
  }
  // The face between them, hottest down the middle.
  const dx = (next() + next() - 1) * PILLAR_HALF;
  return [side * PILLAR + dx, .090 + .345 * next(), -4.7, 1 + .20 + .25 * (1 - Math.abs(dx) / PILLAR_HALF)];
}

// The outer posts are not drawn as lines: the edges of the hall dissolve into ornament. At the head of each post
// a cluster of carved gold curls spreads under the eave, gold twigs climb beside it, and dim green leaves sit
// among the twigs.
const POST_CURLS: [number, number, number][] = [[.330, .452, .026], [.298, .428, .018], [.364, .430, .020], [.316, .392, .016], [.352, .388, .018], [.336, .348, .014], [.392, .462, .016]];
function posts(next: Next): Spot {
  const side = either(next), kind = next();
  if (kind < .42) {
    const [cx, cy, r0] = POST_CURLS[Math.floor(next() * POST_CURLS.length)], t = next(), a = t * 8.4 + cx * 50, r = r0 * (.15 + .85 * t);
    return [side * (cx + Math.cos(a) * r), cy + Math.sin(a) * r * .85, -5.05, 2.30 + .14 * t];
  }
  const twig = Math.floor(next() * 8), t = next();
  const x0 = .330 + .016 * ((twig * 3) % 5 - 2), h0 = .11 + .036 * twig, lean = (twig % 2 ? 1 : -.7) * .05;
  const x = x0 + lean * t + .022 * t * t, h = h0 + .085 * t;
  if (kind < .74) return [side * x + (next() - .5) * .004, h, -5.05, 2.34];
  // Leaves: small dim green ovals off the twigs.
  const a = next() * TAU, r = Math.sqrt(next());
  return [side * (x + (next() < .5 ? .010 : -.010) + Math.cos(a) * r * .008), h + Math.sin(a) * r * .005, -5.05, 3.04 + .04 * r];
}

// The hall's side walls run straight back from the posts. The resting eye sees them edge on, as one line behind
// each post; when it moves aside, the wall on that side opens into a lattice of rails and studs.
// They are material 9: the field chunk shows them only while the eye stands aside, so at rest the hall has no frame.
function sideWall(next: Next): Spot {
  const side = either(next), kind = next(), back = -7.2, run = back + 5.25;
  // Top and bottom rails, two fainter ones between, studs and the corner post at the back.
  if (kind < .30) return [side * .332, (next() < .5 ? .095 : .497) + (next() - .5) * .007, -5.25 + run * next(), 9.20];
  if (kind < .48) return [side * .332, (next() < .5 ? .23 : .36) + (next() - .5) * .006, -5.25 + run * next(), 9.12];
  if (kind < .74) return [side * .332 + (next() - .5) * .004, .09 + .405 * next(), -5.25 + run * (Math.floor(next() * 4) + 1) / 5, 9.13];
  return [side * .332 + (next() - .5) * .004, .09 + .405 * next(), back, 9.26];
}

// Gums of the great maw: a tall arch above (a runs from 0 to pi), a shallow jaw below (u from -1 to 1).
const archGum = (a: number): [number, number] => {
  const c = Math.cos(a), s = Math.sin(a);
  return [.114 * Math.sign(c) * Math.abs(c) ** .62, .262 + .134 * s ** .72];
};
const jawGum = (u: number): [number, number] => [u * .110, .100 + .052 * Math.abs(u) ** 2.2];
// Each tooth: where it stands on the gum, the gum's direction there, where it points, how long and how wide it is.
type Fang = [number, number, number, number, number, number, number, number];
const fangs = (count: number, gum: (t: number) => [number, number], from: number, to: number, aim: [number, number], width: number, length: (i: number) => number): Fang[] =>
  Array.from({ length: count }, (_, i) => {
    const t = from + (to - from) * (i + .5) / count, [x, y] = gum(t), [x1, y1] = gum(t + .01), run = Math.hypot(x1 - x, y1 - y);
    const dx = aim[0] - x, dy = aim[1] - y, reach = Math.hypot(dx, dy);
    return [x, y, (x1 - x) / run, (y1 - y) / run, dx / reach, dy / reach, length(i), width * (.88 + .24 * ((i * 7) % 5) / 4)];
  });
const UPPER = fangs(11, archGum, .10, Math.PI - .10, [0, .215], .0142, i => (i === 3 || i === 7 ? .052 : .034 + .008 * (i % 2)));
const LOWER = fangs(9, jawGum, -1, 1, [0, .42], .0116, i => (i === 1 || i === 7 ? .066 : .046 + .010 * (i % 2)));
const SIDE_UPPER = fangs(5, a => [.050 * Math.cos(a), .214 + .090 * Math.sin(a) ** .8], .25, Math.PI - .25, [0, .19], .0090, i => .028 + .008 * (i % 2));
const SIDE_LOWER = fangs(5, u => [u * .050, .124 + .036 * u * u], -1, 1, [0, .34], .0088, i => .034 + .010 * (i % 2));

// One tooth: a blunt peg standing on the gum, solid, with a brighter outline and tip.
function tooth(next: Next, [gx, gy, tx, ty, dx, dy, length, base]: Fang, z: number, bright: number): Spot {
  const outline = next() < .34;
  for (let tries = 0; tries < 5; tries++) {
    const t = next(), reach = t < .6 ? 1 - .22 * t / .6 : .78 * Math.sqrt(Math.max(0, 1 - ((t - .6) / .4) ** 2));
    const across = outline ? either(next) * reach : next() * 2 - 1;
    if (Math.abs(across) > reach) continue;
    return [gx + tx * across * base + dx * length * t, gy + ty * across * base + dy * length * t, z, 5 + bright * ((outline ? .26 : .15) + .19 * t)];
  }
  return [gx + dx * length * .5, gy + dy * length * .5, z, 5 + bright * .25];
}

// The great maw between the pillars: an arch of teeth above, a jaw of teeth below, nothing inside.
function maw(next: Next): Spot {
  const upper = next() < .53, z = upper ? -5.9 : -5.5;
  if (next() < .16) {
    // The gums themselves: a dim blue band behind the roots of the teeth.
    const [x, y] = upper ? archGum(next() * Math.PI) : jawGum(next() * 2 - 1), out = .2 + 1.2 * next();
    return upper ? [x * (1 + .09 * out), y + .012 * out * Math.max(0, (y - .262) / .134), z, 5.04] : [x * 1.02, y - .010 * out, z, 5.04];
  }
  return upper ? tooth(next, UPPER[Math.floor(next() * UPPER.length)], z, 1) : tooth(next, LOWER[Math.floor(next() * LOWER.length)], z, 1);
}

// A smaller mouth out on each side, between pillar and post.
function sideMouth(next: Next): Spot {
  const side = either(next), z = -5.6;
  const spot = next() < .5 ? tooth(next, SIDE_UPPER[Math.floor(next() * SIDE_UPPER.length)], z, .78) : tooth(next, SIDE_LOWER[Math.floor(next() * SIDE_LOWER.length)], z, .78);
  return [side * (.268 + spot[0]), spot[1], z, spot[3]];
}

// The dark mound that carries the shrine: .12 high, a little lower between the pillars where the jaw stands.
// The sky chunk repeats this profile in shrineBody.
const moundTop = (x: number) => .12 * Math.max(0, 1 - Math.abs(x / .40) ** 2.3) ** .6 * (1 - .22 * Math.exp(-((x / .10) ** 2)));
const moundBumps: [number, number, number, number][] = (() => {
  const next = random(0xb0a7), list: [number, number, number, number][] = [];
  for (let i = 0; i < 54; i++) {
    const x = (next() * 2 - 1) * .37, r = .014 + .015 * next();
    const y = Math.max(r * .6, (moundTop(x) - r * .7) * next() ** .5);
    list.push([x, y, -4.2 - 1.0 * y / .12, r]);
  }
  return list;
})();
const MOUND_CURLS: [number, number][] = [[-.30, .060], [-.105, .090], [0, .094], [.105, .090], [.30, .060], [-.36, .024], [.36, .024]];

function mound(next: Next): Spot {
  const kind = next();
  if (kind < .46) {
    // Skulls heaped into the mound, lit from above.
    const [bx, by, bz, r] = moundBumps[Math.floor(next() * moundBumps.length)], [x, y, shade] = skull(next, .30, .02);
    return [bx + x * r, Math.max(.002, by + y * r), bz, 7 + shade * (.55 + .6 * by / .12)];
  }
  if (kind < .68) {
    // A dim teal-grey rim along its top.
    const x = (next() * 2 - 1) * .40;
    return [x, moundTop(x) * (1 + .10 * Math.sin(x * 83) + .06 * Math.sin(x * 211)) + (next() - .5) * .006, -5.1, 7.25];
  }
  if (kind < .84) {
    // Pale curls like breaking water, round the feet of the pillars.
    const [cx, cy] = MOUND_CURLS[Math.floor(next() * MOUND_CURLS.length)], t = next(), a = t * 7.2 + cx * 40, r = .004 + .024 * t;
    return [cx + Math.cos(a) * r, Math.max(.002, cy + Math.sin(a) * r * .8), -4.4, 7.40];
  }
  // Foam where the mound meets the water.
  return [(next() * 2 - 1) * .43, .008 * next() * next(), -4.15, 7.30];
}

// A small pale figure standing in the maw, in front of the lower teeth: a plain silhouette (head, shoulders, a
// robe widening to the hem), brighter along its outline.
function figure(next: Next): Spot {
  const part = next();
  if (part < .16) { const a = next() * TAU, r = (next() < .4 ? 1 : Math.sqrt(next())) * .0105; return [Math.cos(a) * r, .236 + Math.sin(a) * r * 1.15, -5.3, 8.4]; }
  if (part < .20) return [(next() - .5) * .008, .218 + .008 * next(), -5.3, 8.3];
  const t = next(), half = .022 + .008 * t, edge = next() < .35;
  const x = edge ? either(next) * half : (next() * 2 - 1) * half * .95;
  // Shoulders rounded off at the top.
  const y = .214 - .118 * t - (t < .06 ? (Math.abs(x) / half) ** 4 * .010 : 0);
  return [x, y, -5.3, edge ? 8.4 : 8.3];
}

function shrinePart(next: Next): Spot {
  const part = next();
  if (part < .172) return tiles(next);
  if (part < .255) return eaveEdges(next);
  if (part < .280) return rafters(next);
  if (part < .340) return gable(next);
  if (part < .366) return emblem(next);
  if (part < .486) return horn(next);
  if (part < .571) return beams(next);
  if (part < .599) return rosette(next);
  if (part < .741) return pillars(next);
  if (part < .757) return posts(next);
  if (part < .771) return sideWall(next);
  if (part < .870) return maw(next);
  if (part < .916) return sideMouth(next);
  // The small figure in the maw (material 8) was taken out on 2026-11-22; its grains go to the mound.
  return mound(next);
}

// ---- the lake, the air ----

// Depth of the point of the lake that the resting eye sees at height y on the screen.
function lakeDepth(y: number) {
  let near = 2.7, far = SHRINE_Z;
  for (let step = 0; step < 18; step++) {
    const z = (near + far) / 2;
    if (lake(z) * perspective(z) > y) far = z; else near = z;
  }
  return (near + far) / 2;
}
// Swell lines across the lake, evenly spaced on the screen, so crowded toward the far shore in depth.
// They stop well before the eye: grains that close would be long soft dashes pointing every way, like grass.
const SWELL = Array.from({ length: 40 }, (_, i) => lakeDepth(WATERLINE - .010 - .34 * ((i + .5) / 40) ** 1.3));

export function shrinePoint(next: Next, slot: number): ParticlePoint {
  if (slot < .56) {
    const spot = shrinePart(next);
    // Close to half of the shrine lies upside down in the water.
    if (next() < .48) return [spot[0], -spot[1], spot[2], spot[3] + .5];
    return spot;
  }
  if (slot < .59) return [next(), Math.floor(next() * 6) / 6 + (next() - .5) * .008, 0, 10];
  if (slot < .635) return [next(), Math.floor(next() * 3) / 3, Math.floor(next() * RIPPLE_SITES), 11];
  if (slot < .68) {
    // Short dashes of light along the swell lines, spread over the lake (the field chunk dims those over the mirror).
    const line = Math.floor(next() * SWELL.length), dash = Math.floor(next() * 26);
    const centre = ((line * 7 + dash * 13) % 41) / 20.5 - 1;
    const u = centre + (next() - .5) * (.015 + .05 * line / SWELL.length);
    return [u, 0, SWELL[line], 12];
  }
  if (slot < .695) return [next() * 2 - 1, (next() - .35) * .014 * next(), 0, 18];
  if (slot < .815) return bonePoint(next, heapBones, .28, 0);
  if (slot < .865) return bonePoint(next, nearBones, 0, .03);
  if (slot < .950) {
    const d = next();
    const z = d < .08 ? 1.2 + 1.25 * next() : d < .40 ? -3 + 4.2 * next() : -14 + 11 * next();
    // A third of them gather over the island, as if the shrine itself were smouldering.
    // (x is then 3 plus the place on screen, so the shader can tell them from the ones spread over the whole width).
    const u = next() < .34 && z < -2 ? 3 + (next() + next() + next() - 1.5) * .30 : next() * 2 - 1;
    return [u, next(), z, 15];
  }
  if (slot < .985) {
    // Motes deep in the cloud, in loose drifts.
    const drift = Math.floor(next() * 24), cx = Math.sin(drift * 12.9898) * 2.4, cy = .12 + .9 * Math.abs(Math.sin(drift * 78.233));
    const spread = next() + next() + next() - 1.5;
    return [cx + spread * .9, cy + (next() + next() - 1) * .16 + spread * .12 * Math.sin(drift), -12 - 20 * next(), 17];
  }
  const lane = Math.floor(next() * CUT_LANES);
  return [next() * 2 - 1, next() + next() - 1, lane, 16 + lane / 10];
}
