// 감합암예정: red-orange wire, electric blue tendrils, a deep blue mass with pale hems, cyan and pale blue edges.
// The beast, the mass, the tentacle and the figure are solid: grains that lie behind them, seen from where the eye
// is now, go dark.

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

vec4 gardenLook(float material, float extra, float grain, vec3 p) {
  // 0 at the far wall, 1 at the screen: the wire is deep red far away and orange close by.
  float here = smoothstep(-14., -1., p.z);
  vec3 tint = mix(vec3(.85, .06, .07), vec3(1., .20, .09), here);
  float light = (1.0 + .8 * grain) * mix(.50, 1., here);
  if (material == 2.) { tint = mix(vec3(1., .12, .07), vec3(1., .36, .15), here); light = (2.4 + .8 * grain) * mix(.75, 1., here); }
  else if (material == 3.) { tint = mix(vec3(.80, .05, .07), vec3(1., .15, .08), here); light = (1.3 + .9 * grain) * mix(.55, 1., here); }
  else if (material == 4.) {
    // A pale core inside an electric-blue sheath; where a tendril comes close its grains are large, so they are dimmer.
    float core = 1. - smoothstep(.10, .40, extra);
    tint = mix(vec3(.03, .17, 1.), vec3(.40, .70, 1.), core);
    light = mix(1.2, 2.4, core) * (.7 + .6 * grain) * mix(1., .75, smoothstep(-1., 1.5, p.z));
  }
  else if (material == 5.) { tint = vec3(.62, .82, 1.); light = .6; }
  else if (material == 6.) { tint = mix(vec3(.08, .13, .85), vec3(.16, .34, 1.), grain); light = (.12 + .7 * extra) * (.8 + .5 * grain); }
  else if (material == 7.) { tint = mix(vec3(.38, .98, .80), vec3(.82, 1., .93), grain); light = 1.9 + 1.0 * grain; }
  else if (material == 8.) { tint = extra > .25 ? mix(vec3(.38, .98, .80), vec3(.75, 1., .92), grain) : mix(vec3(.10, .26, .90), vec3(.25, .55, 1.), grain); light = extra > .25 ? .75 + .45 * grain : .40 + .35 * grain; }
  else if (material == 17.) { tint = extra > .25 ? mix(vec3(.38, .98, .80), vec3(.80, 1., .92), grain) : mix(vec3(.20, .45, 1.), vec3(.55, .80, 1.), grain); light = extra > .25 ? .80 + .5 * grain : .60 + .45 * grain; }
  else if (material == 16.) { tint = mix(vec3(.10, .16, .88), vec3(.30, .40, 1.), grain); light = .45 + .45 * grain; }
  else if (material == 9.) {
    if (extra > .6) { tint = mix(vec3(.05, .55, .90), vec3(.30, .90, 1.), grain); light = .30; }
    else if (extra > .25) { tint = mix(vec3(.55, .98, 1.), vec3(.88, 1., 1.), grain); light = 1.5 + .8 * grain; }
    else { tint = mix(vec3(.04, .55, .95), vec3(.30, .95, 1.), grain * grain); light = 1.0 + .9 * grain; }
  }
  else if (material == 10.) { tint = mix(vec3(.50, .68, 1.), vec3(.88, .95, 1.), grain); light = (.55 + .65 * grain) * (.12 + 1.2 * extra); }
  else if (material == 11.) { tint = mix(vec3(.55, .72, 1.), vec3(.82, .92, 1.), grain); light = (.55 + .40 * grain) * (.15 + 1.0 * extra); }
  else if (material == 12.) { tint = vec3(.88, .95, 1.); light = extra > .25 ? 1.1 : .85; }
  else if (material == 13.) { tint = extra > .25 ? vec3(.50, .72, 1.) : vec3(.10, .16, .60); light = extra > .25 ? .6 + .3 * grain : .25; }
  else if (material == 14.) { tint = mix(vec3(.08, .16, .95), vec3(.30, .70, 1.), grain * grain * grain); light = .55 + .6 * grain; }
  else if (material == 15.) { tint = mix(vec3(.25, .45, 1.), vec3(.65, .90, 1.), grain); light = .30 + 1.1 * grain * grain; }

  // Where this grain is seen from the eye's present place.
  float lens = max(1., 1. / uAspect), wide = smoothstep(.5, 1.5, uAspect);
  vec2 cam = uCamera / lens;
  float k = 3.5 / max(.4, 3.5 - p.z);
  vec2 seen = p.xy * k + cam * (1. - k);
  if ((material < 9.5 || material > 12.5) && k < 1.70) {
    // Behind the beast: follow the line of sight to the beast's depth (k = 1.85) and ask whether it is inside.
    // The box is the beast's real extent; gardenBeast skips rows of fur that are far away on its own.
    vec2 b = gardenBeastSpot(seen, cam);
    if (b.x > -.82 && b.y < 1.12 && b.y > -1.45) light *= smoothstep(-.035, .012, gardenBeast(b));
  }
  float bob = .03 * sin(uTime * .5);
  // The floor grid sinks under the liquid shadow, only a dim glint of it shows through; the painted court lines
  // still read through it.
  if (material < 2.5 && p.y < -1.) light *= 1. - (material < 1.5 ? .78 : .30) * gardenPools(vec2(p.x / clamp(uAspect / 1.5, .46, 1.), p.z));
  if (material < 3.5 || material == 14.) {
    if (p.z < -6.5) {
      // The room's wires behind the mass (k = 0.389 there).
      float shade;
      vec2 m = ((seen - cam * (1. - .3889)) / .3889 - vec2(0., .22 + bob)) / mix(.90, 1.12, wide);
      light *= 1. - .9 * gardenMass(m, shade);
    }
    if (p.z < -4.6) {
      // Behind the crouching figure (k = 0.432 there).
      vec2 f = ((seen - cam * (1. - .4321)) / .4321 - vec2(.08, -1.05)) / (mix(.90, 1.12, wide) * 1.15);
      if (abs(f.x) < .22 && f.y > -.03 && f.y < .43) light *= smoothstep(-.004, .006, gardenFigure(f));
    }
  }
  if (material < 3.5 || material == 14. || (material >= 6. && material <= 8.) || material >= 16.) {
    // Behind the tentacle's sweep. Its depth changes along it, so look for the place on it that this grain's
    // column of the screen meets, a few steps at a time. (The curl at its tip is small and left out.)
    float x0 = -2.35 * mix(.32, 1., wide), x1 = -.62 * mix(.45, 1., wide);
    if (seen.x < x1 + .80 && abs(seen.y + .05) < .75) {
      float raw = (seen.x - x0) / (x1 - x0);
      for (int i = 0; i < 3; i++) raw = (seen.x - cam.x * (1. - mix(1.38, .40, pow(clamp(raw, 0., 1.) * .85, .75))) - x0) / (x1 - x0);
      float girth;
      vec3 path = gardenTentacle(clamp(raw, 0., 1.) * .85, bob, girth);
      if (k < path.z && raw < 1.) light *= 1. - .92 * (1. - smoothstep(.85, 1.10, abs(seen.y - path.y - cam.y * (1. - path.z)) / girth));
    }
  }
  return vec4(tint, light);
}
// Tendril grains are drawn as dashes along their flow, which knits them into lines. (A dash follows the grain's
// motion in space, not on the screen: that is why garden.field.glsl lets each one flow at a single depth.)
float gardenStreak(float material) { return material == 4. ? 1. : 0.; }
