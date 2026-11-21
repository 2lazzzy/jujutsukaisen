import { PARTICLE_COUNT, random, type ParticlePoint } from '../seeds.ts';

// 무량공처 (Unlimited Void): a colossal black sphere set back in space at z = -3.5, an iris of light around its rim,
// a tilted spiral galaxy turning around it, stars and dust from z = -40 up to the eye, and light that rushes out
// from behind the sphere and past the viewer. The sphere itself is painted by the sky chunk; the field chunk hides
// every grain that passes behind it.
//
// Depths, far to near: far stars and star clusters (z -40 to -9), five dense star swarms (-20 to -7.5),
// dust behind the sphere (-9.5 to -3.4), the sphere
// with its rim, iris, flare and galaxy (the galaxy's plane runs from about z -9.5 behind to z +2.5 in front), great
// stars (-13.6 to -1.6), dust in front (-3.6 to 2.4), sparks (-1 to 2.9), and the rushing light through all of
// it (-15 to 1). Nearest of all: the few soft discs of light the sky chunk draws (out-of-focus lights, k 1.6 to 3.4).
//
// Materials (the fourth number of a point; the fraction after it is `extra`):
//   1  the sphere's rim            x, y = place on the ring (design units from the sphere's centre);
//                                  extra 0 = the hairline, .5 = the feathering outside it
//   2  iris filaments              x = angle, y = phase of the flow outward, z = lean toward the eye, extra = length code
//   3  galaxy threads and clouds   x = phase of the fall inward, y = angle off the arm, z = height off the plane, extra = tint
//   15 galaxy stars                the same numbers as 3, but drawn as specks with a few very bright ones: a spray
//                                  along the arms and round clouds of stars
//   14 the galaxy's inner ring     x = radius, y = angle, z = height off the plane, extra = tint
//   4  far stars (z -40 to -9)     x, y, z = place, extra = tint; a quarter of them gathered in clusters
//   17 star swarms                 x, y, z = place from the swarm's middle, extra = which of the five swarms
//                                  (the field chunk knows where each one stands: z -11, -7.5, -15, -19 and -17)
//   5  dust behind the sphere      x, y = place, z = phase of the drift toward the eye (z -9.5 to -3.4)
//   6  dust in front of it         same, z -3.6 to 2.4: it ends up large and soft as it passes the eye
//   16 sparks                      x, y = where the flight starts, z = its phase (z -1 to 2.9), extra = pace:
//                                  single grains that shoot past the eye, drawn as dashes along their flight
//   8  great stars                 x, y, z = place of a grain of the core or the halo, extra = phase of the twinkle
//   13 flares of the great stars   x, y, z = place on the star's horizontal flare, extra = phase of the twinkle
//   9  the lens flare              x, y = place on the line, z = phase of the shimmer
//   10, 11, 12  rushing light      slow, medium, fast. x, y = the line's place off the sphere's axis,
//                                  z = phase of the flight, extra = how far back along the line (0 head, 1 tail)

const TAU = Math.PI * 2;
/** Radius of the sphere in design units at its own depth, before voidFit() scales it (1.14 on a wide screen). Things at that depth appear half size.
 *  Keep in sync with VOID_R in void.field.glsl, void.look.glsl and void.sky.glsl. */
export const CORE_R = .88;
/** Inner edge of the galaxy. Keep in sync with VOID_RIN in void.field.glsl and void.sky.glsl. */
const GALAXY_IN = 1.62;

// Shares of the grains (each number is where that share ends).
// The galaxy is kept small (a starry blue band, not a field of lines); its grains went to the iris and the far sky.
const RIM = .018, IRIS = .262, GALAXY = .382, FAR = .639, SWARMS = .749, DUST_A = .805, DUST_B = .845, SPARKS = .851,
  GREAT = .883, RUSH = .943;

const bell = (next: () => number) => (next() + next() + next() - 1.5) * 2;
const tail = (next: () => number) => -Math.log(1 - next() * .98);

// ---- the iris: hairs, fibres and a few long streamers, each a line leaving the rim ----
// The corona is not even all the way round: it grows longer and thicker in a few broad lobes.
const irisLobe = (a: number) => Math.max(.4, .86 + .30 * Math.sin(3 * a + 1.3) + .20 * Math.sin(5 * a + 4.1) + .12 * Math.sin(11 * a + .7));
const IRIS_N = 1700, IRIS_PICK = 8192;
const irisAngle = new Float32Array(IRIS_N), irisLean = new Float32Array(IRIS_N), irisWidth = new Float32Array(IRIS_N);
const irisCode = new Float32Array(IRIS_N), irisPick = new Uint16Array(IRIS_PICK);
{
  const rnd = random(0x1b15);
  const weight = new Float32Array(IRIS_N);
  let total = 0;
  for (let i = 0; i < IRIS_N; i++) {
    const kind = rnd();
    let length: number;
    irisAngle[i] = rnd() * TAU;
    if (kind < .40) { length = .03 + .09 * rnd(); irisLean[i] = (rnd() - .5) * .8; irisWidth[i] = .0015 + .004 * rnd(); }
    else if (kind < .82) { length = .12 + .30 * rnd(); irisLean[i] = (rnd() - .5) * 2.2; irisWidth[i] = .0012 + .003 * rnd(); }
    else { length = .38 + .50 * rnd(); irisLean[i] = (rnd() < .5 ? -1 : 1) * (.5 + 1.7 * rnd()); irisWidth[i] = .002 + .006 * rnd(); }
    length = Math.min(.92, .03 + (length - .03) * irisLobe(irisAngle[i]));
    irisCode[i] = Math.min(.98, Math.sqrt((length - .03) / .9));
    weight[i] = length * (.4 + rnd());
    total += weight[i];
  }
  let filled = 0, sum = 0;
  for (let i = 0; i < IRIS_N; i++) {
    sum += weight[i];
    const until = Math.round(sum / total * IRIS_PICK);
    while (filled < until) irisPick[filled++] = i;
  }
}

// ---- the galaxy: clouds of stars and long thin threads, all riding the spiral arms ----
const KNOT_N = 150, STRAND_N = 90;
const knotPhase = new Float32Array(KNOT_N), knotAngle = new Float32Array(KNOT_N), knotDeep = new Float32Array(KNOT_N);
const knotWide = new Float32Array(KNOT_N), knotHigh = new Float32Array(KNOT_N), knotTint = new Float32Array(KNOT_N);
const strandPhase = new Float32Array(STRAND_N), strandAngle = new Float32Array(STRAND_N), strandLong = new Float32Array(STRAND_N);
const strandHigh = new Float32Array(STRAND_N), strandTint = new Float32Array(STRAND_N);
// Two strong arms half a turn apart and two faint ones between them.
const armOf = (rnd: () => number) => (rnd() < .68 ? Math.floor(rnd() * 2) : Math.floor(rnd() * 2) + .5) * Math.PI;
{
  const rnd = random(0x9a1a);
  for (let i = 0; i < KNOT_N; i++) {
    knotPhase[i] = rnd();
    knotAngle[i] = armOf(rnd) + bell(rnd) * .21;
    // About as deep as they are wide, so that they read as round clouds and not as arcs.
    knotDeep[i] = .010 + .022 * rnd() ** 2;
    knotWide[i] = .018 + .040 * rnd() ** 2;
    knotHigh[i] = bell(rnd) * .06;
    knotTint[i] = rnd() * .99;
  }
  for (let i = 0; i < STRAND_N; i++) {
    strandPhase[i] = rnd();
    strandAngle[i] = armOf(rnd) + bell(rnd) * .30;
    strandLong[i] = .06 + .22 * rnd();
    strandHigh[i] = bell(rnd) * .10;
    strandTint[i] = rnd() * .99;
  }
}

// ---- far star clusters: loose clouds of stars, each at a depth of its own ----
const CLUSTER_N = 44;
const clusterX = new Float32Array(CLUSTER_N), clusterY = new Float32Array(CLUSTER_N), clusterZ = new Float32Array(CLUSTER_N);
const clusterWide = new Float32Array(CLUSTER_N), clusterTint = new Float32Array(CLUSTER_N);
{
  const rnd = random(0xc1a57e2);
  for (let i = 0; i < CLUSTER_N; i++) {
    const far = (12.5 + 27 * rnd()) / 3.5;
    clusterX[i] = (rnd() * 2 - 1) * 2.5 * far; clusterY[i] = (rnd() * 2 - 1) * 1.3 * far; clusterZ[i] = 3.5 - far * 3.5;
    clusterWide[i] = (.035 + .15 * rnd() ** 2) * far;
    clusterTint[i] = rnd() * .99;
  }
}

// ---- star swarms: five dense round swarms of stars; the core radius of each, in design units at its own depth ----
const SWARM_CORE = [.16, .11, .15, .26, .22];

// ---- great stars: a hard core, a soft halo and a long horizontal flare ----
const GREAT_N = 42;
const greatX = new Float32Array(GREAT_N), greatY = new Float32Array(GREAT_N), greatZ = new Float32Array(GREAT_N);
const greatSize = new Float32Array(GREAT_N), greatPhase = new Float32Array(GREAT_N);
{
  const rnd = random(0x57a2);
  for (let i = 0; i < GREAT_N; i++) {
    // Chosen on the screen, clear of the sphere, then pushed back to a depth of their own.
    let sx = 0, sy = 0;
    do { sx = (rnd() * 2 - 1) * 2.1; sy = (rnd() * 2 - 1) * 1.05; } while (Math.hypot(sx, sy - .06) < .66);
    const z = -1.6 - 12 * rnd() ** 1.4, far = (3.5 - z) / 3.5;
    greatX[i] = sx * far; greatY[i] = sy * far; greatZ[i] = z;
    greatSize[i] = (.45 + 1.5 * rnd() ** 2.4) * far;
    greatPhase[i] = rnd() * .99;
  }
}

// ---- rushing light: lines parallel to the sphere's axis, each drawn by a chain of grains ----
const RUSH_SPAN = 16;   // design units of depth one flight covers (see void.field.glsl)
// Long dashes need many grains each: about 160 a line.
const RUSH_N = Math.max(100, Math.min(4096, Math.round(PARTICLE_COUNT * (RUSH - GREAT) / 160)));
const rushX = new Float32Array(RUSH_N), rushY = new Float32Array(RUSH_N), rushPhase = new Float32Array(RUSH_N);
const rushLong = new Float32Array(RUSH_N), rushKind = new Uint8Array(RUSH_N);
{
  const rnd = random(0x7a11);
  for (let i = 0; i < RUSH_N; i++) {
    const angle = rnd() * TAU, off = CORE_R * 1.06 + 2.5 * rnd() ** 1.3;
    rushX[i] = Math.cos(angle) * off; rushY[i] = Math.sin(angle) * off;
    rushPhase[i] = rnd();
    rushLong[i] = (.8 + 1.6 * rnd()) / RUSH_SPAN;
    rushKind[i] = rnd() < .38 ? 0 : rnd() < .6 ? 1 : 2;
  }
}

export function voidPoint(next: () => number, slot: number): ParticlePoint {
  if (slot < RIM) {
    const angle = next() * TAU;
    // Half of the rim is a hairline; the rest feathers outward into the bloom.
    if (next() < .5) {
      const r = CORE_R + (next() - next()) * .003;
      return [Math.cos(angle) * r, Math.sin(angle) * r, 0, 1];
    }
    const r = CORE_R + .002 + tail(next) * .018;
    return [Math.cos(angle) * r, Math.sin(angle) * r, 0, 1.5];
  }
  if (slot < IRIS) {
    const f = irisPick[(next() * IRIS_PICK) | 0];
    return [irisAngle[f] + bell(next) * irisWidth[f], next(), irisLean[f] + bell(next) * .04, 2 + irisCode[f]];
  }
  if (slot < GALAXY) {
    const kind = next();
    if (kind < .10) {
      // A thread is a hairline along the arm; a few of its grains stray into a faint sheath around it.
      const s = (next() * STRAND_N) | 0, loose = next() < .2 ? 5 : 1;
      const phase = strandPhase[s] + (next() + next() - 1) * .6 * strandLong[s];   // thickest in the middle, tapering to both ends
      return [phase - Math.floor(phase), strandAngle[s] + bell(next) * .004 * loose, strandHigh[s] + bell(next) * .006 * loose, 3 + strandTint[s]];
    }
    if (kind < .30) {
      // A cloud of stars, denser toward its middle.
      const k = (next() * KNOT_N) | 0, tight = next() < .5 ? .45 : 1;
      const phase = knotPhase[k] + bell(next) * knotDeep[k] * tight;
      return [phase - Math.floor(phase), knotAngle[k] + bell(next) * knotWide[k] * tight, knotHigh[k] + bell(next) * .03, 15 + knotTint[k]];
    }
    if (kind < .88) {
      // Stars: most gathered on the arms, the rest spread over the whole disc.
      const angle = next() < .78 ? armOf(next) + bell(next) * .27 : next() * TAU;
      return [next(), angle, bell(next) * .09, 15 + next() * .99];
    }
    if (kind < .91) return [next(), armOf(next) + bell(next) * .40, bell(next) * .10, 3 + next() * .99];
    // The inner ring: light gathered at the galaxy's inner edge, turning faster than the arms.
    return [GALAXY_IN + .015 + tail(next) * .10, next() * TAU, bell(next) * .015, 14 + next() * .99];
  }
  if (slot < FAR) {
    if (next() < .26) {
      const c = (next() * CLUSTER_N) | 0, wide = clusterWide[c] * (next() < .5 ? .45 : 1);
      const z = Math.max(-41, Math.min(-8, clusterZ[c] + bell(next) * wide));
      return [clusterX[c] + bell(next) * wide, clusterY[c] + bell(next) * wide, z, 4 + clusterTint[c]];
    }
    // Even over the far screen; depth weighted so that most stars are very far.
    const far = Math.cbrt(1953 + next() * 80359) / 3.5;   // 12.5 to 43.5 units from the eye
    return [(next() * 2 - 1) * 2.6 * far, (next() * 2 - 1) * 1.36 * far, 3.5 - far * 3.5, 4 + next() * .99];
  }
  if (slot < SWARMS) {
    // Crowded at the middle and thinning out far around it (the way stars lie in a globular cluster).
    const pick = next(), c = pick < .30 ? 0 : pick < .50 ? 1 : pick < .66 ? 2 : pick < .84 ? 3 : 4;
    const r = Math.min(7, 1 / Math.sqrt(Math.pow(Math.max(next(), 1e-4), -2 / 3) - 1)) * SWARM_CORE[c];
    const up = next() * 2 - 1, angle = next() * TAU, flat = Math.sqrt(1 - up * up) * r;
    return [flat * Math.cos(angle), flat * Math.sin(angle), up * r, 17 + (c + .5) / 5];
  }
  if (slot < DUST_A) return [(next() * 2 - 1) * 9.7, (next() * 2 - 1) * 5.1, next(), 5 + next() * .99];
  if (slot < DUST_B) return [(next() * 2 - 1) * 5.5, (next() * 2 - 1) * 2.9, next(), 6 + next() * .99];
  if (slot < SPARKS) return [(next() * 2 - 1) * 1.9, (next() * 2 - 1) * 1.05, next(), 16 + next() * .99];
  if (slot < GREAT) {
    const g = (next() * GREAT_N) | 0, size = greatSize[g], kind = next();
    if (kind < .34) return [greatX[g] + bell(next) * .003 * size, greatY[g] + bell(next) * .003 * size, greatZ[g], 8 + greatPhase[g]];
    if (kind < .50) return [greatX[g] + bell(next) * .011 * size, greatY[g] + bell(next) * .011 * size, greatZ[g], 8 + greatPhase[g]];
    const reach = (next() < .5 ? -1 : 1) * tail(next) * .05 * size;
    return [greatX[g] + reach, greatY[g] + bell(next) * .001 * size, greatZ[g], 13 + greatPhase[g]];
  }
  if (slot < RUSH) {
    const along = (slot - GREAT) / (RUSH - GREAT) * RUSH_N;
    const i = Math.min(RUSH_N - 1, Math.floor(along)), back = Math.min(.99, Math.max(0, along - i));
    const phase = rushPhase[i] - back * rushLong[i];
    return [rushX[i] + bell(next) * .002, rushY[i] + bell(next) * .002, phase - Math.floor(phase), 10 + rushKind[i] + back];
  }
  // The flare: a short core and, for most of its grains, a long thin reach to both edges of the screen.
  const reach = tail(next) * (next() < .30 ? .55 : 2.6);
  return [(next() < .5 ? -1 : 1) * reach, bell(next) * .0022, next(), 9];
}
