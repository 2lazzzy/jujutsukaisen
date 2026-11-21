// 복마어주자: the shrine stands far back over a lake that mirrors it. The picture is composed for the resting eye
// and then pushed back in depth: a grain that should appear at (x, y) is put at (x, y) / k at its own depth, where
// k is that depth's perspective. So nothing changes for the resting eye, and the layers slide apart when it moves.
//
// Besides what README.md lists, this chunk reads two engine globals from field.glsl: uCamera (the eye's offset, in
// world units) and gScale (world units per design unit). shrineSeen and shrineBehindRoof need them to know where
// the eye is now; if the engine renames them, those two functions must follow.
//
// SHRINE_Z and SHRINE_TILT, the waterline and the fit are repeated in shrine.sky.glsl (and the first two in
// shrine.ts): keep them in sync.
const float SHRINE_Z = -5., SHRINE_TILT = .039;
float shrineScale(float z) { return 3.5 / (3.5 - z); }
// The engine's title sits low in the middle of the screen. On a wide screen the shrine is drawn a little smaller and
// a little higher, so its mirrored gable and emblem clear it; on an upright phone the waterline rises to +.09 and the
// shrine is drawn at 84%, so the mirrored emblem stays above the title and the title lies over the horns' dark water.
float shrineWide() { return smoothstep(.9, 1.3, uAspect); }
// 1 on an upright phone, where only the subject and two bones in the corners stay.
float shrinePhone() { return 1. - smoothstep(.6, .9, uAspect); }
float shrineLine() { return mix(mix(-.02, .03, shrineWide()), .09, shrinePhone()); }
// How much of its full size the shrine keeps: on a narrow screen it shrinks toward its waterline.
float shrineFit() { return min(1., uAspect / .47) * mix(mix(1., .94, shrineWide()), .84, shrinePhone()); }
// The lake: a plane hinged on the shrine's waterline that falls gently toward the viewer, so it opens up below.
float shrineLake(float z) { return shrineLine() / shrineScale(SHRINE_Z) - SHRINE_TILT * (z - SHRINE_Z); }
// What stands to the sides keeps its distance from the screen's edge, so on a narrow screen it steps inward.
float shrineAside(float x, float push) {
  float wide = smoothstep(.55, 1.5, uAspect);
  return sign(x) * (uAspect - (1.78 - abs(x)) * mix(.12, 1., wide) + push * (1. - wide));
}
// The same lists as HEAPS and NEAR in shrine.ts (keep them in sync; shrine.sky.glsl repeats them too).
// Heaps: rest x, depth, skulls in the bottom row (negative when the heap goes on a phone), rows + .5 if an ox skull
// crowns it. Bones under the eye: rest x, height above the water, depth, radius (negative for an ox skull); the
// first of each side stays on a phone.
const vec4 SHRINE_HEAPS[4] = vec4[4](
  vec4(-1.30, -3.0, 5., 3.5), vec4(-.92, -4.3, -3., 2.), vec4(1.10, -3.6, 4., 3.5), vec4(1.62, -2.1, -3., 2.));
const vec4 SHRINE_NEAR[6] = vec4[6](
  vec4(-1.56, .050, 1.95, .092), vec4(-1.22, .030, 1.45, .062), vec4(-1.80, .020, 1.25, .058),
  vec4(1.62, .100, 1.85, -.088), vec4(1.20, .026, 1.40, .058), vec4(1.86, .034, 1.15, .060));

// Where a bone under the eye stands in the world (x, and the height of its middle). On a phone the two that stay
// slide out to the corners and sink to the bottom edge, half off the screen (the ox skull on the right a little
// farther out, so its horns stay clear of the mirror image).
vec2 shrineNearBase(vec4 b) {
  float k = shrineScale(b.z), phone = shrinePhone();
  float xs = mix(shrineAside(b.x, .12), sign(b.x) * (uAspect + (b.x > 0. ? .15 : .05)), phone);
  float y = shrineLake(b.z) + b.y;
  return vec2(xs / k, y - phone * max(0., shrineLake(b.z) + .06 + .93 / k));
}
// The outline of a heap in its own layer: a low mound that narrows to its top, `tall` high and `broad` wide at its foot.
float shrineHeapSize(vec4 h, out float broad) {
  broad = abs(h.z) * .059 + .035;
  return .11 + (floor(h.w) - 1.) * .080 + fract(h.w) * .30;
}

// 1 where a grain at `place` can be seen from where the eye is now, 0 where bones nearer the eye stand in front
// of it. This is what makes the heaps and the bones under the eye solid: they hide the lake behind them.
float shrineSeen(vec3 place) {
  vec2 cam = uCamera / gScale;
  float k = shrineScale(place.z), phone = shrinePhone();
  vec2 s = place.xy * k + cam * (1. - k);
  // Nothing stands in front of the middle of the lake: most grains of the mirror image stop here.
  float inner = min(abs(shrineAside(.78, .05)) - .12 - .62 * abs(cam.x), mix(1.02, uAspect - .22, phone) - 1.3 * abs(cam.x));
  if (abs(s.x) < inner) return 1.;
  float seen = 1.;
  for (int i = 0; i < 6; i++) {
    vec4 b = SHRINE_NEAR[i];
    if (place.z > b.z - .3) continue;
    // On a phone only the first bone of each side is there.
    if (phone > .5 && i != 0 && i != 3) continue;
    float kb = shrineScale(b.z), r = abs(b.w);
    vec2 base = shrineNearBase(b);
    vec2 w = (s - cam * (1. - kb)) / kb - base;
    if (abs(w.x) > r * 1.2) continue;
    // A skull is a dome with a narrower face under it; an ox skull a long narrow face. Only what stands out of
    // the water hides anything.
    vec2 e = b.w < 0. ? vec2(w.x / (.52 * r), (w.y + .22 * r) / (.85 * r)) : vec2(w.x / (r * (w.y < .15 * r ? .84 : 1.)), (w.y - .15 * r) / (r * (w.y < .15 * r ? .93 : .85)));
    seen *= max(smoothstep(.80, 1.02, length(e)), step(w.y, -b.y));
  }
  for (int i = 0; i < 4; i++) {
    vec4 h = SHRINE_HEAPS[i];
    if (place.z > h.y - .6 || (h.z < 0. && phone > .5)) continue;
    float kh = shrineScale(h.y), broad;
    float tall = shrineHeapSize(h, broad);
    vec2 w = (s - cam * (1. - kh)) / kh - vec2(shrineAside(h.x, .05) / kh, shrineLake(h.y));
    if (abs(w.x) > broad || w.y < 0. || w.y > tall) continue;
    seen *= step(broad * .92 * pow(max(0., 1. - w.y / tall), .6), abs(w.x));
  }
  return seen;
}
// 0 where the roof stands in front of a grain at `place` (the horns rise from behind it), else 1. The numbers are
// those of roof() and the gable in shrine.ts (half-width .47, lip .515, slope .110, lift .07, gable foot .632).
float shrineBehindRoof(vec3 place, float fit) {
  vec2 cam = uCamera / gScale;
  float k = shrineScale(place.z), ks = shrineScale(SHRINE_Z);
  vec2 l = (place.xy * k + cam * (k - ks) - vec2(0., shrineLine())) / fit;
  float x = abs(l.x), h = abs(l.y), a = min(x / .470, 1.2), lift = .070 * a * a * a;
  float eave = step(x, .48) * step(.507, h - lift) * step(h - lift * .7, .637);
  float t = clamp((h - .632) / .200, 0., 1.);
  float gable = step(x, .20 * pow(1. - t, 1.45)) * step(.624, h) * step(h, .832);
  return 1. - max(eave, gable);
}

// The cuts' clock, shared with shrine.look.glsl (which repeats it): each lane fires on its own beat, .7 s long.
// `into` is the time since this lane's stroke was drawn.
float shrineCutClock(float lane, out float beat) {
  float clock = uTime + lane * .37 + lane * lane * .05;
  beat = floor(clock / .7);
  return clock - beat * .7;
}

vec3 shrinePlaceAt(vec3 q, float material, float extra, Grain g, inout float glow, inout bool snap, inout float quick) {
  float fit = shrineFit();
  bool mirrored = extra >= .5;

  if (material < 10.) {
    // The shrine and its mirror image: q is (x, height above the waterline, depth).
    float k = shrineScale(q.z), up = abs(q.y);
    vec2 at = q.xy;
    if (material == 5.) {
      // The jaws breathe: upper and lower teeth part and close again.
      float jaw = up > .235 ? 1. : -1.;
      at.y += sign(q.y) * jaw * .007 * (.5 + .5 * sin(uTime * .8 + abs(q.x) * 6.));
    }
    if (material == 4.) glow = .78 + .22 * sin(uTime * 1.3);
    if (material == 8.) glow = .85 + .15 * sin(uTime * 2.1);
    if (mirrored) {
      // The mirror image ripples, more the deeper it lies, and whole bands of it slip sideways as a swell passes.
      // Every 4.6 s a slow swell runs down the reflection from the waterline and bends it as it goes.
      at.x += (.0012 + .010 * up) * sin(uTime * 1.5 + up * 34.);
      at.x += .0025 * up * sin(uTime * 2.3 - up * 120.);
      at.y -= .003 * sin(uTime * 1.1 + up * 40. + q.x * 9.);
      float swell = up - fract(uTime / 4.6) * 1.3 + .1;
      swell = exp(-swell * swell / .004);
      at.x += .016 * swell * sin(uTime * 2.6 + up * 55.);
      at.y -= .008 * swell;
    }
    vec3 place = vec3(at.x * fit / k, (shrineLine() + at.y * fit) / k, q.z);
    if (material == 6.) { glow *= shrineBehindRoof(place, fit); quick = 12.; }
    // The side walls open into a lattice only while the eye stands aside; at rest the hall has no frame.
    if (material == 9.) { glow *= smoothstep(.10, .40, abs(uCamera.x / gScale)); quick = 8.; }
    if (mirrored) { glow *= shrineSeen(place); quick = 10.; }
    return place;
  }

  if (material == 10.) {
    // Rings leave the island and widen toward the viewer, fading as they go.
    float t = cycle(q.y, .05, snap);
    float r = (.55 + 3.6 * t) * fit;
    float phi = (.03 + .94 * q.x) * 3.14159;
    float z = SHRINE_Z + .10 + r * sin(phi) * .85;
    vec3 place = vec3(r * cos(phi) + .012 * sin(uTime * .8 + phi * 9.), shrineLake(z), z);
    glow = 1.5 * smoothstep(0., .08, t) * pow(1. - t, 1.3) * (.6 + .4 * sin(uTime * 1.6 + g.a * TAU)) * shrineSeen(place);
    return place;
  }

  if (material == 11.) {
    // Ripples scattered over the lake: three rings round one point, waking one after another from the inside out,
    // then the site moves somewhere else. The grains creep round their ring.
    float site = floor(q.z + .5), ring = floor(q.y * 3. + .5);
    float life = 6. + 5. * hash2(site, 2.), offset = hash2(site, 3.);
    float epoch = floor(uTime / life + offset), t = fract(uTime / life + offset);
    if (floor((uTime - uDt) / life + offset) != epoch) snap = true;
    float z = mix(SHRINE_Z + .7, .7, pow(hash2(site, epoch * 2. + 11.), .8));
    float k = shrineScale(z);
    float xs = (hash2(site + 50., epoch * 2. + 12.) * 2. - 1.) * (uAspect + .25 + .5 * abs(1. - k));
    float age = t * 1.6 - ring * .22;
    float r = (.05 + .06 * hash2(site, 7.)) * (ring + 1.) * (.7 + .3 * clamp(age, 0., 1.));
    float phi = q.x * TAU + uTime * (.5 + .3 * g.a) * (hash2(site, 5.) < .5 ? -1. : 1.) / (ring + 1.);
    float rz = max(SHRINE_Z + .05, z + r * sin(phi));
    vec3 place = vec3(xs / k + r * cos(phi), shrineLake(rz), rz);
    glow = 1.2 * smoothstep(0., .15, age) * pow(max(0., 1. - age), 1.5) * shrineSeen(place);
    return place;
  }

  if (material == 12.) {
    // Glints ride the swell: bunches of specks that slide to and fro along lines across the far half of the lake,
    // so each bunch reads as a dash lying on the water. (Nearer the eye the sky chunk draws the swell.)
    float z = max(SHRINE_Z + .04, q.z + .10 * sin(uTime * .4 + q.x * 5.));
    float k = shrineScale(z);
    float sway = abs(fract(uTime * (.10 + .08 * g.a) + g.d) * 2. - 1.) * 2. - 1.;
    float xs = q.x * (uAspect + .2 + .5 * abs(1. - k)) + .07 * sway;
    vec3 place = vec3(xs / k, shrineLake(z), z);
    glow = 1.6 * pow(.5 + .5 * sin(uTime * (1.1 + 2.4 * g.b) + g.c * TAU), 3.) * shrineSeen(place);
    // Few over the mirror image, so it stays still water.
    glow *= mix(.15, 1., smoothstep(.40, .60, abs(xs) / fit));
    return place;
  }

  if (material == 18.) {
    // A thin shimmer along the far shore, left and right of the island.
    float k = shrineScale(SHRINE_Z);
    float xs = q.x * (uAspect + .65);
    vec3 place = vec3(xs / k, (shrineLine() + q.y) / k, SHRINE_Z);
    glow = smoothstep(.50, .60, abs(xs) / fit) * (.35 + .65 * pow(.5 + .5 * sin(uTime * (.8 + 2. * g.a) + g.b * TAU), 3.)) * shrineSeen(place);
    return place;
  }

  if (material == 13. || material == 14. || material == 19. || material == 20.) {
    // Bones standing in the lake: heaps and loose skulls in the middle distance (with their mirror images) and a
    // few right under the eye. On an upright phone only one heap a side and two bones in the corners stay.
    // The depth comes in steps of 1/32; its remainder says where the middle of this bone rests.
    float step32 = floor(q.z * 32.), z = (step32 + .5) / 32., middle = (q.z * 32. - step32 - .5) * 5.;
    float k = shrineScale(z), phone = shrinePhone();
    bool near = material == 14. || material == 20.;
    float xs = shrineAside(middle, near ? .12 : .05), h = q.y, low = 0.;
    if (material == 14.) {
      // The same move as shrineNearBase.
      xs = mix(xs, sign(middle) * (uAspect + (middle > 0. ? .15 : .05)), phone);
      low = phone * max(0., shrineLake(z) + .06 + .93 / k);
    }
    if (material > 18.) glow *= 1. - phone;
    float x = (xs + q.x) / k;
    if (h < 0.) glow = 0.;
    if (mirrored) {
      x += (.004 + .03 * h) * sin(uTime * 1.6 + h * 60. + z * 3.);
      h = -h * .92;
    }
    return vec3(x, shrineLake(z) + h - low, z);
  }

  if (material == 15.) {
    // Embers rise at every depth: specks far away, soft discs close to the eye.
    float z = q.z, k = shrineScale(z);
    float t = cycle(q.y, (.014 + .026 * g.a) * (.55 + .45 * k), snap);
    float low = z > SHRINE_Z ? max(-1.2, shrineLake(z) * k) : shrineLine() + .01;
    float xs = q.x > 2. ? (q.x - 3.) * fit : q.x * (uAspect + .15 + (.45 * uAspect + .12) * abs(1. - k));
    xs += (.02 + .03 * g.b) * sin(uTime * (.5 + g.c) + g.d * TAU + t * 11.);
    glow = smoothstep(0., .05, t) * (1. - smoothstep(.72, 1., t)) * (.55 + .45 * sin(uTime * (2. + 5. * g.c) + g.d * TAU));
    return vec3(xs / k, mix(low, 1.25, t) / k, z);
  }

  if (material == 17.) {
    // Red motes deep in the cloud, far behind everything, drifting.
    float k = shrineScale(q.z);
    float xs = q.x * max(.75, uAspect / 1.78) + .05 * sin(uTime * .11 + q.z);
    float ys = max(shrineLine() + .03, q.y + .012 * sin(uTime * .23 + g.a * TAU));
    glow = .35 + .65 * pow(.5 + .5 * sin(uTime * (.3 + .9 * g.c) + g.d * TAU), 2.);
    return vec3(xs / k, ys / k, q.z);
  }

  // Cuts (16): thin white slashes. Each of three lanes fires on its own clock, so one to three are almost always in
  // the air: drawn in an instant as a slightly bent blade arc, a red afterglow for a moment, then gone. Now and then
  // a lane cuts twice in a cross. They fall to the sides of the shrine; lane 0 stays close to the hand.
  float lane = floor(q.z + .5), beat;
  float into = shrineCutClock(lane, beat);
  if (floor((uTime - uDt + lane * .37 + lane * lane * .05) / .7) != beat) snap = true;
  float r1 = hash2(lane, beat), r2 = hash2(lane + 31., beat), r3 = hash2(lane + 57., beat);
  float r4 = hash2(lane + 83., beat), r5 = hash2(lane + 109., beat), r6 = hash2(lane + 151., beat);
  // Each at a depth of its own.
  float z = mix(-3.2, .5, r5);
  vec2 centre = vec2((r3 < .5 ? -1. : 1.) * (min(.8, uAspect * .8) + r1 * max(0., uAspect - 1.05)), mix(-.5, .72, r2));
  float reach = mix(.5, 1.0, r5) * mix(.45, 1., smoothstep(.55, 1.5, uAspect));
  if (lane == 0.) {
    // The one by the hand is short.
    centre = gHand + vec2(cos(r1 * TAU), sin(r1 * TAU)) * (.20 + .16 * r2);
    z = .35; reach *= .5;
  }
  // None of them may cross the shrine: their middle keeps out of it.
  float clear = min(.66 * fit, max(0., uAspect - .22));
  if (abs(centre.x) < clear) centre.x = (centre.x < 0. ? -1. : 1.) * clear;
  float angle = (r4 < .5 ? 1. : -1.) * mix(.9, 1.35, fract(r4 * 2.));
  // Half the grains draw a second stroke across the first, a moment later, when this beat is a cross.
  bool second = r6 < .35 && g.d < .5;
  if (second) { angle += 1.4; into -= .05; }
  vec2 stroke = vec2(cos(angle), sin(angle)), normal = vec2(-stroke.y, stroke.x);
  float taper = 1. - q.x * q.x;
  // It flies a little along its own line while it is drawn, so its grains are drawn as dashes along it; then it
  // hangs still in its afterglow.
  float fly = reach * 1.4 * clamp(into, 0., .10);
  float bend = (.04 + .02 * r1) * reach * (r2 < .5 ? -1. : 1.);
  vec2 at = centre + stroke * (q.x * reach * .5 + fly) + normal * (taper * (q.y * .0013 + bend) - bend * .6);
  float shown = hash2(lane + 7., beat) < .88 ? 1. : 0.;
  float drawn = smoothstep(0., .012, into - .035 * (q.x * .5 + .5));
  glow = shown * drawn * mix(1.8, .35, smoothstep(.05, .14, into)) * (1. - smoothstep(.26, .42, into)) * taper;
  quick = 60.;
  return vec3(at / shrineScale(z), z);
}

// While the shell opens it carries every grain that has not yet arrived along its front. Everything that rests on
// the lake far out to the sides (heaps, bones, glints, ripples, embers) lies in one narrow band of directions from
// the hand, so in flight those grains pile into two white patches on the waterline. They fly dim and light up as
// they arrive. This repeats the engine's arrival test (field.glsl: uWave, uOrigin and its project()): if the engine
// changes how the shell travels, this must follow; at worst the lake grains fly at full brightness again.
vec3 shrinePlace(vec3 q, float material, float extra, Grain g, inout float glow, inout bool snap, inout float quick) {
  vec3 place = shrinePlaceAt(q, material, extra, g, glow, snap, quick);
  if (material > 9.5 && material != 16. && material != 17.) {
    float k = 3.5 / max(.4, 3.5 - place.z);
    float span = min(length(place.xy * gScale * k + uCamera * (1. - k) - uOrigin), 4.4);
    float arrived = smoothstep(span - .02, span + .18, uWave * (.82 + .18 * g.a));
    glow *= mix(.18, 1., arrived);
  }
  return place;
}
