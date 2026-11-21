// 무량공처: where each grain is at this instant. Everything hangs off the sphere's centre, set back at z = -3.5
// (things there appear half size). The sphere and all that turns around it are scaled by voidFit(): 1.14 on a wide
// screen, which makes the sphere half the screen's height across, down to .55 on an upright phone.
// This chunk reads three engine internals the README does not list: uCamera (the eye's offset, in engine units) and
// gScale (engine units per design unit), needed to hide grains behind the sphere as the eye moves, and uWave and
// uOrigin (the opening shell's front and its centre), needed by voidLanded(). An engine rename breaks them.
// VOID_C, VOID_R and the galaxy's basis and radii: keep in sync with void.look.glsl, void.sky.glsl and void.ts.
const vec3 VOID_C = vec3(0., .12, -3.5);
const float VOID_R = .88;
// The galaxy's plane: two axes in it and its normal. Tilted 60 degrees back (far side up) and rolled a little.
const vec3 VOID_E1 = vec3(.9856, -.1692, 0.);
const vec3 VOID_E2 = vec3(.0846, .4928, -.8660);
const vec3 VOID_N = vec3(.1465, .8535, .5000);
const float VOID_RIN = 1.62, VOID_ROUT = 4.2, VOID_WIND = -2.3, VOID_SPIN = .035;

float voidFit() { return clamp(uAspect * 1.25, .55, 1.14); }

// How far from the middle of the sphere's face a point appears, in sphere radii, as the eye sees it
// (the eye moves with the hand).
float voidFace(vec3 p, float fit) {
  vec2 eye = uCamera / gScale;
  float k = 3.5 / max(.4, 3.5 - p.z);
  vec2 off = (p.xy - eye) * k - (VOID_C.xy - eye) * .5;
  return length(off) / (.5 * VOID_R * fit);
}
// 0 until the opening shell has passed a point well, then 1. Grains set down close to the shell's centre (the iris
// above all) are still catching up from the middle when the front has gone by, and would cross the black face lit.
float voidLanded(vec3 p) {
  vec3 w = p * gScale;
  float k = 3.5 * gScale / max(.4 * gScale, 3.5 * gScale - w.z);
  float span = length(w.xy * k + uCamera * (1. - k) - uOrigin);
  return smoothstep(span + .6, span + 1.5, uWave);
}
// 1 where a point can be seen and has landed, 0 where the sphere stands between it and the eye.
float voidOpen(vec3 p, float fit) {
  return voidLanded(p) * (p.z >= VOID_C.z ? 1. : smoothstep(1., 1.035, voidFace(p, fit)));
}
// 0 where a point lies over the sphere's face, 1 clear of it: for near things that should leave the black alone.
float voidClear(vec3 p, float fit) { return smoothstep(1., 1.15, voidFace(p, fit)); }

vec3 voidPlace(vec3 q, float material, float extra, Grain g, inout float glow, inout bool snap, inout float quick) {
  float fit = voidFit();
  vec3 place;
  quick = 24.;   // grains must vanish at once when the sphere slides in front of them
  if (material == 1.) {
    // The rim turns slowly, so its grains are drawn as dashes along the circle: a clean hairline.
    place = VOID_C + fit * vec3(turn(uTime * .11) * q.xy, 0.);
    glow = .85 + .15 * sin(uTime * 1.9 + atan(q.y, q.x) * 3.);
  } else if (material == 2.) {
    // Iris: each grain leaves the rim along its filament, slowly at first and faster toward the tip.
    float len = .03 + .9 * extra * extra;
    float ph = cycle(q.y, .05 * (.7 + .6 * g.a), snap);
    float t = -len * log(1. - .95 * ph);
    float ang = q.x + (.22 * sin(q.x * 7. + 1.) + .05 * sin(uTime * .23 + q.x * 3.)) * t;
    place = VOID_C + fit * vec3(vec2(cos(ang), sin(ang)) * (VOID_R + .006 + t), q.z * t);
    // Waves of light run outward along the filaments.
    float wave = .5 + .5 * sin(t * 9. - uTime * 2.6 + q.x * 3. + 2. * sin(q.x * 23.));
    glow = smoothstep(0., .03, ph) * (1. - smoothstep(.6, 1., ph)) * (.6 + .9 * wave * wave * wave) * voidOpen(place, fit);
  } else if (material == 3. || material == 15.) {
    // Galaxy: the pattern turns as one piece while every grain slides down its arm toward the sphere.
    float t = cycle(q.x, .0125, snap);
    float r = mix(VOID_ROUT, VOID_RIN, t);
    float phi = q.y + VOID_WIND * log(r) + uTime * VOID_SPIN;
    vec3 local = r * (cos(phi) * VOID_E1 + sin(phi) * VOID_E2) + q.z * (.35 + .22 * r) * VOID_N;
    place = VOID_C + fit * local;
    glow = smoothstep(0., .05, t) * (1. - smoothstep(.90, 1., t)) * voidOpen(place, fit);
    // The arms fade out toward their ends, so that the outer frame is left to clouds and stars.
    glow *= 1. - .85 * smoothstep(.45, .9, 1. - t);
    // Its near half, which sweeps under the sphere toward the eye, is kept faint: the lower frame stays dark.
    glow *= 1. - .55 * smoothstep(-3.2, -1.2, place.z);
    // Its stars twinkle.
    if (material == 15.) glow *= .7 + .3 * sin(uTime * (.6 + 2.4 * g.b) + g.a * TAU);
  } else if (material == 14.) {
    // The galaxy's inner ring turns faster than the arms.
    float phi = q.y + uTime * .10 * pow(VOID_RIN / q.x, 1.5);
    place = VOID_C + fit * (q.x * (cos(phi) * VOID_E1 + sin(phi) * VOID_E2) + q.z * VOID_N);
    glow = (.75 + .25 * sin(phi * 5. - uTime * .7)) * voidOpen(place, fit);
  } else if (material == 4.) {
    place = q;
    glow = (.6 + .4 * sin(uTime * (.5 + 2.2 * g.b) + g.a * TAU)) * voidOpen(place, fit);
  } else if (material == 17.) {
    // Star swarms: five round swarms, each at a depth of its own and turning slowly. On a narrow screen they
    // stand closer to the middle.
    float wide = clamp(uAspect / 1.78, .3, 1.);
    vec3 middle = extra < .2 ? vec3(5.4 * wide, 2.5, -11.) : extra < .4 ? vec3(-4.1 * wide, 1.35, -7.5)
                : extra < .6 ? vec3(2.9 * wide, 4.75, -15.) : extra < .8 ? vec3(-8.2 * wide, 4.3, -19.) : vec3(8.4 * wide, -3.1, -17.);
    vec2 swing = turn(uTime * .03 + extra * 9.) * q.xz;
    place = middle + vec3(swing.x, q.y, swing.y);
    glow = (.65 + .35 * sin(uTime * (.5 + 2.2 * g.b) + g.a * TAU)) * voidOpen(place, fit);
  } else if (material == 5.) {
    // Dust behind the sphere drifts toward the eye and starts over far away.
    float t = cycle(q.z, .044 * (.75 + .5 * g.a), snap);
    place = vec3(q.xy, mix(-9.5, -3.4, t));
    glow = smoothstep(0., .08, t) * (1. - smoothstep(.9, 1., t)) * (.65 + .35 * sin(uTime * (.5 + 2. * g.b) + g.c * TAU))
         * voidOpen(place, fit) * smoothstep(1.02, 1.12, length(place - VOID_C) / (VOID_R * fit));
  } else if (material == 6.) {
    // Dust in front of it comes all the way past the eye, spreading outward, growing large and soft.
    // Gone over the sphere's face, which stays an absolute black.
    float t = cycle(q.z, .046 * (.75 + .5 * g.a), snap);
    place = vec3(q.xy * (1. + .25 * t), mix(-3.6, 2.4, t));
    glow = smoothstep(0., .06, t) * (1. - smoothstep(.88, 1., t)) * (.7 + .3 * sin(uTime * (.5 + 2. * g.b) + g.c * TAU))
         * smoothstep(1.02, 1.12, length(place - VOID_C) / (VOID_R * fit)) * voidOpen(place, fit) * voidClear(place, fit);
  } else if (material == 16.) {
    // Sparks shoot past the eye, spreading outward. Slower on a tall screen, where a design unit is more of the
    // engine's own units, so that the spring can keep up.
    float t = cycle(q.z, (.24 + .10 * extra) / gScale, snap);
    place = vec3(q.xy * (1. + .7 * t), mix(-1., 2.9, t));
    glow = smoothstep(.02, .3, t) * (1. - smoothstep(.85, 1., t)) * voidClear(place, fit);
  } else if (material == 8.) {
    place = q;
    glow = (.72 + .28 * sin(uTime * (.7 + extra) + extra * 40.)) * voidOpen(place, fit);
  } else if (material == 13.) {
    // Star flares slide a hair's breadth back and forth, which keeps them drawn as horizontal dashes.
    place = q + vec3((abs(fract(g.a + uTime * .4) * 2. - 1.) - .5) * .05, 0., 0.);
    glow = (.72 + .28 * sin(uTime * (.7 + extra) + extra * 40.)) * voidOpen(place, fit);
  } else if (material == 9.) {
    // Flare: a slow slide back and forth keeps these grains drawn as horizontal dashes.
    float slide = abs(fract(q.z + uTime * .35) * 2. - 1.) - .5;
    place = VOID_C + fit * vec3(q.x + slide * .12, q.y, .01);
    glow = .75 + .25 * sin(uTime * 2.3 + q.x * 6. + q.z * TAU);
    // All but gone across the black face: the line passes behind the void and flares only at its two limbs.
    glow *= mix(.06, 1., smoothstep(.92, 1.04, abs(q.x) / VOID_R));
    glow *= voidLanded(place);
  } else {
    // Rushing light: straight lines parallel to the sphere's axis, from far behind it to past the eye.
    float rate = material == 10. ? .20 : material == 11. ? .27 : .36;
    float t = cycle(q.z, rate, snap);
    place = vec3(VOID_C.xy + fit * q.xy, mix(-15., 1., t));
    snap = true;   // faster than the spring can follow: put each grain exactly on its line
    // They go out as they come out of focus: from there on the sky chunk draws the streaks.
    glow = smoothstep(0., .12, t) * (1. - smoothstep(-1.2, .5, place.z)) * voidOpen(place, fit);
    // While the shell is still setting grains down they cannot be snapped and trail behind their place, inward
    // over the sphere's face. So a grain lights only once where it was a quarter of a second ago is clear too.
    vec3 lagged = vec3(place.xy, mix(-15., 1., t - rate * .25));
    glow *= smoothstep(1., 1.08, voidFace(lagged, fit));
  }
  return place;
}
