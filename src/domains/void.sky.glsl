// 무량공처 backdrop, from far to near: the far wall of space with violet cloud (z = -40), a bank of blue cloud with
// bright filaments (z = -24), wisps wound around the sphere's axis (z = -16), the far half of the galaxy, the
// bloom and its rays, the black sphere (z = -3.5), the near half of the galaxy, lines of light rushing at the
// eye, a few soft discs of light close to the eye, the flare. Every layer is drawn in its own skyLayer coordinates
// (or by its own line of sight), so they slide apart as the eye moves.
// VOID_C, VOID_R and the galaxy's basis and radii: keep in sync with void.field.glsl, void.look.glsl and void.ts.
const vec3 VOID_C = vec3(0., .12, -3.5);
const float VOID_R = .88;
const vec3 VOID_E1 = vec3(.9856, -.1692, 0.);
const vec3 VOID_E2 = vec3(.0846, .4928, -.8660);
const vec3 VOID_N = vec3(.1465, .8535, .5000);
const float VOID_RIN = 1.62, VOID_ROUT = 4.2, VOID_WIND = -2.3, VOID_SPIN = .035;

// A soft patch (1 at its middle) that says where a great cloud stands.
float voidMass(vec2 p, vec2 at, vec2 size) {
  vec2 off = (p - at) / size;
  return exp(-dot(off, off));
}

// Pin-point stars: one in some cells of a grid, about a pixel wide on any screen, most of them very faint.
float voidPins(vec2 p, float pixel, float seed) {
  vec2 cell = floor(p);
  float size = skyHash(cell + seed + 57.3);
  if (size < .62) return 0.;
  vec2 at = .5 + (vec2(skyHash(cell + seed), skyHash(cell + seed + 31.7)) - .5) * .8;
  float bright = (size - .62) / .38;
  bright *= bright; bright *= bright;
  vec2 off = (p - cell - at) / pixel;
  return (.035 + .7 * bright) * exp(-dot(off, off) * .9);
}

// The galaxy's glow where the line of sight crosses its plane. depth is the z of that crossing.
vec3 voidGalaxy(vec2 d, vec2 cam, float fit, out float depth) {
  depth = -99.;
  vec3 eye = vec3(cam, 3.5), ray = vec3(d, 0.) - eye;
  float slant = dot(ray, VOID_N);
  if (slant > -.02) return vec3(0.);
  vec3 hit = eye + ray * (dot(VOID_C - eye, VOID_N) / slant);
  depth = hit.z;
  vec3 local = (hit - VOID_C) / fit;
  vec2 uv = vec2(dot(local, VOID_E1), dot(local, VOID_E2));
  float r = length(uv);
  float body = smoothstep(VOID_RIN * .94, VOID_RIN * 1.12, r) * (1. - smoothstep(VOID_ROUT * .5, VOID_ROUT * 1.05, r));
  if (body <= 0.) return vec3(0.);
  // s stays the same along an arm; lane combs the arms straight, so cloud drawn there is stretched along them.
  float s = atan(uv.y, uv.x) - VOID_WIND * log(r) - uTime * VOID_SPIN;
  vec2 lane = vec2(cos(s), sin(s)) * r;
  float cloud = skyFbm(lane * 1.25 + 3.);
  float wisp = skyFbm(lane * 3.6 + cloud * 2.2 + 11.);
  // Threads of light that run a long way down the arms.
  vec2 comb = vec2(cos(s), sin(s));
  float thread = 1. - abs(2. * skyNoise(comb * 9. + r * vec2(.35, .2) + 4.) - 1.);
  float fine = 1. - abs(2. * skyNoise(comb * 23. + r * vec2(.3, -.45) + 8.) - 1.);
  thread = pow(thread, 6.) + .6 * pow(fine, 9.);
  float arms = pow(.5 + .5 * cos(2. * s + 1.4 * (cloud - .5)), 1.8) + .22 * pow(.5 - .5 * cos(2. * s), 3.);
  float heat = 1. - smoothstep(1.6, 4.2, r);
  vec3 tone = mix(vec3(.34, .15, .66), vec3(.14, .30, .95), smoothstep(0., .55, heat));
  tone = mix(tone, vec3(.40, .62, 1.), smoothstep(.45, 1., heat));
  tone = mix(tone, vec3(.66, .28, .88), smoothstep(.46, .74, wisp) * (1. - heat) * .9);
  float amount = arms * (.15 + 1.5 * smoothstep(.3, .8, cloud)) * (.4 + 1.3 * wisp * wisp);
  // Only a trace of them: drawn strongly they read as concentric scratches, not as a disk of light.
  amount += thread * (.25 + arms) * (.3 + cloud) * .2;
  // Light gathers at the inner edge; and a thin sheet of light looks brighter where it is seen edge-on.
  amount *= body * (.03 + .49 * heat * sqrt(heat)) * min(2.2, .55 + .45 * length(ray) / -slant);
  amount += body * exp(-(r - VOID_RIN) * 5.) * (.10 + .22 * wisp);
  // An underglow only: the threads and stars on top of it are grains.
  return tone * amount * .5 * mix(.55, 1., smoothstep(.5, 1.2, uAspect));
}

// Light rushing out from behind the sphere: thin lines that leave the vanishing point (which follows the eye),
// each a lane parallel to the sphere's axis. A light's place along its lane is kept as 1/k (2 at the sphere's
// depth, 1 on the screen plane, less near the eye), which changes evenly with time for something flying straight
// at the eye: so the lines lengthen and speed up as they come, as they should.
float voidRush(vec2 w, float pixel, float lanes, float seed, float fit) {
  float s = length(w);
  float at = atan(w.y, w.x) / TAU * lanes;
  float lane = floor(at);
  float h1 = skyHash(vec2(lane, seed)), h2 = skyHash(vec2(lane, seed + 13.)), h3 = skyHash(vec2(lane, seed + 29.));
  if (h3 < .65) return 0.;
  float across = (at - lane - .5 - (h2 - .5) * .6) * TAU / lanes * s;
  float away = fit * (.95 + 2.6 * h1 * h1) / max(s, .001);
  float k = 1. / away;
  float width = pixel * (.5 + 1.8 * smoothstep(1.1, 3., k));
  float p = fract(away * (.22 + .2 * h2) + uTime * (.14 + .22 * h3) + h1 * 7.);
  float light = smoothstep(0., .012, p) * exp(-p * (2.5 + 5. * h2));
  float seen = smoothstep(.22, .5, k) * (1. - smoothstep(2., 3.4, k));
  return light * seen * exp(-across * across / (width * width)) * sqrt(pixel * .5 / width) * (.4 + 1.7 * (h3 - .65));
}

// Out-of-focus lights close to the eye: a sheet of soft discs, one in some cells of a grid, that comes toward the
// eye (phase 0 to 1) and then starts over with other discs. k is how large things on the sheet appear: the discs
// grow and slide outward as it rises, exactly as grains at that depth would. No disc shows over the sphere's face.
vec3 voidBokeh(vec2 d, vec2 cam, float turnOf, float sheet, float fit) {
  float phase = fract(turnOf), seed = sheet * 17.3 + floor(turnOf) * 5.7;
  float k = mix(1.6, 3.4, phase);
  vec2 g = (cam + (d - cam) / k) / .34 + seed;
  vec2 cell = floor(g);
  float h = skyHash(cell + seed);
  if (h < .93) return vec3(0.);
  vec2 at = .5 + (vec2(skyHash(cell + seed + 3.1), skyHash(cell + seed + 7.7)) - .5) * .5;
  float dist = length(g - cell - at) / (.07 + .12 * skyHash(cell + seed + 11.3));
  if (dist > 1.) return vec3(0.);
  // A soft edge and a slightly brighter border, as a lens draws a point of light it cannot focus.
  float disc = (1. - smoothstep(.78, 1., dist)) * (.55 + .45 * smoothstep(.4, .9, dist));
  vec2 mid = ((cell + at - seed) * .34 - cam) * k + cam;
  float clear = smoothstep(1.1, 1.6, length(skyLayer(mid, cam, VOID_C.z) - VOID_C.xy) / (fit * VOID_R));
  // None behind the title at the bottom of the screen.
  clear *= smoothstep(-.75, -.45, mid.y);
  float life = smoothstep(0., .22, phase) * (1. - smoothstep(.65, 1., phase));
  // An ice-white core going to a violet fringe.
  vec3 tone = mix(vec3(.78, .90, 1.), skyHash(cell + seed + 19.) > .6 ? vec3(.58, .42, 1.) : vec3(.42, .62, 1.), smoothstep(.3, .95, dist));
  return tone * disc * clear * life * (.4 + .8 * (h - .93) / .07) * (1.2 / k) * .8;
}

vec3 voidSky(vec2 d, vec2 cam, out vec3 rim) {
  rim = vec3(.75, .88, 1.);
  float fit = clamp(uAspect * 1.25, .55, 1.14);
  float pixel = fwidth(d.y);

  // The far wall of space: indigo and violet cloud with thin veins of light, and pin stars that crowd into the cloud.
  // Cloud and stars are gathered apart, so that the cloud can be given deep black gaps before the stars go on top.
  vec2 a = skyLayer(d, cam, -40.) * .0805;
  float n1 = skyFbm(a * .85 + vec2(4.2, 1.7));
  float n2 = skyFbm(a * 2. + vec2(n1 * 2.4, -n1 * 1.6) + 9.);
  float vein = 1. - abs(2. * n2 - 1.);
  vec3 cloud = vec3(.022, .030, .130) * smoothstep(.52, .86, n1);
  cloud += vec3(.230, .060, .330) * pow(smoothstep(.45, .85, n2), 2.) * (.1 + .9 * smoothstep(.35, .75, n1));
  cloud += vec3(.30, .16, .62) * pow(vein, 7.) * smoothstep(.40, .70, n1) * .30;
  // A great violet cloud stands on the wall, up and to the left (closer to the middle on a narrow screen).
  vec2 wide = vec2(clamp(uAspect / 1.78, .4, 1.), 1.);
  float massA = voidMass(a, vec2(-1.42, .74) * wide, vec2(.66, .40)) + .7 * voidMass(a, vec2(1.60, .84) * wide, vec2(.48, .34));
  cloud += vec3(.40, .15, .70) * massA * pow(smoothstep(.30, .78, n2), 1.5) * .55;
  cloud += vec3(.72, .56, 1.) * massA * pow(vein, 4.) * smoothstep(.35, .7, n2) * .30;
  vec3 stars = vec3(.80, .88, 1.) * voidPins(a * 31., pixel * 31., 0.) + vec3(.70, .78, 1.) * voidPins(a * 19. + 3.3, pixel * 19., 9.);
  stars += vec3(.66, .74, 1.) * voidPins(a * 58. + 1.7, pixel * 58., 23.) * smoothstep(.36, .68, n1) * 1.3;

  // A bank of blue cloud in front of the wall: a soft body, bright filaments where it folds, a pale core.
  vec2 m = skyLayer(d, cam, -24.) * .127;
  float m1 = skyFbm(m * 1.15 + vec2(-6.3, 2.9));
  float m2 = skyFbm(m * 2.9 + vec2(m1 * 2.1, m1 * -1.5) + 17.);
  float bank = smoothstep(.50, .80, m1);
  float fold = 1. - abs(2. * m2 - 1.);
  vec3 blue = vec3(.018, .050, .170) * bank * bank * (.25 + .75 * m2);
  blue += vec3(.16, .34, .90) * bank * pow(fold, 5.) * .40;
  blue += vec3(.50, .72, 1.) * bank * bank * pow(smoothstep(.46, .82, m2), 2.) * .40;
  cloud += blue * .6;
  // Its brightest part, blue going to white, stands down and to the right.
  float massB = voidMass(m, vec2(1.34, -.66) * wide, vec2(.70, .40)) + .6 * voidMass(m, vec2(-1.56, -.74) * wide, vec2(.52, .34));
  cloud += vec3(.12, .30, .95) * massB * smoothstep(.25, .85, m2) * .50;
  cloud += vec3(.66, .84, 1.) * massB * massB * pow(fold, 3.) * smoothstep(.40, .70, m1 * .5 + m2 * .5) * .50;
  stars += vec3(.78, .86, 1.) * voidPins(m * 27. + 5.1, pixel * 27., 41.) * (.4 + 1.6 * bank + 2. * massB);

  // Nearer: ice-blue wisps wound around the sphere's axis, turning very slowly, and more pin stars.
  vec2 b = (skyLayer(d, cam, -16.) - VOID_C.xy) * .1795;
  float rb = length(b) + .3;
  float wind = atan(b.y, b.x) + 1.2 * log(rb) + uTime * .008;
  vec2 sw = vec2(cos(wind), sin(wind)) * rb;
  float n3 = skyFbm(sw * 2.2 + 21.);
  float n4 = skyFbm(sw * 5. + n3 * 2.5 + 3.);
  cloud += mix(vec3(.03, .10, .28), vec3(.14, .06, .30), smoothstep(.40, .62, n4)) * pow(smoothstep(.52, .84, n3), 1.5) * .7;
  cloud += mix(vec3(.40, .58, .95), vec3(.62, .44, .98), smoothstep(.45, .65, n1)) * pow(smoothstep(.52, .86, n3 * .55 + n4 * .5), 3.) * .34;
  stars += vec3(.75, .85, 1.) * voidPins(b * 24. + 7., pixel * 24., 5.) * .6;

  // Space is black between the clouds: faint haze is pressed down to nothing, bright cloud is left as it is.
  cloud *= smoothstep(.06, .30, max(cloud.r, max(cloud.g, cloud.b)));
  // Less of it on a narrow screen, where the same cloud fills far more of the frame.
  cloud *= mix(.55, 1., smoothstep(.5, 1.2, uAspect));
  vec3 sky = vec3(.003, .004, .016) + cloud + stars;

  // The galaxy's far half, then the bloom with its rays: all of it behind the sphere.
  float depth;
  vec3 galaxy = voidGalaxy(d, cam, fit, depth);
  if (depth < VOID_C.z) sky += galaxy;
  vec2 c = (skyLayer(d, cam, VOID_C.z) - VOID_C.xy) / fit;
  float r = length(c), beyond = max(0., r - VOID_R);
  vec2 spoke = c / max(r, .001);
  float fibre = skyNoise(spoke * 21. + 2.), hair = skyNoise(spoke * 64. + 9.);
  float spike = fibre * fibre * (.4 + .6 * hair);
  float pulse = .7 + .3 * sin(beyond * 8. - uTime * 2.6 + fibre * 9.);
  sky += vec3(.09, .14, .44) * exp(-beyond * 2.4) * .34;
  sky += vec3(.30, .52, 1.) * exp(-beyond * (1.6 + 5.5 * (1. - fibre))) * (.12 + 1.5 * spike * pulse) * .55;
  // A soft blue-white bloom, and hard against the sphere a razor-thin white line.
  sky += vec3(.20, .36, .95) * exp(-beyond * 2.6) * .14;
  sky += vec3(.50, .70, 1.) * exp(-beyond * 7.) * (.34 + .32 * hair);
  sky += vec3(.90, .96, 1.) * exp(-beyond * 60.) * .9;
  // The iris: a faint band, indigo going to azure, from the rim out to a third of a radius, combed by the same
  // fibres as the rays, and a thin brighter limbal ring at its outer edge. It stays under the grain filaments.
  float band = smoothstep(VOID_R, VOID_R * 1.03, r) * (1. - smoothstep(VOID_R * 1.24, VOID_R * 1.36, r));
  float across = clamp((r - VOID_R) / (.35 * VOID_R), 0., 1.);
  sky += mix(vec3(.16, .14, .62), vec3(.24, .46, 1.), across) * band * (.35 + .65 * fibre) * (.6 + .4 * hair) * .10;
  sky += vec3(.42, .60, 1.) * exp(-pow((r - VOID_R * 1.3) / (.010 * VOID_R), 2.)) * (.4 + .6 * fibre) * .22;

  // The sphere lets no light out, but for a breath of blue just inside its edge.
  float ball = smoothstep(VOID_R - .012, VOID_R + .004, r);
  sky *= ball;
  sky += vec3(.20, .32, .80) * exp(-max(0., VOID_R - r) * 26.) * (1. - ball) * .10;

  // In front of it: the galaxy's near half, the rushing light and the flare line.
  if (depth >= VOID_C.z) sky += galaxy * (1. - .55 * smoothstep(-3.2, -1.2, depth));
  vec2 w = d - cam;
  sky += vec3(.72, .86, 1.) * (voidRush(w, pixel, 180., 1., fit) + voidRush(w, pixel, 90., 7., fit)) * ball * 1.1;
  // Nearest of all: lights so close to the eye that they are only soft discs.
  float pace = uTime * .06;
  sky += voidBokeh(d, cam, pace, 1., fit) + voidBokeh(d, cam, pace + .5, 2., fit);
  // The flare: a hairline through the sphere's middle, hottest where it meets the two limbs, in a faint wide glow.
  float limb = exp(-pow((abs(c.x) - VOID_R) * 5., 2.));
  // Dimmer across the black face, so the line does not split the sphere; outside it a long streak that, with a
  // wide faint band, crosses the whole screen.
  sky += vec3(.72, .85, 1.) * (exp(-abs(c.y) * 170.) * exp(-abs(c.x) * .25) * (.40 + .60 * limb) * mix(.06, 1., ball)
       + (exp(-abs(c.y) * 22.) * exp(-abs(c.x) * .9) * (.06 + .16 * limb)
       + exp(-abs(c.y) * 9.) * .04) * mix(.1, 1., ball));
  return sky;
}
