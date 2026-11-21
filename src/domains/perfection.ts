import { type ParticlePoint } from '../seeds.ts';

// 자폐원돈과: the space is walled in by hands. Huge soft ones lean in from the edges of the screen, a ring of
// them closes around a dark centre, two are clasped, and small ones reach up out of the depth.
// The sky chunk draws every hand in pen (bone white flesh, black outline, folds, nails, hatching); the grains
// are the light on them, so there is no grain where the pen went.
// Materials:
//   1 skin: an even, soft wash over the side of a hand that faces the eye, brighter toward the lit edge
//   2 rim: grains pressed against the inside of an outline, most of them on the lit edge
//   3 nails: a pale plate on the last joint of each finger
//   5 ink specks hanging in the air
// The fraction of the material is the hand's number, (id + .5) / (HANDS + 1), where id is the hand's row in the
// table of perfection.field.glsl. Specks carry none.
// A hand grain is a point on one part of a hand, in that part's own coordinates. The field chunk poses the hand
// (where it is, how it is turned, how far each finger is curled) and puts the grain on it.
//   z = the part: 0 index, 1 middle, 2 ring, 3 little finger, 4 thumb, 5 palm, 6 forearm
//   finger:  x = along it (0 knuckle, 1 tip), y = across the side that faces the eye (0 to 1); for a nail y is the
//            place around the finger instead (.75 is the middle of the nail)
//   palm:    x = across it (-1 the little finger's edge, 1 the thumb's), y = from the wrist (0) to the knuckles (1)
//   forearm: x = across the side that faces the eye (0 to 1), y = from the wrist (0) to its far end (1)
// Specks: x, y, z is where they hang; the field chunk lets them drift.

export const HANDS = 30;
// The rows of the table that carry grains, and thousands of grains (out of 360) for each: eight small ones deep in
// the well, six in the ring, the clasped pair, two large ones in front of the ring, four huge soft ones right in
// front of the eye. Rows 0 to 5 (empty) and 20 and 23 (second layers of the clasped pair) carry none.
const ROWS = [6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 21, 22, 24, 25, 26, 27, 28, 29];
const SHARE = [2, 2.5, 3, 4, 5, 6.5, 8, 10, 26, 28, 28, 28, 32, 32, 20, 20, 22, 22, 12, 12, 12, 12];
const SPECKS = 10;
const RING = 8, CLASPED = 14, LARGE = 16, HUGE = 18;   // where each group starts in ROWS
const BOUNDS = (() => {
  const total = SHARE.reduce((sum, share) => sum + share, SPECKS);
  let run = 0;
  return SHARE.map(share => (run += share) / total);
})();

type Solid = [number, number, number, number];

// Skin is laid down evenly, like screentone, instead of at random: each part of each hand counts its own
// grains and sets them along a sequence that never clumps.
const laid = new Uint32Array(HANDS * 7);
function even(next: () => number, id: number, part: number): [number, number] {
  const n = ++laid[id * 7 + part];
  return [(n * .7548776662466927 + next() * .012) % 1, (n * .5698402909980532 + next() * .012) % 1];
}

function skin(next: () => number, hand: number, id: number): Solid {
  const part = next();
  // Far hands are mostly their long thin arms; near ones mostly hand.
  // The grains of a forearm crowd toward the wrist, so the arm fades out of the hand without a step.
  const armShare = hand < RING ? .15 : hand < CLASPED ? .12 : hand < LARGE ? .24 : hand < HUGE ? .10 : .05;
  if (part < armShare) {
    const [across, along] = even(next, id, 6);
    return [across, (hand < CLASPED ? .32 : .62) * (hand < RING ? along ** 1.3 : along * (.33 + .67 * along)), 6, next() < .12 ? 2 : 1];
  }
  const rest = (part - armShare) / (1 - armShare);
  if (rest < .47) {
    if (next() < .09) return [next() * 2 - 1, next(), 5, 2];
    const [across, height] = even(next, id, 5);
    return [across * 2 - 1, height, 5, 1];
  }
  const finger = rest < .60 ? 4 : rest < .70 ? 0 : rest < .815 ? 1 : rest < .915 ? 2 : 3;
  if (next() < .15) return [next(), next(), finger, 2];
  const [along, across] = even(next, id, finger);
  return [along, across, finger, 1];
}

function nail(next: () => number): Solid {
  const finger = Math.floor(next() * 5);
  // A rounded plate on the last joint, inside the outline the pen gives it.
  const angle = next() * Math.PI * 2, reach = .85 * Math.sqrt(next());
  const across = Math.sign(Math.cos(angle)) * Math.abs(Math.cos(angle)) ** .62 * reach;
  const along = Math.sign(Math.sin(angle)) * Math.abs(Math.sin(angle)) ** .62 * reach;
  return [.865 + along * .100, .75 + across * .100, finger, 3];
}

export function perfectionPoint(next: () => number, slot: number): ParticlePoint {
  if (slot === 0) laid.fill(0);
  let hand = 0;
  while (hand < ROWS.length && slot >= BOUNDS[hand]) hand++;
  if (hand === ROWS.length) {
    // Specks of ink in the air, from just in front of the eye to deep in the well.
    return [(next() * 2 - 1) * 3.0, next(), 2.3 - 13 * next() ** 1.3, 5];
  }
  const id = ROWS[hand];
  const [x, y, part, material] = next() < .96 ? skin(next, hand, id) : nail(next);
  return [x, y, part, material + (id + .5) / (HANDS + 1)];
}
