import { random, type ParticlePoint } from '../seeds.ts';

// 진안상애 (真贋相愛): a graveyard of swords. Katanas stand in a wasteland of broken blocks from far away
// (z = -18) to right in front of the eye (z = +2.3), and great cord rings tied with knots hang over them.
//
// Materials (whole part of the fourth number; the fraction is `extra`):
//    1 slab edges          x y z = resting place; extra = how brightly the edge is lit
//    2 slab top faces      x y z = resting place; extra = how near the upper edge (brighter there)
//    3 blade steel         sword grain (see below); extra = brightness (back, ridge, temper line, sheen, collar)
//    4 blade cutting edge  sword grain; the glint runs along these
//    5 hilt                sword grain; extra = brightness (outline, wrap diamonds, wrap strands, caps)
//    6 guard               sword grain; extra = brightness (rims, face)
//    7 cord ribbon         x = angle around the ring, y = offset across the ribbon, z = ring + .5;
//                          extra = .3 white strand, .7 pink strand
//    8 knots               x y = place in the knot's own frame (knot sizes), z = ring + (knot + .5) / 4; extra as 7
//    9 dust                x = across the view (-1 to 1), y = phase of the fall, z = depth
//   10 petals              the same as dust
//   11 glint               a star that travels up the blade: x y = place measured from the bright spot, z = sword
//                          number + .5; extra = length of the bare blade
//   12 hum                 sword grain, lit only on swords near the hand, rising along them as dashes
//   13 loose ends          the two cord ends that hang from a knot and swing: x y z and extra as 8
//
// Sword grains are in the sword's own frame, in sword lengths: x across the blade, y up the sword measured
// from the point where it enters the ground, z = sword number + .5 + depth. love.field.glsl stands each sword
// up (loveSword): numbers 0 to 6 are placed by hand, the others form the crowd.
//
// MIRROR: several tables and formulas exist in two or three of the domain's files and must stay identical, or
// grains slide off their slabs and the occlusion breaks. The rubble's copies sit together in one block near
// the top of love.ts, love.field.glsl and love.sky.glsl, in the same order, so comparing the three blocks
// shows any drift. Every copy ends in a `// MIRROR: <tag>` comment, so `grep -n "MIRROR: slab" src/domains/love.*`
// finds them all. Tags: rows, tall, wide, lean slope, slab, dice, ground (ts, field, sky); fit, squash (field,
// sky); crowd, heroes, rings (ts, field).

const TAU = Math.PI * 2, EYE = 3.5;
const HEROES = 7, CROWD = 100, SWORDS = HEROES + CROWD;
const frac = (value: number) => value - Math.floor(value);

// ======== MIRROR block: the rubble (the same lines, in the same order, in love.field.glsl and love.sky.glsl) ========
/** Height of the ground: flat, with three heaps (loveGround in love.field.glsl). */
function ground(x: number, z: number) {   // MIRROR: ground
  const a = (x + 1) / 2.6, b = (z + 8) / 2.4;
  const c = (x - 3.4) / 3.2, d = (z + 12) / 3;
  const e = (x - 1.3) / 1.3, f = (z + 3.6) / 1.2;
  return -.62 + 1.2 * Math.exp(-a * a - b * b) + 1.6 * Math.exp(-c * c - d * d) + .45 * Math.exp(-e * e - f * f);
}

/** Depth of each row of slabs, nearest first (LOVE_ROW_Z in love.sky.glsl). */
const ROW_Z = [1.6, .9, .2, -.6, -1.5, -2.6, -3.9, -5.5, -7.5, -10, -13, -17];   // MIRROR: rows
const ROWS = ROW_Z.length, CELLS = 96, MID_CELL = 48;
const rowTall = ROW_Z.map((_, row) => .30 + .12 * (row / (ROWS - 1)) ** 1.2);   // MIRROR: tall
const rowWide = ROW_Z.map((_, row) => .36 + 1.15 * (row / (ROWS - 1)) ** 2);   // MIRROR: wide
/** How far a slab leans and how steeply its top slopes, per unit of the dice (LOVE_LEAN, LOVE_SLOPE). */
const LEAN = 1.0, SLOPE = 1.1;   // MIRROR: lean slope

/** A random number for a slab, from whole numbers only, so the shader gets the very same one (loveDice). */
function dice(cell: number, row: number, n: number) {   // MIRROR: dice
  let h = (Math.imul(cell + 20000, 7919) + Math.imul(row, 104729) + Math.imul(n, 1299709) + 77) >>> 0;
  h = (h ^ (h >>> 16)) >>> 0; h = Math.imul(h, 2246822519) >>> 0;
  h = (h ^ (h >>> 13)) >>> 0; h = Math.imul(h, 3266489917) >>> 0;
  return ((h ^ (h >>> 16)) >>> 0) / 4294967296;
}
/** Half the width of a slab, where it stands, and its height. */
const slabHalfWide = (cell: number, row: number) => (.30 + .30 * dice(cell, row, 1)) * rowWide[row];   // MIRROR: slab
const slabCentre = (cell: number, row: number) => (cell + .5 + (dice(cell, row, 0) - .5) * .7) * rowWide[row];   // MIRROR: slab
const slabHeight = (cell: number, row: number) => rowTall[row] * (.2 + 1.2 * dice(cell, row, 2) ** 2);   // MIRROR: slab
// ======== end of the MIRROR block ========

// ---- rubble ----
// The mass of the rubble is painted by love.sky.glsl as twelve rows of leaning slabs, each row at its own
// depth. The same slabs are built here (the same numbers and the same dice), and grains are laid along the
// edges and over the top faces that the middle eye can see, so every slab glitters where it catches the light.

// Eight numbers per slab: where it stands, half its width, height, lean, tilt of the top, rank (the higher
// one is in front), thickness of the top face, and where its two sides meet.
const slabs = new Float32Array(ROWS * CELLS * 8);
for (let row = 0; row < ROWS; row++) {
  for (let i = 0; i < CELLS; i++) {
    const cell = i - MID_CELL, o = (row * CELLS + i) * 8, wide = rowWide[row];
    const halfWide = slabHalfWide(cell, row);
    slabs[o] = slabCentre(cell, row);
    slabs[o + 1] = halfWide;
    slabs[o + 2] = slabHeight(cell, row);
    slabs[o + 3] = (dice(cell, row, 3) - .5) * LEAN;
    slabs[o + 4] = (dice(cell, row, 4) - .5) * SLOPE;
    slabs[o + 5] = dice(cell, row, 5);
    slabs[o + 6] = wide * (.08 + .25 * dice(cell, row, 6));
    slabs[o + 7] = (dice(cell, row, 7) - .5) * 1.3 * halfWide;
  }
}

/** Whether a slab of this row ranked above `rank` stands at this place; with rank -1 the ground counts too. */
function slabAt(row: number, x: number, y: number, rank: number) {
  const lift = y - ground(x, ROW_Z[row]);
  if (rank < 0 && lift < 0) return true;
  const cell = Math.floor(x / rowWide[row]) + MID_CELL;
  for (let i = Math.max(0, cell - 2); i <= Math.min(CELLS - 1, cell + 2); i++) {
    const o = (row * CELLS + i) * 8;
    if (slabs[o + 5] <= rank) continue;
    const dx = x - slabs[o] - slabs[o + 3] * lift;
    if (Math.abs(dx) < slabs[o + 1] && slabs[o + 2] + slabs[o + 4] * dx > lift) return true;
  }
  return false;
}

/** Whether the rubble in front hides this place from an eye that has moved `eye` sideways from the middle. */
function behind(x: number, y: number, z: number, eye: number) {
  const k = EYE / (EYE - z);
  for (let near = 0; near < ROWS && ROW_Z[near] >= z + .04; near++) {
    const kn = EYE / (EYE - ROW_Z[near]);
    if (slabAt(near, (x * k + eye * (kn - k)) / kn, y * k / kn, -1)) return true;
  }
  return false;
}

// ---- swords ----

// Hand-placed swords: depth, size, share of the sword's length that stands above the ground.
const HERO: readonly (readonly [number, number, number])[] = [   // MIRROR: heroes
  [1.5, 2.1, .355], [.80, 2.0, .30], [-.5, 1.5, .36], [-1.2, 1.45, .40], [.3, 1.3, .33], [-.9, 1.25, .34], [-2.2, 1.3, .38],
];
const BLADE_W = .037, HILT_W = .054, HILT_FROM = .016, HILT_LEN = .25, GUARD_R = .076, GUARD_OPEN = .30, GUARD_OPEN_HERO = .28;
/** The giants' guard is smaller, about twice the hilt's width, so it reads as one plate rather than a saucer. */
const GUARD_R_HERO = GUARD_R * .71;
/** Below this size on screen a sword is drawn simply: four bold diamond dots on the hilt and a dim blade face. */
const SMALL = 1.2;
const WRAP_FROM = HILT_FROM + .03, WRAP_SPAN = .195;
/** How far the crowd spreads to either side on a wide screen, at the screen plane (loveSword in love.field.glsl). */
const CROWD_SPREAD = 2;   // MIRROR: crowd
/** How far a blade runs on below the point where it enters the ground, in sword lengths. */
const SINK = .19;

const swordReach = new Float32Array(SWORDS), swordBend = new Float32Array(SWORDS);
// How much of a sword's blade and hilt grains go into shading its surfaces, and with how many hatch lines:
// the larger it is on screen, the more.
const swordFill = new Float32Array(SWORDS), swordLines = new Float32Array(SWORDS);
// Which sword a grain belongs to: big and near swords get more grains.
const swordOf = new Uint8Array(4096);
(() => {
  const next = random(0x5a0bd);
  const weight: number[] = [];
  let total = 0;
  for (let id = 0; id < SWORDS; id++) {
    let k: number, size: number;
    if (id < HEROES) {
      k = EYE / (EYE - HERO[id][0]); size = HERO[id][1]; swordReach[id] = HERO[id][2];
    } else {
      // The crowd, placed as loveSword does in love.field.glsl (on a wide screen). The rubble in front hides
      // the foot of each sword: the blade is made long enough to bring the guard out above it.
      const i = id - HEROES, t = (i + .5) / CROWD;
      k = .163 + (.62 - .163) * t ** 1.5;   // MIRROR: crowd
      size = .85 + .65 * frac(i * .7548777 + .1);   // MIRROR: crowd
      const z = EYE - EYE / k, toSide = Math.min(1, Math.max(0, (t - .6) / .35));
      let u = frac(i * .618034 + .31) * 2 - 1;   // MIRROR: crowd
      u = Math.sign(u) * (Math.abs(u) + (.34 - .34 * Math.abs(u)) * toSide * toSide * (3 - 2 * toSide));   // MIRROR: crowd
      const x = u * CROWD_SPREAD / k, lean = (frac(i * .4142136 + .2) - .5) * .36;   // MIRROR: crowd
      const tilt = (frac(i * .5698403 + .7) - .5) * .5 * (frac(i * .381966 + .13) < .14 ? 3.2 : 1);   // MIRROR: crowd
      let hidden = 0;
      for (let up = .02; up < .7; up += .02) {
        const along = up * size;
        if (!behind(x + along * Math.sin(tilt) * Math.cos(lean), ground(x, z) + along * Math.cos(tilt) * Math.cos(lean), z + along * Math.sin(lean), 0)) break;
        hidden = up;
      }
      swordReach[id] = Math.min(.86, Math.max(.28 + .30 * next(), hidden + .16 + .22 * next()));
    }
    swordBend[id] = (next() < .5 ? -1 : 1) * (.03 + .05 * next());
    // The giants are out of focus: few fill grains, so a single bright edge stands on a dim flat.
    // The crowd's blade face is dim (little fill), so the bright cutting edge stands out from it.
    swordFill[id] = id < HEROES ? (k > 1.25 ? .20 : Math.min(.62, .18 + .13 * k * size)) : Math.min(.30, .18 + .13 * k * size);
    swordLines[id] = k * size;
    // Grains by the area the sword covers on screen: a little more for the small ones, and for the two giants.
    weight.push(((k * size) ** 1.5 + .03) * (id < 2 ? 1.3 : 1));
    total += weight[id];
  }
  let id = 0, upTo = weight[0];
  for (let i = 0; i < swordOf.length; i++) {
    while (id < SWORDS - 1 && (i + .5) / swordOf.length * total > upTo) upTo += weight[++id];
    swordOf[i] = id;
  }
})();

function swordPoint(next: () => number, id: number): ParticlePoint {
  const reach = swordReach[id];
  const r = next();
  // v is measured from the guard here: the blade below it, the hilt above.
  let u = 0, v = 0, w = 0, code = 3;
  if (r >= .89) {
    // The glint: a four-pointed star that love.field.glsl carries up the blade. Its place is measured from
    // the bright spot, and `extra` says how long the bare blade is.
    const pick = next(), out = next() ** 2.8 * (next() < .5 ? -1 : 1);
    if (pick < .34) return [.065 * out, (next() - .5) * .004, id + .5, 11 + reach];
    if (pick < .74) return [(next() - .5) * .004, .19 * out, id + .5, 11 + reach];
    const angle = next() * TAU, radius = .022 * next();
    return [radius * Math.cos(angle), radius * Math.sin(angle), id + .5, 11 + reach];
  }
  if (r >= .85) {
    // The hum: loose grains around the whole sword.
    return [(next() - .5) * .11, (reach + .26) * next(), id + .5 + (next() - .5) * .1, 12];
  }
  if (r < .47) {
    // The blade runs on below the ground line (SINK): the rubble in front hides where it ends.
    v = -(reach + SINK) * next();
    // The crowd's blades are narrower than their hilts, so the hilt reads as the darker, wider part.
    const width = BLADE_W * (id < HEROES ? 1 : .75) * (1 + .10 * v);
    {
      // The blade, from the ground (v = -reach) up to the guard (v = 0), gently curved.
      const fill = swordFill[id];
      let part = r / .47;
      if (part < fill && id < 2) {
        // The out-of-focus giants: a faint even flat across the whole face, between the two edges.
        u = width * (next() - .5) * .9;
        code = 3.22;
      } else if (part < fill) {
        // The polished face between the edge and the ridge, hatched with fine lines along the blade,
        // brightest by the edge; the back gets fewer and dimmer lines.
        const lines = Math.max(2, Math.min(14, Math.round(2 + 3.2 * swordLines[id])));
        if (next() < .82) {
          const across = (Math.floor(next() ** 1.3 * lines) + .5) / lines;
          u = width * (-.5 + .64 * across);
          code = 3.26 + .22 * (1 - across);
        } else {
          const back = Math.max(1, Math.round(lines / 4));
          u = width * (.14 + .36 * (Math.floor(next() * back) + .5) / back);
          code = 3.14;
        }
      } else {
        part = (part - fill) / (1 - fill);
        if (part < .44) { u = -.5 * width + (next() - .5) * .0016; code = 4; }
        else if (part < .66) { u = .5 * width; code = 3.6; }
        else if (part < .78) { u = .14 * width; code = 3.34; }
        else if (part < .89) { u = -width * (.27 + .05 * Math.sin(v * 150)); code = 3.26; }
        else { v = -.045 * next(); u = (next() - .5) * width * 1.12; code = 3.75; }
      }
    }
    u += swordBend[id] * v * v;
  } else if (r < .61) {
    // The guard: a disc seen from a little above, with a rim of some thickness. On the giants it is a thin
    // plate: no rings on its face, a dim underside, and seen more edge-on.
    const part = (r - .47) / .14, hero = id < HEROES;
    // The giants' plate is thin: its two rims lie close together.
    const rimUp = hero ? .005 : .010, rimDown = hero ? -.003 : -.006;
    let angle = next() * TAU, radius = hero ? GUARD_R_HERO : GUARD_R, lift = rimUp, light = .85;
    if (part < .42) { /* upper rim */ }
    else if (part < .66) { angle = Math.PI + next() * Math.PI; lift = rimDown; light = hero ? .35 : .6; }
    else if (part < .74) { angle = next() < .5 ? 0 : Math.PI; lift = rimDown + (rimUp - rimDown) * next(); light = hero ? .35 : .6; }
    else if (hero) {
      // The face: one faint ring around the collar, where the blade passes through.
      radius *= .34;
      light = .22;
    } else {
      // The face, as a few rings.
      const rings = Math.max(1, Math.min(5, Math.round(1 + 1.2 * swordLines[id])));
      radius *= .28 + .72 * (Math.floor(next() * rings) + .5) / rings;
      light = .30;
    }
    u = radius * Math.cos(angle);
    v = lift + radius * (hero ? GUARD_OPEN_HERO : GUARD_OPEN) * Math.sin(angle);
    w = -.9 * radius * Math.sin(angle);
    code = 6 + light;
  } else {
    // The hilt: two sides, a row of diamonds where the wrap leaves the ray skin bare, and a cap at each end.
    const part = (r - .61) / .25;
    const along = next();
    v = HILT_FROM + HILT_LEN * along;
    const side = .5 * HILT_W * (1 - .10 * Math.sin(Math.PI * along));
    // Small swords: four diamonds drawn as bold dots with dark gaps between, and no wrap threads.
    const small = id >= HEROES && swordLines[id] < SMALL;
    const diamonds = small ? 4 : 7, pitch = WRAP_SPAN / diamonds;
    const fill = small ? 0 : Math.max(0, swordFill[id] - .2);
    if (small && part < .78) {
      if (part < .18) { u = next() < .5 ? -side : side; code = 5.5; }
      else {
        // Six in ten of the hilt's grains, tightly packed in the middle of each diamond.
        const angle = next() * TAU, radius = Math.sqrt(next());
        const row = Math.floor(next() * diamonds);
        u = radius * Math.cos(angle) * .5 * HILT_W * .42;
        v = WRAP_FROM + (row + .5 + radius * Math.sin(angle) * .24) * pitch;
        w = .012;
        code = 5.9;
      }
    }
    else if (next() < fill) {
      // The wrap itself: threads running beside the edges of the diamonds.
      const threads = Math.max(1, Math.min(4, Math.round(.6 + swordLines[id])));
      const off = (Math.floor(next() * threads) + 1) / (threads + 1), tri = (1 - off) * next();
      const row = Math.floor(next() * diamonds);
      v = WRAP_FROM + (row + .5 + (next() < .5 ? -.5 : .5) * (1 - tri)) * pitch;
      u = (next() < .5 ? -1 : 1) * side * (tri + off);
      code = 5.1;
    }
    else if (part < .22) { u = next() < .5 ? -side : side; code = 5.75; }
    else if (part < .60) {
      let a = next() * 2 - 1, b = next() * 2 - 1;
      if (Math.abs(a) + Math.abs(b) > 1) { a = Math.sign(a) * (1 - Math.abs(a)); b = Math.sign(b) * (1 - Math.abs(b)); }
      const row = Math.floor(next() * diamonds);
      u = a * .5 * HILT_W * .74;
      v = WRAP_FROM + (row + .5 + b * .40) * pitch;
      w = .012;
      code = 5.9;
    } else if (part < .84) {
      v = WRAP_FROM + WRAP_SPAN * along;
      u = (next() < .5 ? -1 : 1) * side * (1 - Math.abs(frac((v - WRAP_FROM) / pitch) - .5) * 2);
      code = 5.6;
    } else if (part < .93) {
      const cap = next();
      v = HILT_FROM + HILT_LEN + .016 * cap;
      u = (next() * 2 - 1) * side * (1 - .35 * cap * cap);
      code = 5.7;
    } else {
      v = HILT_FROM + .022 * along;
      u = (next() * 2 - 1) * side * 1.06;
      code = 5.7;
    }
  }
  return [u, v + reach, id + .5 + w, code];
}

// ---- grains on the rubble ----

/** Places the eye visits, sideways from the middle (design units). */
const EYES = [0, -.4, .4, -.8, .8];

const rubble = (() => {
  // Short pieces of every edge that can be seen, and small patches of every top face: seven numbers each
  // (from, step, light) and (corner, two sides, light).
  const pieces: number[] = [], pieceWeight: number[] = [];
  const patches: number[] = [], patchWeight: number[] = [];
  for (let row = 0; row < ROWS; row++) {
    const z = ROW_Z[row], k = EYE / (EYE - z), wide = rowWide[row];
    // A point of the slab's own frame (across it, and up from the ground) in the row's plane.
    const reach = Math.min(MID_CELL - 3, Math.ceil(3.1 / k / wide) + 2);
    const seen = (cell: number, rank: number, x: number, y: number) => {
      if (Math.abs(x * k) > 2.9 || y * k < -1.3 || y * k > 1.3) return false;
      // The shader looks no farther than two cells for a slab.
      if (Math.abs(Math.floor(x / wide) - cell) > 2) return false;
      if (slabAt(row, x, y, rank)) return false;
      // Nearer rows hide it from some places and not from others (love.field.glsl darkens the grains that are
      // hidden at the moment): keep what the eye can see from anywhere along its way.
      return EYES.some(eye => !behind(x, y, z, eye));
    };
    for (let cell = -reach; cell <= reach; cell++) {
      const o = (row * CELLS + cell + MID_CELL) * 8;
      const centre = slabs[o], halfWide = slabs[o + 1], height = slabs[o + 2], lean = slabs[o + 3], slope = slabs[o + 4];
      const rank = slabs[o + 5], cap = slabs[o + 6], split = slabs[o + 7];
      const at = (dx: number, lift: number): [number, number] => {
        const x = centre + dx + lean * lift;
        return [x, lift + ground(x, z)];
      };
      const edge = (dx0: number, lift0: number, dx1: number, lift1: number, light: number) => {
        const [x0, y0] = at(dx0, lift0), [x1, y1] = at(dx1, lift1);
        const steps = Math.max(1, Math.ceil(Math.hypot(x1 - x0, y1 - y0) * k / .012));
        for (let i = 0; i < steps; i++) {
          const [ax, ay] = at(dx0 + (dx1 - dx0) * i / steps, lift0 + (lift1 - lift0) * i / steps);
          const [bx, by] = at(dx0 + (dx1 - dx0) * (i + 1) / steps, lift0 + (lift1 - lift0) * (i + 1) / steps);
          if (!seen(cell, rank, (ax + bx) / 2, (ay + by) / 2)) continue;
          pieces.push(ax, ay, z, bx - ax, by - ay, 0, light);
          pieceWeight.push(Math.hypot(bx - ax, by - ay) * k * (.35 + light));
        }
      };
      const left = height - slope * halfWide, right = height + slope * halfWide;
      // Top edge, the lower edge of the top face, the two sides and the line where the sides meet. An edge
      // stops at the ground.
      const clip = (lift0: number, lift1: number): [number, number] | null => {
        // The part of a line across the slab (from the left side to the right) that is above the ground.
        if (lift0 <= 0 && lift1 <= 0) return null;
        let from = -1, to = 1;
        if (lift0 < 0) from = -1 + 2 * -lift0 / (lift1 - lift0);
        if (lift1 < 0) to = 1 - 2 * -lift1 / (lift0 - lift1);
        return [from, to];
      };
      const top = clip(left, right);
      if (top) edge(top[0] * halfWide, height + slope * top[0] * halfWide, top[1] * halfWide, height + slope * top[1] * halfWide, .95);
      const under = clip(left - cap, right - cap);
      if (under) edge(under[0] * halfWide, height - cap + slope * under[0] * halfWide, under[1] * halfWide, height - cap + slope * under[1] * halfWide, .42);
      if (left > 0) edge(-halfWide, 0, -halfWide, left, .62);
      if (right > 0) edge(halfWide, 0, halfWide, right, .30);
      const seam = height + slope * split - cap;
      if (seam > 0) edge(split, 0, split, seam, .36);
      // The top face, as patches.
      if (!top) continue;
      const steps = Math.max(1, Math.ceil(2 * halfWide * k / .03));
      for (let i = 0; i < steps; i++) {
        const dx0 = top[0] * halfWide + (top[1] - top[0]) * halfWide * i / steps, dx1 = dx0 + (top[1] - top[0]) * halfWide / steps;
        const lift0 = height + slope * dx0, lift1 = height + slope * dx1, thick = Math.min(cap, (lift0 + lift1) / 2);
        const [ax, ay] = at(dx0, lift0), [bx, by] = at(dx1, lift1), [cx, cy] = at(dx0, lift0 - thick);
        if (!seen(cell, rank, (bx + cx) / 2, (by + cy) / 2)) continue;
        patches.push(ax, ay, z, bx - ax, by - ay, cx - ax, cy - ay);
        patchWeight.push(Math.hypot(bx - ax, by - ay) * thick * k * k);
      }
    }
  }
  // Tables that turn an even random number into a piece or a patch, each in proportion to its size on screen.
  const table = (weights: number[]) => {
    const pick = new Int32Array(1 << 16);
    const total = weights.reduce((sum, value) => sum + value, 0);
    let index = 0, upTo = weights[0];
    for (let i = 0; i < pick.length; i++) {
      while (index < weights.length - 1 && (i + .5) / pick.length * total > upTo) upTo += weights[++index];
      pick[i] = index;
    }
    return pick;
  };
  return { pieces: new Float32Array(pieces), pickPiece: table(pieceWeight), patches: new Float32Array(patches), pickPatch: table(patchWeight) };
})();

function edgePoint(next: () => number): ParticlePoint {
  const o = rubble.pickPiece[Math.floor(next() * 65536)] * 7, at = next(), p = rubble.pieces;
  return [p[o] + p[o + 3] * at, p[o + 1] + p[o + 4] * at, p[o + 2], 1 + p[o + 6]];
}

function facePoint(next: () => number): ParticlePoint {
  // Top faces are dusted with light, most thickly along the upper edge.
  const o = rubble.pickPatch[Math.floor(next() * 65536)] * 7, p = rubble.patches;
  const a = next(), b = next() ** 1.6;
  return [p[o] + p[o + 3] * a + p[o + 5] * b, p[o + 1] + p[o + 4] * a + p[o + 6] * b, p[o + 2], 2 + .98 * (1 - b)];
}

// ---- cords ----
// Rings of flat ceremonial cord (five strands side by side), each tilted so that its far side dips into
// view as a hanging U, at three depths from far (thin) to near (wide). Per ring: centre, radius, pitch, roll,
// width of the ribbon, size of its knots, and the angles at which the knots sit (1.57 is the lowest point).
// The same numbers are in love.field.glsl (LOVE_RING, LOVE_RING_TURN, LOVE_KNOT).
const RINGS = [   // MIRROR: rings
  // Ring 0 is kept in the tables (love.field.glsl numbers the rings) but no longer drawn: its low arc hung
  // across the far swords like bunting. Three great rings remain.
  { centre: [-.5, 5.0, -16], radius: 9, pitch: -.12, roll: -.04, width: .17, knot: .64, knots: [] as number[], shown: false },
  { centre: [.35, 3.7, -7], radius: 3.5, pitch: -.55, roll: .03, width: .17, knot: .50, knots: [.98, 1.66], shown: true },
  { centre: [-2.1, 2.6, -3.2], radius: 1.75, pitch: -.75, roll: .12, width: .13, knot: .36, knots: [1.15, 1.85], shown: true },
  { centre: [1.9, 1.8, -1.0], radius: 1.25, pitch: -.95, roll: -.15, width: .11, knot: .30, knots: [1.78], shown: true },
];
// For each ring, angles spread evenly over the area its ribbon covers on screen (a wide margin around the
// screen is counted too, because the eye moves).
const ringAngles = RINGS.map(({ centre, radius, pitch, roll, width, shown }) => {
  const steps = 720, weight = new Float64Array(steps);
  let total = 0;
  for (let i = 0; i < steps; i++) {
    const angle = (i + .5) / steps * TAU, c = Math.cos(angle), s = Math.sin(angle);
    const x = centre[0] + radius * (c * Math.cos(roll) - s * Math.sin(roll) * Math.sin(pitch));
    const y = centre[1] + radius * (c * Math.sin(roll) + s * Math.cos(roll) * Math.sin(pitch));
    const z = centre[2] - radius * s * Math.cos(pitch);
    const k = EYE / Math.max(.4, EYE - z);
    weight[i] = z < 2.4 && Math.abs(x * k) < 1.9 + .8 * (1 - k) && y * k < 1.1 + .3 * (1 - k) ? k * k : 0;
    total += weight[i];
  }
  const angles = new Float32Array(2048);
  let index = 0, upTo = weight[0];
  for (let i = 0; i < angles.length; i++) {
    while (index < steps - 1 && (i + .5) / angles.length * total > upTo) upTo += weight[++index];
    angles[i] = index / steps * TAU;
  }
  return { angles, area: shown ? total * radius * TAU / steps * width : 0 };
});
const ringShare = (() => {
  const total = ringAngles.reduce((sum, ring) => sum + ring.area, 0);
  let upTo = 0;
  return ringAngles.map(ring => (upTo += ring.area / total));
})();
// Knots: all about the same size on screen, so each ring's knots get an even share.
const knotOf = RINGS.flatMap((ring, index) => ring.knots.map((_, knot) => index * 4 + knot));

function cordPoint(next: () => number): ParticlePoint {
  const part = next();
  if (part < .36) {
    const which = knotOf[Math.floor(next() * knotOf.length)], ring = which >> 2, knot = which & 3;
    // The knot's ribbon is narrower than the cord's: three strands, one of them pink.
    const half = .5 * .52 * RINGS[ring].width / RINGS[ring].knot;
    const strand = Math.floor(next() * 3) - 1;
    const tint = strand === 1 ? .7 : .3;
    if (part < .28) {
      // The knot itself: three loops drawn in one line, one hanging down and two to the sides.
      const off = (strand * .72 + (next() - .5) * .34) * half;
      const t = next() * TAU;
      const dx = Math.cos(t) + 4 * Math.cos(2 * t), dy = -Math.sin(t) + 4 * Math.sin(2 * t), length = Math.hypot(dx, dy);
      return [(Math.sin(t) + 2 * Math.sin(2 * t)) / 3 + dy / length * off, (Math.cos(t) - 2 * Math.cos(2 * t)) / 3 - dx / length * off,
        ring + (knot + .5) / 4, 8 + tint];
    }
    // Two loose ends hang from it and fray at the tip.
    const side = next() < .5 ? -1 : 1, down = next() ** .8;
    const off = (strand * .72 + (next() - .5) * .34) * half * (1 + 2.2 * down ** 4);
    return [side * (.12 + .45 * down * down) + off, -.30 - .9 * down, ring + (knot + .5) / 4, 13 + tint];
  }
  const pick = next();
  const ring = pick < ringShare[0] ? 0 : pick < ringShare[1] ? 1 : pick < ringShare[2] ? 2 : 3;
  const { angles } = ringAngles[ring];
  const angle = angles[Math.floor(next() * angles.length)] + next() * TAU / 720;
  // Five strands side by side with a hair of a gap between them; the two on one side are pink.
  const strand = Math.floor(next() * 5) - 2;
  return [angle, (strand + (next() - .5) * .62) * RINGS[ring].width / 5, ring + .5, 7 + (strand >= 1 ? .7 : .3)];
}

export function lovePoint(next: () => number, slot: number): ParticlePoint {
  if (slot < .52) return swordPoint(next, swordOf[Math.floor(slot / .52 * 4096)]);
  if (slot < .655) return edgePoint(next);
  if (slot < .70) return facePoint(next);
  if (slot < .915) return cordPoint(next);
  // Dust from far away up to the screen plane, and petals at every depth: the near ones are large and out of focus.
  const petal = slot >= .965;
  const k = petal ? .25 + 2.4 * next() ** 2.2 : .18 + 1.25 * next() ** 2;
  return [next() * 2 - 1, next(), EYE - EYE / k, petal ? 10 : 9];
}
