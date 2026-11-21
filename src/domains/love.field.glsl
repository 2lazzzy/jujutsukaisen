// 진안상애: swords stand in the rubble from far away to right in front of the eye, a glint runs up their
// blades in a wave from left to right, the ones near the hand lean to it and hum, cord rings sway overhead
// and dust and petals fall at every depth. The tables and the ground formula are mirrored in love.ts.

// Hand-placed swords: screen x as a share of the half width, depth, size, tilt. Then how far each leans toward the eye.
const vec4 LOVE_HERO[7] = vec4[7](   // MIRROR: heroes
  vec4(-.80, 1.5, 2.1, .09), vec4(.83, .80, 2.0, -.06), vec4(-.50, -.5, 1.5, -.20), vec4(.46, -1.2, 1.45, .15),
  vec4(-.98, .3, 1.3, .14), vec4(.10, -.9, 1.25, -.10), vec4(-.17, -2.2, 1.3, .22));
const float LOVE_HERO_LEAN[7] = float[7](.10, .08, -.10, .05, .04, .12, -.06);
// Cord rings: centre and radius, then pitch, roll and the size of the knots, then the angles of the knots
// (four places per ring).
const vec4 LOVE_RING[4] = vec4[4](vec4(-.5, 5.0, -16., 9.), vec4(.35, 3.7, -7., 3.5), vec4(-2.1, 2.6, -3.2, 1.75), vec4(1.9, 1.8, -1., 1.25));   // MIRROR: rings
const vec3 LOVE_RING_TURN[4] = vec3[4](vec3(-.12, -.04, .64), vec3(-.55, .03, .50), vec3(-.75, .12, .36), vec3(-.95, -.15, .30));   // MIRROR: rings
const float LOVE_KNOT[16] = float[16](1.95, 0., 0., 0., .98, 1.66, 0., 0., 1.15, 1.85, 0., 0., 1.78, 0., 0., 0.);   // MIRROR: rings

// ======== MIRROR block: the rubble (the same lines, in the same order, in love.ts and love.sky.glsl) ========
// Height of the ground: flat, with three heaps.
float loveGround(vec2 xz) {   // MIRROR: ground
  vec2 a = (xz - vec2(-1., -8.)) / vec2(2.6, 2.4);
  vec2 b = (xz - vec2(3.4, -12.)) / vec2(3.2, 3.);
  vec2 c = (xz - vec2(1.3, -3.6)) / vec2(1.3, 1.2);
  return -.62 + 1.2 * exp(-dot(a, a)) + 1.6 * exp(-dot(b, b)) + .45 * exp(-dot(c, c));
}
// Depth of each row of slabs, nearest first.
const float LOVE_ROW_Z[12] = float[12](1.6, .9, .2, -.6, -1.5, -2.6, -3.9, -5.5, -7.5, -10., -13., -17.);   // MIRROR: rows
float loveTall(float far) { return .30 + .12 * pow(far, 1.2); }   // MIRROR: tall
float loveWide(float far) { return .36 + 1.15 * far * far; }   // MIRROR: wide
const float LOVE_LEAN = 1.0, LOVE_SLOPE = 1.1;   // MIRROR: lean slope
float loveDice(float cell, float row, float n) {   // MIRROR: dice
  highp uint h = uint(int(cell) + 20000) * 7919u + uint(row) * 104729u + uint(n) * 1299709u + 77u;
  h ^= h >> 16; h *= 2246822519u; h ^= h >> 13; h *= 3266489917u; h ^= h >> 16;
  return float(h) / 4294967296.0;
}
float loveSlabHalfWide(float c, float id, float wide) { return (.30 + .30 * loveDice(c, id, 1.)) * wide; }   // MIRROR: slab
float loveSlabCentre(float c, float id, float wide) { return (c + .5 + (loveDice(c, id, 0.) - .5) * .7) * wide; }   // MIRROR: slab
float loveSlabHeight(float c, float id, float tall) { return tall * (.2 + 1.2 * pow(loveDice(c, id, 2.), 2.)); }   // MIRROR: slab
// On a narrow screen the whole ground is squeezed toward the middle, so as much of it is in view as on a wide
// one, and the middle rows (3 to 6) are made lower, so the crowd of swords stands clear of them.
float loveFit() { return mix(.65, 1., smoothstep(.5, 1.3, uAspect)); }   // MIRROR: fit
float loveSquash(float z) { return z < -.3 && z > -4.2 ? mix(1., .8, 1. - smoothstep(.5, 1.3, uAspect)) : 1.; }   // MIRROR: squash
// ======== end of the MIRROR block ========

// Whether a slab of a nearer row stands between the eye and this place. Grains behind one go dark, so the
// swords really stand in the rubble and slide out from behind it as the eye moves.
bool loveBehind(vec3 p, vec2 eye) {
  // Nothing stands in front of the nearest row.
  if (p.z > LOVE_ROW_Z[0] - .04) return false;
  float kp = 3.5 / max(.4, 3.5 - p.z);
  vec2 shown = p.xy * kp + eye * (1. - kp);
  float fit = loveFit();
  for (int row = 0; row < 12; row++) {
    float z = LOVE_ROW_Z[row];
    if (z < p.z + .04) break;
    float k = 3.5 / (3.5 - z), far = float(row) / 11.;
    vec2 at = (shown - eye * (1. - k)) / k;
    at.x /= fit;
    float tall = loveTall(far), wide = loveWide(far);
    float lift = (at.y - loveGround(vec2(at.x, z))) / loveSquash(z);
    // Outside the band this row covers on screen: no slab of it can hide the grain.
    if (lift > tall * 1.4 + LOVE_SLOPE * .3 * wide) continue;
    if (lift < 0.) return true;
    float cell = floor(at.x / wide), id = float(row);
    for (int n = -2; n <= 2; n++) {
      float c = cell + float(n);
      float dx = at.x - loveSlabCentre(c, id, wide) - (loveDice(c, id, 3.) - .5) * LOVE_LEAN * lift;
      float halfWide = loveSlabHalfWide(c, id, wide);
      if (abs(dx) > halfWide) continue;
      if (loveSlabHeight(c, id, tall) + (loveDice(c, id, 4.) - .5) * LOVE_SLOPE * dx > lift) return true;
    }
  }
  return false;
}

// Where a sword enters the ground, how long it is, how it tilts sideways and leans toward the eye.
vec3 loveSword(float id, out float size, out float tilt, out float lean) {
  float x, z;
  if (id < 7.) {
    vec4 hero = LOVE_HERO[int(id)];
    // On a narrow screen the nearest ones step back, or they would fill it.
    z = hero.y - .6 * max(0., hero.y) * (1. - smoothstep(.5, 1.5, uAspect));
    // On a narrow screen the giants step outward a little, so they still frame its edges.
    x = hero.x * uAspect * (3.5 - z) / 3.5 * mix(1.15, 1., smoothstep(.5, 1.5, uAspect));
    size = hero.z * mix(.62, 1., smoothstep(.5, 1.5, uAspect));
    tilt = hero.w;
    lean = LOVE_HERO_LEAN[int(id)];
  } else {
    // The crowd: sorted from far to near, spread across the view, the nearest kept to the sides.
    float i = id - 7.;
    float t = (i + .5) / 100.;
    float k = mix(.163, .62, pow(t, 1.5));   // MIRROR: crowd
    z = 3.5 - 3.5 / k;
    float u = fract(i * .618034 + .31) * 2. - 1.;   // MIRROR: crowd
    u = (u < 0. ? -1. : 1.) * mix(abs(u), .34 + .66 * abs(u), smoothstep(.6, .95, t));   // MIRROR: crowd
    // 2 is CROWD_SPREAD in love.ts.
    x = u * 2. / k * loveFit();   // MIRROR: crowd
    size = .85 + .65 * fract(i * .7548777 + .1);   // MIRROR: crowd
    tilt = (fract(i * .5698403 + .7) - .5) * .5;   // MIRROR: crowd
    // One in seven has all but fallen over.
    if (fract(i * .3819660 + .13) < .14) tilt *= 3.2;   // MIRROR: crowd
    lean = (fract(i * .4142136 + .2) - .5) * .36;   // MIRROR: crowd
  }
  return vec3(x, loveGround(vec2(x / loveFit(), z)), z);
}

// A point on the centre line of a cord ring, which sways a little, and the direction the cord runs there.
vec3 loveRing(float ring, float angle, out vec3 along) {
  vec4 shape = LOVE_RING[int(ring)];
  vec3 turnBy = LOVE_RING_TURN[int(ring)];
  float pitch = turnBy.x + .030 * sin(uTime * .23 + ring * 2.1);
  float roll = turnBy.y + .034 * sin(uTime * .31 + ring * 1.3);
  vec3 e1 = vec3(cos(roll), sin(roll), 0.);
  vec3 e2 = vec3(-sin(roll) * sin(pitch), cos(roll) * sin(pitch), -cos(pitch));
  along = -sin(angle) * e1 + cos(angle) * e2;
  vec3 at = shape.xyz + shape.w * (cos(angle) * e1 + sin(angle) * e2);
  // On a narrow screen the rings draw in toward the middle, and the two near ones hang higher, one above the other.
  float narrow = 1. - smoothstep(.5, 1.5, uAspect);
  at.x -= shape.x * narrow * .8;
  at.y += narrow * max(0., ring - 1.5) * (ring - 1.) * .22;
  at.y += .010 * shape.w * sin(angle * 9. + uTime * .7 + ring * 1.9);
  return at;
}

vec3 loveWhere(vec3 q, float material, float extra, Grain g, vec2 eye, inout float glow, inout bool snap, inout float quick) {
  float narrow = 1. - smoothstep(.5, 1.5, uAspect);
  // Rubble stands still.
  if (material < 2.5) {
    glow = 1. + .6 * narrow;
    float lift = q.y - loveGround(q.xz);
    return vec3(q.x * loveFit(), q.y - lift * (1. - loveSquash(q.z)), q.z);
  }

  if (material < 6.5 || material == 11. || material == 12.) {
    // A sword grain: q is in the sword's own frame.
    float id = floor(q.z), depth = fract(q.z) - .5;
    float size, tilt, lean;
    vec3 foot = loveSword(id, size, tilt, lean);
    // How close the hand is to the sword on screen.
    vec3 mid = foot + vec3(0., .42 * size, 0.);
    float k = 3.5 / (3.5 - mid.z);
    vec2 seen = mid.xy * k + eye * (1. - k);
    vec2 toHand = gHand - seen;
    float reach = .30 + .22 * size * k;
    float close = exp(-dot(toHand, toHand) / (reach * reach));
    // It leans to the hand and hums.
    tilt += close * (.10 * clamp(toHand.x * 5., -1., 1.) + .013 * sin(uTime * 37. + id * 2.4));
    vec3 axis = vec3(sin(tilt) * cos(lean), cos(tilt) * cos(lean), sin(lean));
    vec3 side = vec3(cos(tilt), -sin(tilt), 0.);
    vec2 at = q.xy;
    // On a narrow screen every sword is squeezed toward the middle, so its grains crowd together: dim them,
    // the crowd most, where a hundred swords overlap.
    glow = (1. + 1.5 * close) * (1. - (id < 7. ? .4 : .3) * narrow);
    // On a narrow screen two in five of the crowd are left out, so single swords can still be picked out.
    if (id >= 7. && narrow > .5 && fract((id - 7.) * .618034) > .6) glow = 0.;
    // The glint: a light that climbs each sword from the ground to the pommel, sharp ahead and fading behind.
    // It climbs during the first 40% of each beat only, and the beat is later the farther right the sword
    // stands on screen, so the lit swords form a band that sweeps across the field from left to right.
    float beat = cycle(id * .0017 - mid.x * k * .25, .11, snap);
    float sweep = beat / .40;
    float spot = sweep < 1. ? sweep * 1.45 - .10 : 9.;
    float lit = (at.y - spot) / (at.y > spot ? .03 : .13);
    lit = exp(-lit * lit);
    // The cutting edge flashes in a tighter, brighter band, so a bright line climbs each blade.
    float edgeLit = (at.y - spot) / (at.y > spot ? .02 : .07);
    // While the light climbs, the whole sword brightens a little too, so the band of lit swords reads from afar.
    float swell = sweep < 1. ? sin(3.14159 * sweep) : 0.;
    // At rest the swords are a little dimmer, so the lit ones stand out of the crowd.
    // Even at rest every blade keeps one continuous bright edge line.
    if (material == 4.) glow *= .9 + 4.0 * swell + 6. * exp(-edgeLit * edgeLit);
    if (material == 3.) glow *= .62 + 1.6 * swell + 1.7 * lit;
    if (material == 5.) glow *= .78 + 1.2 * swell + 1.2 * lit;
    if (material == 6.) glow *= .78 + 1.6 * swell + 2.4 * lit;
    // The light moves fast (a sword in two seconds): brightness must follow it closely or it never shows.
    quick = 30.;
    if (material == 11.) {
      // A four-pointed star rides the light up the bare blade (extra = its length; the rubble hides the lower
      // part) and is gone at the guard. It is about the same size on screen for every sword, a little larger
      // on the large ones.
      // It shines on the upper blade only, which the rubble does not hide, and is never more than 1.6 times
      // its own size, or its few grains would scatter over a whole small sword.
      float star = min(1.6, (.14 + .08 * sqrt(size * k)) / (.10 * size * k));
      // On the out-of-focus giants it would blur into a blot: smaller there.
      star *= mix(1., .45, smoothstep(1.2, 1.7, k));
      float shine = smoothstep(.60 * extra, .68 * extra, spot) * (1. - smoothstep(.94 * extra, 1.02 * extra, spot));
      at = vec2(-.018, clamp(spot, .60 * extra, 1.02 * extra)) + at * star;
      glow *= 28. * shine * (.6 + .4 * sin(uTime * 9. + g.a * TAU));
      if (shine < .01) snap = true;
      quick = 20.;
    }
    if (material == 12.) {
      float rise = cycle(g.a, .30 + .40 * g.b, snap);
      at.y += .26 * rise;
      at.x += .02 * sin(rise * 9. + g.c * TAU);
      glow = 3.4 * close * close * smoothstep(0., .12, rise) * (1. - smoothstep(.45, 1., rise));
    }
    return foot + size * (side * at.x + axis * at.y + cross(side, axis) * depth);
  }

  if (material < 8.5 || material == 13.) {
    float ring = floor(q.z);
    vec3 along;
    if (material == 7.) {
      // The ribbon faces the eye and twists slowly along its length; a shimmer runs around the ring.
      vec3 at = loveRing(ring, q.x, along);
      vec3 across = normalize(cross(along, vec3(0., 0., 3.5) - at));
      float twist = .75 * sin(q.x * 4. + uTime * .21 + ring * 1.7);
      across = cos(twist) * across + sin(twist) * normalize(cross(along, across));
      glow = .85 + .9 * pow(.5 + .5 * sin(q.x * 5. - uTime * .9 + ring * 2.3), 8.);
      return at + across * q.y;
    }
    // A knot sits on the cord, turned the way the cord runs there.
    float angle = LOVE_KNOT[int(ring) * 4 + int(fract(q.z) * 4.)];
    vec3 centre = loveRing(ring, angle, along);
    float size = LOVE_RING_TURN[int(ring)].z * (1. - .3 * narrow);
    // Each knot is tied a little differently: turned by its own small angle, and every other one mirrored.
    float knot = floor(fract(q.z) * 4.);
    float twist = (hash2(ring, knot) - .5) * .7;
    float mirror = hash2(ring + 7., knot) < .5 ? -1. : 1.;
    if (material == 8.) {
      vec2 run = normalize(along.xy * (along.x < 0. ? -1. : 1.) + vec2(.0001, 0.));
      vec2 tied = turn(twist) * vec2(q.x * mirror, q.y);
      return centre + size * vec3(run * tied.x + vec2(-run.y, run.x) * tied.y, (g.a - .5) * .12);
    }
    // Its loose ends hang straight down and swing, the tips most.
    float down = max(0., -q.y - .3);
    vec2 at = turn(twist * .5) * vec2(q.x * mirror, q.y);
    at.x += down * down * (.085 * sin(uTime * .8 + angle * 5. + ring) + .04 * sin(uTime * 1.7 + angle * 3.));
    return centre + size * vec3(at, (g.a - .5) * .1);
  }

  // Dust and petals fall slowly through the whole depth of the field and start again at the top.
  float petal = material == 10. ? 1. : 0.;
  float fall = cycle(q.y, mix(.009, .026, petal) * (.6 + .8 * g.a), snap);
  float k = 3.5 / (3.5 - q.z);
  float top = 1.3 / k + .12;
  vec3 at = vec3(q.x * (uAspect + .8) / k, mix(top, -.64, fall), q.z);
  at.x += (fall - .5) * (.3 + g.b) * mix(.5, 1.1, petal) + .07 * sin(uTime * (.4 + .8 * g.c) + g.d * TAU + fall * 14.);
  glow = smoothstep(0., .05, fall) * (1. - smoothstep(.93, 1., fall));
  // A petal shows and hides its face as it turns.
  glow *= mix(1., .35 + .65 * pow(.5 + .5 * sin(uTime * (1.5 + 2.5 * g.c) + g.d * TAU), 2.), petal);
  return at;
}

vec3 lovePlace(vec3 q, float material, float extra, Grain g, inout float glow, inout bool snap, inout float quick) {
  vec2 eye = uCamera / gScale;
  vec3 place = loveWhere(q, material, extra, g, eye, glow, snap, quick);
  // No slab reaches higher on screen than y = .58 from the middle eye (worked out from the rows and the heaps;
  // the eye's own height adds to it), so grains above that line need no test: most cords, knots, hilts, dust.
  float kp = 3.5 / max(.4, 3.5 - place.z);
  bool above = place.y * kp + eye.y * (1. - kp) - abs(eye.y) > .64;
  if (!above && loveBehind(place, eye)) {
    glow = 0.;
    quick = 16.;
  }
  return place;
}
