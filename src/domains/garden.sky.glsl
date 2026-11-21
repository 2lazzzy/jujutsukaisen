// 감합암예정, behind the grains: the wire gymnasium drawn faintly (the grains light it up), shadow pooled on its
// floor, the blue haze of the tendrils under its ceiling, the solid bodies of the hanging mass, the tentacle and
// the crouching figure, and the out-of-focus body of the beast in the foreground.
// Every part is found from the eye's present place, so it slides exactly like grains at the same depth.
const float GARDEN_RAILS[8] = float[8](-1.05, -.70, .05, .20, 1.00, 1.15, 1.95, 2.30);

// Evenly spaced wires; `foot` is the width of one pixel out there. Wires closer together than pixels fade away.
float gardenWire(float at, float spacing, float width, float foot) {
  float away = abs(fract(at / spacing + .5) - .5) * spacing;
  return (1. - smoothstep(width, width + foot * 1.5 + .0005, away)) * clamp(spacing / (foot * 4.) - .25, 0., 1.);
}
float gardenRails(float y, float foot) {
  float lines = 0.;
  for (int i = 0; i < 8; i++) lines = max(lines, 1. - smoothstep(.014, .014 + foot * 1.5 + .0005, abs(y - GARDEN_RAILS[i])));
  return lines;
}
// <garden:pool> A pool of shadow on the floor (f is x and z on the floor), with an edge that wobbles: 1 in the
// middle, 0 outside. gardenPools is all four (the same places as material 14 in garden.field.glsl).
float gardenPuddle(vec2 f, vec2 c, vec2 r) {
  vec2 e = (f - c) / r;
  float around = atan(e.y, e.x);
  float edge = 1. + .16 * sin(around * 3. + c.x * 2.) + .09 * sin(around * 5. - c.y + uTime * .25);
  return 1. - smoothstep(.80, 1., length(e) / edge);
}
float gardenPools(vec2 f) {
  return max(max(gardenPuddle(f, vec2(0., -5.5), vec2(2.4, 1.9)), gardenPuddle(f, vec2(-1.6, -1.4), vec2(1.1, .7))),
             max(gardenPuddle(f, vec2(2.4, -9.2), vec2(1.3, 1.5)), gardenPuddle(f, vec2(1.4, -.6), vec2(1.0, .65))));
}
// </garden:pool>

// A stream of shadow creeping along the floor from a to c, narrowing and wavering: 1 in the middle, 0 outside.
// KEEP IN SYNC with the streams (material 14, q.z 4 to 6) in garden.field.glsl.
float gardenStream(vec2 f, vec2 a, vec2 c, float id) {
  vec2 dir = c - a, side = normalize(vec2(-dir.y, dir.x));
  float t = dot(f - a, dir) / dot(dir, dir);
  if (t < 0. || t > 1.) return 0.;
  float w = .16 * (1. - .6 * t) * (1. + .3 * sin(t * 11. + uTime * .7 + id));
  float off = dot(f - a, side) - .12 * sin(t * 7. + id * 2. - uTime * .35);
  return (1. - smoothstep(.5, 1., abs(off) / w)) * smoothstep(0., .08, t) * (1. - smoothstep(.75, 1., t));
}

// <garden:beast> The beast's outline in its own units (negative inside). This block is the same, character for
// character, in garden.look.glsl and garden.sky.glsl, and its tables are the ones in garden.ts (BODY_OVALS,
// BODY_LIMBS, GAP, TEETH, ROWS, PALM, the claws).
// A lock of fur is a flat pointed blade; e is measured from its root, `lean` is the way it points.
float gardenShard(vec2 e, float lean, float len, float wide) {
  vec2 dir = vec2(cos(lean), sin(lean));
  float u = dot(e, dir), v = abs(dot(e, vec2(-dir.y, dir.x)));
  return max(-u - .10, (v - wide * (1. - u / len)) * .94);
}
float gardenLimb(vec2 b, vec2 a, vec2 c, float ra, float rc) {
  vec2 ac = c - a;
  float h = clamp(dot(b - a, ac) / dot(ac, ac), 0., 1.);
  return length(b - a - ac * h) - mix(ra, rc, h);
}
// The torso, the shoulder hump, the back, the head: centre and radii, and a scale for the distance.
const vec4 GARDEN_OVAL[4] = vec4[4](vec4(.72, .12, .40, .58), vec4(.55, .52, .30, .24), vec4(1.25, -.05, .70, .95), vec4(.22, .76, .15, .12));
const float GARDEN_OVAL_S[4] = float[4](.40, .24, .70, .12);
// Neck, upper jaw, lower jaw, two ears, hips, leg, leg, upper arm, forearm, palm: ends, then the radius at each end.
const vec4 GARDEN_LIMB[11] = vec4[11](vec4(.42, .56, .26, .74), vec4(.18, .78, -.20, .80), vec4(.15, .66, -.12, .58), vec4(.27, .84, .34, 1.06),
  vec4(.16, .85, .12, 1.07), vec4(.66, -.20, .68, -.55), vec4(.52, -.55, .34, -.88), vec4(.34, -.88, .18, -1.30), vec4(.42, .36, .08, .08),
  vec4(.08, .08, -.34, .28), vec4(-.34, .28, -.46, .31));
const vec2 GARDEN_LIMB_R[11] = vec2[11](vec2(.13, .10), vec2(.07, .035), vec2(.05, .025), vec2(.03, .003), vec2(.03, .003), vec2(.32, .30),
  vec2(.17, .13), vec2(.13, .10), vec2(.11, .075), vec2(.055, .085), vec2(.085, .075));
// The open mouth, a wedge cut out of everything: its corner, then the upper and lower front points (counter-clockwise).
const vec2 GARDEN_GAP[3] = vec2[3](vec2(.12, .715), vec2(-.27, .770), vec2(-.19, .595));
// Six teeth: base on a jaw's edge, tip in the gap (radius at the base; the tip is .002).
const vec4 GARDEN_TOOTH[6] = vec4[6](vec4(-.20, .760, -.19, .700), vec4(-.12, .749, -.11, .690), vec4(-.04, .738, -.03, .685),
  vec4(-.14, .614, -.13, .668), vec4(-.07, .641, -.06, .690), vec4(.00, .668, .01, .706));
const float GARDEN_TOOTH_R[6] = float[6](.022, .022, .020, .020, .020, .016);
const vec2 GARDEN_PALM = vec2(-.46, .31);
// Rows of locks, top to bottom: root line (xy to zw), and how many, which way they point, how long, how wide.
const vec4 GARDEN_ROW_AB[5] = vec4[5](vec4(.36, .88, 1., .70), vec4(.34, .74, 1., .62), vec4(.30, .48, 1., .36), vec4(.40, .12, 1., .02), vec4(.38, -.28, 1., -.40));
const vec4 GARDEN_ROW_FORM[5] = vec4[5](vec4(8., 2.20, .22, .050), vec4(9., 3.75, .36, .085), vec4(9., 3.95, .40, .080), vec4(8., 4.10, .36, .075), vec4(9., 4.25, .44, .080));
float gardenRow(vec2 b, int r) {
  vec4 ab = GARDEN_ROW_AB[r], f = GARDEN_ROW_FORM[r];
  vec2 a = ab.xy, ac = ab.zw - ab.xy;
  // Far from the row's root line: no lock reaches (the longest is 1.28 times f.z, plus its root and jitter).
  if (length(b - a - ac * clamp(dot(b - a, ac) / dot(ac, ac), 0., 1.)) > f.z * 1.3 + .16) return 9.;
  float seed = float(r) * 2.3 + 1., d = 9.;
  for (int j = 0; j < 9; j++) {
    float n = float(j);
    if (n >= f.x) break;
    vec2 root = a + ac * ((n + .5) / f.x) + .03 * vec2(sin(n * 3.1 + seed), cos(n * 2.3 + seed));
    d = min(d, gardenShard(b - root, f.y + .35 * sin(n * 1.7 + seed), f.z * (.72 + .28 * (1. + sin(n * 2.399 + seed))), f.w * (.85 + .15 * sin(n * 3.7 + seed))));
  }
  return d;
}
// The mouth wedge (negative inside).
float gardenGap(vec2 b) {
  float d = -9.;
  for (int i = 0; i < 3; i++) {
    vec2 a = GARDEN_GAP[i], e = GARDEN_GAP[(i + 1) % 3] - a;
    d = max(d, dot(b - a, vec2(e.y, -e.x)) / length(e));
  }
  return d;
}
float gardenBeastBody(vec2 b) {
  float d = 9.;
  for (int i = 0; i < 4; i++) d = min(d, (length((b - GARDEN_OVAL[i].xy) / GARDEN_OVAL[i].zw) - 1.) * GARDEN_OVAL_S[i]);
  for (int i = 0; i < 11; i++) d = min(d, gardenLimb(b, GARDEN_LIMB[i].xy, GARDEN_LIMB[i].zw, GARDEN_LIMB_R[i].x, GARDEN_LIMB_R[i].y));
  return d;
}
// Five hooked claws from the palm, each two strokes, the second bent down.
float gardenClaws(vec2 b) {
  if (b.x > -.30 || b.x < -.82 || abs(b.y - .30) > .32) return 9.;
  float d = 9.;
  for (int i = 0; i < 5; i++) {
    float angle = 2.55 + .3 * float(i);
    vec2 knuckle = GARDEN_PALM + vec2(cos(angle), sin(angle)) * .12;
    d = min(d, min(gardenLimb(b, GARDEN_PALM, knuckle, .024, .014), gardenLimb(b, knuckle, knuckle + vec2(cos(angle + .55), sin(angle + .55)) * .10, .014, .002)));
  }
  return d;
}
float gardenTeeth(vec2 b) {
  if (b.x > .06 || b.x < -.25 || b.y < .58 || b.y > .79) return 9.;
  float d = 9.;
  for (int i = 0; i < 6; i++) d = min(d, gardenLimb(b, GARDEN_TOOTH[i].xy, GARDEN_TOOTH[i].zw, GARDEN_TOOTH_R[i], .002));
  return d;
}
float gardenBeast(vec2 b) {
  float d = min(gardenBeastBody(b), gardenClaws(b));
  for (int r = 0; r < 5; r++) d = min(d, gardenRow(b, r));
  return max(d, -gardenGap(b));
}
// Where the beast stands on the screen and how large: lower and smaller on an upright phone. Its anchor follows a
// third of the eye's offset, so it still slides far against the room but its hand never covers the mass.
// (gardenBeastFrame in garden.field.glsl is the same.)
vec2 gardenBeastAnchor(vec2 cam, out float size) {
  float wide = smoothstep(.5, 1.5, uAspect);
  size = mix(.56, 1., wide);
  return vec2(mix(uAspect - .06, max(uAspect - .70, 1.08), wide), mix(-.72, -.22, wide))
       + cam * vec2(cam.x > 0. ? .85 : .55, .35)
       + vec2(.012 * sin(uTime * .7), .008 * sin(uTime * .9 + 1.));
}
// Where a point seen on the beast's layer (k = 1.85) lies in the beast's own units.
vec2 gardenBeastSpot(vec2 seen, vec2 cam) {
  float size;
  vec2 anchor = gardenBeastAnchor(cam, size);
  return (seen - cam * (1. - 1.85) - anchor) / size;
}
// </garden:beast>

// ---- The crouching figure, measured from its feet (negative inside). KEEP IN SYNC with FIGURE_* in garden.ts.
float gardenFigure(vec2 f) {
  float d = length(f - vec2(.05, .29)) - .045;
  d = min(d, gardenLimb(f, vec2(-.04, .11), vec2(.05, .24), .050, .045));
  d = min(d, gardenLimb(f, vec2(-.04, .10), vec2(.08, .15), .038, .036));
  d = min(d, gardenLimb(f, vec2(.08, .15), vec2(.09, .015), .032, .028));
  d = min(d, gardenLimb(f, vec2(-.04, .09), vec2(-.03, .02), .038, .034));
  d = min(d, gardenLimb(f, vec2(-.03, .02), vec2(-.15, .015), .030, .024));
  d = min(d, gardenLimb(f, vec2(.05, .23), vec2(.11, .12), .022, .020));
  d = min(d, gardenLimb(f, vec2(.11, .12), vec2(.14, .01), .020, .018));
  d = min(d, gardenLimb(f, vec2(.03, .22), vec2(.10, .17), .020, .018));
  for (int i = 0; i < 6; i++) {
    vec2 dir = vec2(cos(.45 + .44 * float(i)), sin(.45 + .44 * float(i)));
    d = min(d, gardenLimb(f, vec2(.05, .29) + dir * .03, vec2(.05, .29) + dir * .115, .022, .002));
  }
  return d;
}

// <garden:mass> The hanging mass's skirts, shared by all three GLSL chunks.
// How much deeper one lappet hangs than the others (0 to 1).
float gardenUneven(float lappet, float tier) { return fract(sin(lappet * 12.9898 + tier * 78.233) * 43758.5453); }
// The skirts are not stacked true: each sits off the middle and tilts, and leans slowly. Its sideways offset and
// its tilt (radians, about the top of the skirt).
float gardenTierOff(float tier) { return tier < .5 ? -.04 : tier < 1.5 ? .07 : -.06; }
float gardenTierTilt(float tier) { return (tier < .5 ? .05 : tier < 1.5 ? -.09 : .11) + .04 * sin(uTime * .3 + tier * 2.1); }
float gardenTierTop(float tier) { return tier < .5 ? .90 : tier < 1.5 ? .58 : .26; }
float gardenTierDrop(float tier) { return tier < .5 ? .36 : tier < 1.5 ? .40 : .36; }
float gardenTierRim(float tier) { return tier < .5 ? .95 : tier < 1.5 ? .75 : .55; }
float gardenTierLappets(float tier) { return tier < .5 ? 5. : 4.; }
// The disc where the mass opens, under the column, facing us: its centre and radii.
const vec4 GARDEN_DISC = vec4(0., -.36, .27, .13);
// </garden:mass>

// How far inside the hanging mass a point is (0 outside, 1 inside). m is measured from the middle of the mass.
// `shade` returns how light the cloth is there: dark at the top of a skirt and in its creases, light at the hem.
// KEEP IN SYNC with materials 6, 7, 16, 17 and 8 in garden.field.glsl. The same in garden.look.glsl and garden.sky.glsl.
float gardenMass(vec2 m, out float shade) {
  float inside = 0.;
  shade = .5;
  for (int i = 0; i < 3; i++) {
    float tier = float(i), top = gardenTierTop(tier), drop = gardenTierDrop(tier), rim = gardenTierRim(tier), lappets = gardenTierLappets(tier);
    // Undo the skirt's offset and tilt about its top.
    float tilt = -gardenTierTilt(tier);
    vec2 e = m - vec2(gardenTierOff(tier), top);
    e = vec2(cos(tilt) * e.x - sin(tilt) * e.y, sin(tilt) * e.x + cos(tilt) * e.y);
    float down = -e.y / drop;
    if (down > 0. && down < 2.) {
      // The hem hangs lower where a lappet is, seen from the front, some lappets much deeper than others.
      float around = acos(clamp(e.x / rim, -1., 1.));
      float lappet = pow(abs(sin(around * lappets * .5)), .55);
      float hem = 1. + lappet * (.08 + .22 * gardenUneven(floor(around * lappets / 6.28318), tier)) / drop;
      float c = 1. - min(down, 1.);
      float reach = rim * pow(sqrt(1. - c * c), .7);
      float here = (1. - smoothstep(reach - .03, reach + .03, abs(e.x))) * (1. - smoothstep(hem - .08, hem + .04, down));
      // Folds run down the bell.
      float fold = .55 + .45 * abs(sin(around * 5. + tier));
      if (here > inside) { inside = here; shade = min(down, 1.) * mix(.45, 1., smoothstep(0., .35, lappet)) * fold; }
    }
  }
  float along = (.30 - m.y) / .82;
  if (along > 0. && along < 1.) {
    float here = 1. - smoothstep(-.03, .03, abs(m.x) - mix(.40, .20, pow(along, .8)));
    if (here > inside) { inside = here; shade = .3; }
  }
  // The disc, and the oral arms below it, which are thin and only half hide what lies behind them.
  float disc = 1. - smoothstep(.94, 1.04, length((m - GARDEN_DISC.xy) / GARDEN_DISC.zw));
  if (disc > inside) { inside = disc; shade = .75; }
  float arms = .5 * (1. - smoothstep(.8, 1.1, length((m - vec2(0., -.66)) / vec2(.24, .22))));
  if (arms > inside) { inside = arms; shade = .5; }
  return inside;
}

// <garden:tentacle> The cyan tentacle's path: where it is seen (xy) and its depth factor (z) at s (0 at its root,
// off the screen to the left and close to the eye; 1 at its tip, left of the mass). Up to s = .85 it sweeps in an
// S, rising toward the mass; then its tip flicks over in a small curl of radius gardenCurl. `girth` returns half
// its width: broad and soft near the eye, thin at the tip. This block is the same in all three GLSL chunks.
vec2 gardenSweep(float s, float bob) {
  float wide = smoothstep(.5, 1.5, uAspect);
  float x = mix(-2.35 * mix(.32, 1., wide), -.62 * mix(.45, 1., wide), s / .85);
  float y = mix(-.40, -.22, wide) + mix(.12, .22, wide) * sin(s * 5.2 + .6 - uTime * .45) * (1. - .6 * s) + mix(.45, .34, wide) * smoothstep(.45, .85, s) + bob * .39 * s;
  return vec2(x, y);
}
float gardenCurl() { return mix(.05, .07, smoothstep(.5, 1.5, uAspect)); }
vec3 gardenTentacle(float s, float bob, out float girth) {
  vec2 at = gardenSweep(min(s, .85), bob);
  if (s > .85) {
    vec2 h = normalize(at - gardenSweep(.84, bob));
    float h0 = atan(h.y, h.x), by = 2.5 * (s - .85) / .15;
    at += gardenCurl() * vec2(sin(h0 + by) - sin(h0), cos(h0) - cos(h0 + by));
  }
  float k = mix(1.38, .40, pow(s, .75));
  girth = mix(.20, .032, pow(s, 1.1)) * (1. + .10 * sin(s * 9. - uTime * .9)) * k * mix(.75, 1., smoothstep(.5, 1.5, uAspect));
  return vec3(at, k);
}
// </garden:tentacle>

vec3 gardenSky(vec2 d, vec2 cam, out vec3 rim) {
  rim = vec3(.30, .55, 1.);
  float wide = smoothstep(.5, 1.5, uAspect);
  float fit = clamp(uAspect / 1.5, .46, 1.);
  float wall = 3.6 * fit;

  // Follow the line of sight to the first of the room's six faces. t is 1 on the screen plane, 5 at the far wall.
  vec2 ray = d - cam;
  float tFloor = ray.y < -.0001 ? (-1.05 - cam.y) / ray.y : 1e5;
  float tCeil = ray.y > .0001 ? (2.30 - cam.y) / ray.y : 1e5;
  float tWall = abs(ray.x) > .0001 ? (sign(ray.x) * wall - cam.x) / ray.x : 1e5;
  float t = min(min(tFloor, tCeil), min(tWall, 5.));
  vec3 hit = vec3(cam + ray * t, 3.5 - 3.5 * t);
  float foot = .003 * t, wires, pool = 0.;
  if (t == tFloor) {
    float deep = .0105 * t * t / (cam.y + 1.05);
    wires = .6 * max(gardenWire(hit.x / fit, .36, .005, foot / fit), gardenWire(hit.z + 14., .36, .005, deep));
    vec2 f = vec2(hit.x / fit, hit.z);
    pool = gardenPools(f);
    pool = max(pool, .8 * max(max(gardenStream(f, vec2(-1.6, -1.4), vec2(-.6, -4.7), 4.), gardenStream(f, vec2(1.4, -.6), vec2(.5, -4.4), 5.)),
                              gardenStream(f, vec2(2.4, -9.2), vec2(.9, -6.6), 6.)));
  } else if (t == tCeil) {
    float deep = .0105 * t * t / (2.30 - cam.y);
    wires = max(gardenWire(hit.x / fit, 1.2, .012, foot / fit), gardenWire(hit.z + 14., 2.2, .012, deep));
  } else if (t == tWall) {
    float deep = .0105 * t * t / abs(sign(ray.x) * wall - cam.x);
    wires = max(gardenWire(hit.z + 14., 2.2, .016, deep), gardenRails(hit.y, foot));
  } else {
    wires = max(gardenWire(hit.x / fit, .9, .010, foot / fit), gardenRails(hit.y, foot));
  }
  vec3 there = vec3(.004, .005, .018);
  there += vec3(1., .11, .06) * wires * .44 * exp(-(t - 1.) * .22);
  // Blue light from the mass falls on whatever is near it.
  vec3 fromMass = hit - vec3(0., .6, -5.5);
  there += vec3(.010, .026, .095) * exp(-dot(fromMass, fromMass) * .035);
  // Liquid shadow swallows the floor's wires: a near black, glossy surface. A slow sheen moves over it, and its
  // edge is a wide soft band where the blue light catches the rise of the liquid.
  there = mix(there, vec3(0., 0., .01), smoothstep(0., .45, pool) * .97);
  there += vec3(.006, .018, .075) * smoothstep(.2, .8, pool) * pow(skyNoise(vec2(hit.x * 1.4, hit.z * .8 - uTime * .12)), 3.);
  there += vec3(.020, .055, .20) * smoothstep(0., .15, pool) * (1. - smoothstep(.15, .7, pool)) * exp(-(t - 1.) * .25);

  float bob = .03 * sin(uTime * .5), ms = mix(.90, 1.12, wide);
  // The haze of the tendrils: brightest where they leave the mass, spreading in rays under the ceiling.
  vec2 hub = skyLayer(d, cam, -5.83) - vec2(0., .22 + bob + .90 * ms);
  float far = length(hub);
  float rays = skyFbm(hub / max(far, .001) * 3.5 + vec2(far * .25 - uTime * .06, 0.));
  float above = .35 + .65 * smoothstep(-.5, .4, hub.y / max(far, .001));
  there += vec3(.05, .12, .42) * (exp(-far * far * 1.6) * .75 + exp(-far * .42) * (.10 + .40 * rays * rays) * above)
         + vec3(.10, .19, .40) * .40 * exp(-far * far * 9.) * (.8 + .2 * sin(uTime * 2.3));
  // The body of the mass hides the room behind it: blue cloth, dark in its creases and paler toward each hem.
  float shade;
  vec2 m = (skyLayer(d, cam, -5.5) - vec2(0., .22 + bob)) / ms;
  float body = gardenMass(m, shade);
  there = mix(there, mix(vec3(.015, .025, .12), vec3(.05, .09, .38), shade * shade), .94 * body);

  // The crouching figure in front of the mass: a small dark shape.
  vec2 fig = (skyLayer(d, cam, -4.6) - vec2(.08, -1.05)) / (ms * 1.15);
  if (abs(fig.x) < .22 && fig.y > -.03 && fig.y < .43) there = mix(there, vec3(.006, .009, .05), 1. - smoothstep(-.006, .008, gardenFigure(fig)));

  // The tentacle's body under its grains: teal below, bright cyan along its upper side. Its depth changes along
  // it, so look for the place on its sweep that this pixel's column meets, a few steps at a time; the curl at its
  // tip is an arc of a circle, looked up by angle.
  float x0 = -2.35 * mix(.32, 1., wide), x1 = -.62 * mix(.45, 1., wide);
  float s = -1., off = 9.;
  if (d.x < x1 + .80) {
    float raw = (d.x - x0) / (x1 - x0);
    for (int i = 0; i < 4; i++) raw = (d.x - cam.x * (1. - mix(1.38, .40, pow(clamp(raw, 0., 1.) * .85, .75))) - x0) / (x1 - x0);
    s = clamp(raw, 0., 1.) * .85;
    float girth;
    vec3 path = gardenTentacle(s, bob, girth);
    off = raw > 1. ? 9. : (d.y - path.y - cam.y * (1. - path.z)) / girth;
  }
  {
    float girth;
    vec2 p85 = gardenTentacle(.85, bob, girth).xy, h = normalize(p85 - gardenSweep(.84, bob));
    float h0 = atan(h.y, h.x), r = gardenCurl();
    // The curl's depth changes along it too (k from .51 to .40): guess the place, then look again from its depth.
    vec2 curlAt = p85 + r * vec2(-sin(h0), cos(h0));
    vec2 e = d - cam * (1. - .47) - curlAt;
    // A little way behind its start the circle still follows the tube, which closes the seam with the sweep.
    float by = mod(atan(e.x, -e.y) - h0 + .35, TAU) - .35;
    e = d - cam * (1. - mix(1.38, .40, pow(.85 + .15 * clamp(by, 0., 2.5) / 2.5, .75))) - curlAt;
    by = mod(atan(e.x, -e.y) - h0 + .35, TAU) - .35;
    if (by < 2.5) {
      float sc = .85 + .15 * max(by, 0.) / 2.5;
      gardenTentacle(sc, bob, girth);
      // Outward from the curl's centre is the tube's left side, which is its upper side where the curl begins.
      float oc = (length(e) - r) / girth;
      if (abs(oc) < abs(off)) { s = sc; off = oc; }
    }
  }
  if (s >= 0.) {
    float k = mix(1.38, .40, pow(s, .75));
    // The nearer part is out of focus: its edge is softer.
    float soft = .06 + .22 * smoothstep(.9, 1.4, k);
    float tube = (1. - smoothstep(1. - soft, 1. + soft, abs(off))) * smoothstep(0., .03, s) * (1. - smoothstep(.97, 1., s));
    float bulge = sqrt(max(0., 1. - off * off));
    vec3 skin = mix(vec3(.010, .10, .19), vec3(.05, .45, .58), smoothstep(-1., .9, off)) * (.50 + .50 * bulge);
    float sheen = (off - .52) / .22;
    skin += vec3(.06, .34, .38) * exp(-sheen * sheen) * (.7 + .3 * sin(s * 70. - uTime * 2.2));
    there = mix(there, skin, tube * .95);
  }

  // The beast: a dark blue silhouette, soft at the edge because it is so close. The light of the tendrils, up
  // and to the left, catches every edge that faces it: its outline, the edge of every lock of fur that lies over
  // the row below it, and its jaws. Its teeth are pale.
  vec2 b = gardenBeastSpot(d, cam);
  if (b.x > -.85 && b.y < 1.15 && b.y > -1.5) {
    float edge = min(gardenBeastBody(b), gardenClaws(b)), lockEdge = 9., lockLit = 9.;
    for (int r = 0; r < 5; r++) {
      float dr = gardenRow(b, r);
      edge = min(edge, dr);
      if (lockEdge > 8. && dr < 0.) { lockEdge = dr; lockLit = gardenRow(b + vec2(-.6, .8) * .035, r); }
    }
    float gap = gardenGap(b);
    edge = max(edge, -gap);
    if (edge < .04) {
      vec3 fur = mix(vec3(.05, .07, .30), vec3(.10, .14, .48), smoothstep(-.30, 0., edge));
      fur *= .78 + .40 * skyFbm(b * vec2(9., 4.));
      // A lock is a shade lighter toward its tip, and its edge toward the light is a pale stroke.
      float inner = 1. - smoothstep(-.05, -.02, edge);
      fur += vec3(.010, .016, .060) * smoothstep(-.06, 0., lockEdge) * step(lockEdge, 0.) * inner;
      float lit = step(lockEdge, 0.) * smoothstep(-.016, -.006, lockEdge) * smoothstep(.002, .012, lockLit) * inner;
      fur = mix(fur, vec3(.30, .44, .86), lit * .55);
      if (edge > -.05) fur = mix(fur, vec3(.45, .60, .98), smoothstep(-.006, .016, gardenBeast(b + vec2(-.6, .8) * .035)) * .85);
      there = mix(there, fur, 1. - smoothstep(-.025, .030, edge));
    }
    // Inside the open mouth it is dark; the teeth stand in it.
    float tooth = gardenTeeth(b);
    if (tooth < .02) there = mix(there, vec3(.70, .80, .98), (1. - smoothstep(-.012, .012, tooth)) * .9);
  }
  return there;
}
