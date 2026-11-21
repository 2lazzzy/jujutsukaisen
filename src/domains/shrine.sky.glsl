// 복마어주자: a black sky marbled with deep red cloud far behind, a teal lake in perspective below the far shore,
// the shrine's own darkness and the dull glow of its paint (so cloud and water cannot show through it, and so the
// grains have something to burn on), and the dark shapes of the bones that stand nearer the eye.
// The depth, tilt, waterline and fit are those of shrine.field.glsl (and shrine.ts): keep them in sync.
const float SHRINE_SKY_Z = -5., SHRINE_SKY_TILT = .039;
float shrineSkyWide() { return smoothstep(.9, 1.3, uAspect); }
float shrineSkyPhone() { return 1. - smoothstep(.6, .9, uAspect); }
float shrineSkyLine() { return mix(mix(-.02, .03, shrineSkyWide()), .09, shrineSkyPhone()); }
float shrineSkyFit() { return min(1., uAspect / .47) * mix(mix(1., .94, shrineSkyWide()), .84, shrineSkyPhone()); }
// The same lists as HEAPS and NEAR in shrine.ts and SHRINE_HEAPS / SHRINE_NEAR in shrine.field.glsl: keep in sync.
const vec4 SHRINE_SKY_HEAPS[4] = vec4[4](
  vec4(-1.30, -3.0, 5., 3.5), vec4(-.92, -4.3, -3., 2.), vec4(1.10, -3.6, 4., 3.5), vec4(1.62, -2.1, -3., 2.));
const vec4 SHRINE_SKY_NEAR[6] = vec4[6](
  vec4(-1.56, .050, 1.95, .092), vec4(-1.22, .030, 1.45, .062), vec4(-1.80, .020, 1.25, .058),
  vec4(1.62, .100, 1.85, -.088), vec4(1.20, .026, 1.40, .058), vec4(1.86, .034, 1.15, .060));

float shrineSkyAside(float x, float push) {
  float wide = smoothstep(.55, 1.5, uAspect);
  return sign(x) * (uAspect - (1.78 - abs(x)) * mix(.12, 1., wide) + push * (1. - wide));
}

// Value noise with small coordinates. The engine's skyFbm adds 17.3 per octave, and at those coordinates its hash
// shows faint regular stripes once the contour bands below amplify the finest octave; this one stays near the origin
// and stops an octave earlier.
float shrineFbm(vec2 p) {
  float sum = 0., weight = .5;
  for (int octave = 0; octave < 4; octave++) { sum += weight * skyNoise(p); p = p * 2.03 + vec2(1.31, 2.17); weight *= .5; }
  return sum / .9375;
}
// Red cloud marbled like ink on water: billows with brighter veins along their contour lines, soft dark pockets
// between them that keep thin red veins.
float shrineCloud(vec2 p, float seed, float speed) {
  float t = uTime * speed;
  vec2 warp = vec2(shrineFbm(p * .75 + vec2(t, seed)), shrineFbm(p * .75 + vec2(4.7 + seed, 1.9 - t)));
  float n = shrineFbm(p * 1.5 + 2.6 * warp);
  // Contour lines of the noise: bands that are lighter and darker in turn, with a bright thread between them.
  float wave = sin(n * 20.);
  float band = smoothstep(-1., .9, wave);
  float vein = pow(1. - abs(wave), 5.);
  float mass = smoothstep(.20, .70, .5 * (warp.x + warp.y) + .35 * (n - .5));
  return mass * ((.14 + .62 * smoothstep(.25, .75, n)) * (.45 + .55 * band) + .40 * vein) + (1. - mass) * (.05 + .16 * vein) * (.4 + .6 * band);
}

// Crests of the swell: thin lines across the lake (w is a point of its plane: x and depth) that wander, break into
// dashes and drift toward the viewer. `freq` is how many lie in one unit of depth.
float shrineCrest(vec2 w, float freq, float speed, float sharp) {
  float phase = w.y * freq + uTime * speed + 2.6 * skyNoise(vec2(w.x * 1.1, w.y * .5 + freq));
  float broken = smoothstep(.38, .72, skyNoise(vec2(w.x * 2.1 + freq, floor(phase / TAU + .5) * 7.31 + uTime * .05)));
  return pow(.5 + .5 * cos(phase), sharp) * broken;
}

// A horn as a dark crescent: the same base, bend, tip and thickness as in shrine.ts.
float shrineHorn(vec2 x, vec2 b, vec2 c, vec2 t, float w) {
  float cover = 0.;
  // The curve starts a little before its base, behind the roof.
  vec2 from = mix(mix(b, c, -.25), mix(c, t, -.25), -.25);
  for (int i = 1; i <= 8; i++) {
    float s = -.25 + 1.25 * float(i) / 8.;
    vec2 to = mix(mix(b, c, s), mix(c, t, s), s);
    vec2 pa = x - from, ba = to - from;
    float on = clamp(dot(pa, ba) / dot(ba, ba), 0., 1.);
    float along = -.25 + 1.25 * (float(i) - 1. + on) / 8.;
    float width = w * pow(clamp(1. - along, 0., 1.), .9) + .002;
    cover = max(cover, 1. - smoothstep(width * .75, width * 1.1 + .003, length(pa - ba * on)));
    from = to;
  }
  return cover;
}

// Where the resting eye would see the point of the layer at perspective k that lies under this pixel: x and the
// height above the waterline. Below the waterline the picture is folded over (and wobbles): the mirror image.
vec2 shrineRest(vec2 d, vec2 cam, float k, float fit, float wobble) {
  vec2 l = (d - cam * (1. - k) - vec2(0., shrineSkyLine())) / fit;
  return l.y < 0. ? vec2(l.x + wobble / fit, -l.y) : l;
}

// Everything solid about the shrine: rgb is the dull glow of its paint, a how much it hides of what is behind.
vec4 shrineBody(vec2 l) {
  float x = abs(l.x), h = l.y;
  float a = min(x / .470, 1.2), lift = .070 * a * a * a;
  // The hall's darkness fades out at its sides instead of ending in a hard edge.
  float hall = (1. - smoothstep(.31, .36, x)) * (1. - smoothstep(.500, .508, h));
  // The numbers are those of roof(), the gable and moundTop in shrine.ts.
  float under = (1. - smoothstep(.40, .42, x)) * smoothstep(.456, .464, h) * (1. - smoothstep(.506, .512, h - lift));
  float eave = (1. - smoothstep(.468, .482, x - .03 * clamp((h - .515) / .11, 0., 1.))) * smoothstep(.501, .509, h - lift) * (1. - smoothstep(.630, .638, h - lift * .7));
  float t = clamp((h - .632) / .200, 0., 1.);
  float gable = (1. - smoothstep(-.005, .005, x - .20 * pow(1. - t, 1.45))) * step(.624, h) * (1. - step(.832, h));
  float top = .12 * pow(max(0., 1. - pow(x / .40, 2.3)), .6) * (1. - .22 * exp(-(x / .10) * (x / .10)));
  float mound = (1. - smoothstep(-.006, .006, h - top)) * step(x, .41);
  float cover = max(max(hall, max(under, eave)), max(gable, mound));

  float centre = 1. - smoothstep(.04, .46, x);
  float v = clamp((h - lift - .515) / .110, 0., 1.);
  // Dark gaps between the five rows of tiles.
  float rows = smoothstep(.0, .06, fract(v * 5.) - .02) * (1. - smoothstep(.9, 1., fract(v * 5.)));
  vec3 paint = eave * mix(vec3(.11,.014,.003), vec3(.26,.105,.016), centre) * (1. - .45 * v) * (.25 + .75 * rows);
  paint += hall * vec3(.012,.001,0.);
  paint += hall * smoothstep(.430, .440, h) * vec3(.085,.009,.003) * (1. - .5 * smoothstep(.275, .34, x));
  float px = (x - .200) / .031;
  paint += hall * exp(-px * px * .9) * smoothstep(.07, .10, h) * (1. - smoothstep(.435, .455, h)) * vec3(.34,.046,.008);
  paint += gable * vec3(0.,.024,.016);
  // The emblem's pale glow, breathing a little red round its edge.
  float pulse = .5 + .5 * sin(uTime * 1.3);
  float disc = length(vec2(x, h - .700));
  paint += vec3(.03,.10,.10) * (1. - smoothstep(.030, .046, disc)) + vec3(.07,0.,.01) * pulse * exp(-pow((disc - .05) / .014, 2.));
  paint += mound * vec3(0.,.011,.015);
  // A pale haze where the teeth stand: round the arch of the great maw, along its jaw, and in the side mouths.
  float arch = pow(x / .114, 3.2) + pow(max(0., h - .262) / .134, 2.8);
  float teeth = smoothstep(.30, .85, arch) * (1. - smoothstep(1., 1.25, arch)) * step(.255, h) * step(x, .13);
  float jaw = h - .100 - .052 * pow(min(x / .110, 1.), 2.2);
  teeth += smoothstep(-.012, .004, jaw) * (1. - smoothstep(.035, .075, jaw)) * step(x, .118);
  vec2 m = vec2(x - .268, h);
  float ring = pow(abs(m.x) / .050, 2.) + pow(max(0., m.y - .214) / .090, 2.4);
  teeth += .8 * smoothstep(.20, .85, ring) * (1. - smoothstep(1., 1.3, ring)) * step(.205, m.y) * step(abs(m.x), .056);
  float low = m.y - .124 - .036 * m.x * m.x / .0025;
  teeth += .8 * smoothstep(-.010, .004, low) * (1. - smoothstep(.020, .050, low)) * step(abs(m.x), .054);
  paint += vec3(.012,.050,.062) * teeth;
  // A faint red breath inside the maw.
  float mouth = (1. - smoothstep(.8, 1., pow(x / .105, 2.) + pow((h - .20) / .17, 2.))) * step(.10, h);
  paint += vec3(.06,0.,.004) * (.5 + .5 * sin(uTime * .9)) * mouth;
  return vec4(paint, cover);
}

vec3 shrineSky(vec2 d, vec2 cam, out vec3 rim) {
  rim = vec3(1.,.24,.08);
  float fit = shrineSkyFit(), phone = shrineSkyPhone();
  float ks = 3.5 / (3.5 - SHRINE_SKY_Z), yw = shrineSkyLine() / ks;
  // The far shore on screen. Below it the picture is folded over: the same sky and shrine upside down, rippling.
  float line = shrineSkyLine() + cam.y * (1. - ks);
  float deep = max(0., line - d.y);
  bool lakeSide = d.y < line;
  // The same ripple and slow swell as the mirrored grains (shrinePlace in the field chunk).
  float swell = deep / fit - fract(uTime / 4.6) * 1.3 + .1;
  swell = exp(-swell * swell / .004);
  float wobble = lakeSide ? (.003 + .022 * deep) * sin(deep * 34. - uTime * 1.5) + .0035 * deep * sin(deep * 120. + uTime * 2.3) + .016 * fit * swell * sin(uTime * 2.6 + deep * 55.) : 0.;
  vec2 e = lakeSide ? vec2(d.x + wobble, 2. * line - d.y) : d;

  // The point of the lake's plane under this pixel (used below; the derivative must be taken outside any branch).
  float slope = yw - SHRINE_SKY_TILT * (3.5 - SHRINE_SKY_Z) - cam.y;
  float k = max(ks, (d.y - cam.y - 3.5 * SHRINE_SKY_TILT) / slope);
  float wx = (d.x - cam.x * (1. - k)) / k, wz = 3.5 - 3.5 / k;
  float fine = 1. - smoothstep(.3, 1.4, fwidth(wz) * 13.);

  // Cloud on far layers that slide against each other; more of it to the upper left, black to the right.
  // The two layers drift at different speeds, so they slide against each other even when the eye is still.
  float c1 = shrineCloud((e - cam * .95) * .95 + vec2(7. + uTime * .012, 2.), 0., .03);
  float c2 = lakeSide ? 0. : shrineCloud((e - cam * .86) * .52 + vec2(-3. - uTime * .02, 11.), 3., -.045);
  float lit = .38 + .62 * smoothstep(.9, -1., e.x / max(uAspect, .8) - .35 * e.y);
  vec3 cloud = vec3(.014,0.,.004) + vec3(.60,.016,.030) * c1 * lit + vec3(.34,.006,.022) * c2 * (.5 + .5 * lit);
  cloud *= .25 + .75 * smoothstep(0., .34, e.y - line);

  // The shrine: its body in the shrine's own layer, the horns in two layers behind it.
  vec2 l = shrineRest(d, cam, ks, fit, wobble);
  vec4 body = shrineBody(l);
  vec2 inner = shrineRest(d, cam, 3.5 / 11.3, fit, wobble), outer = shrineRest(d, cam, 3.5 / 10.3, fit, wobble);
  float horns = 0.;
  if (abs(inner.x) < .6 && inner.y > .5 && inner.y < 1.) {
    horns = max(shrineHorn(vec2(abs(inner.x), inner.y), vec2(.130,.645), vec2(.305,.825), vec2(.122,.890), .060),
                shrineHorn(vec2(abs(outer.x), outer.y), vec2(.268,.640), vec2(.440,.805), vec2(.310,.880), .052));
  }
  horns *= 1. - body.a;
  float hidden = max(body.a, horns * .92);
  // Light spilling from the tiles and the pillars onto the air round them.
  vec3 spill = vec3(.12,.040,.005) * exp(-pow(length((l - vec2(0., .572)) * vec2(1.7, 8.)), 2.))
             + vec3(.05,.009,.002) * exp(-pow(length((vec2(abs(l.x) - .20, l.y - .27)) * vec2(13., 3.6)), 2.));
  vec3 shrine = body.rgb + vec3(.010,.012,.050) * horns + spill;

  vec3 color;
  if (!lakeSide) {
    color = cloud * (1. - .96 * hidden) + shrine;
  } else {
    // The lake: long streaks that run toward the viewer, slow pools, and panes of light like the far shore's glow.
    float streak = skyFbm(vec2(wx * 3., wz * .30 - uTime * .02));
    float pool = skyFbm(vec2(wx * .8 + 3., wz * .45 + 1.));
    vec3 water = vec3(0.,.034,.044) + vec3(0.,.15,.16) * smoothstep(.36, .80, streak) * smoothstep(.34, .64, pool);
    // Tall panes of teal light standing in the water, as if the far shore's glow were reflected in columns.
    vec2 pane = vec2((d.x - cam.x * .7) * 3.4, deep * .9 + 1.7);
    float panes = smoothstep(.48, .78, skyNoise(pane)) * (.45 + .55 * skyNoise(pane * vec2(2.3, 6.3) + 9.));
    water += vec3(0.,.17,.18) * panes * exp(-deep * .55) * (.35 + .65 * smoothstep(.15, .5, abs(d.x - cam.x * .7) / max(.3, fit)));
    // A deep teal body that fills the whole lake, brighter off to the sides of the mirror image.
    water += vec3(0.,.045,.052) * (.5 + .5 * smoothstep(.3, .8, pool)) * (1. - .5 * exp(-deep * 4.));
    // The swell: broken dashes lying across the lake, closer together toward the far shore, and long slow crests
    // that widen as they come under the eye.
    // In the mirror's column the lake is still: the swell lines there are damped, so they do not cut the mirror
    // image into shelves.
    float still = 1. - .75 * (1. - smoothstep(.38, .60, abs(l.x)));
    float ripple = skyNoise(vec2(wx * 2.2 + uTime * .05, wz * 13. - uTime * .5)) * skyNoise(vec2(wx * .7, wz * 3.1 + 5.));
    water += vec3(0.,.16,.17) * smoothstep(.30, .58, ripple) * fine * still;
    float near = smoothstep(-3.5, 1., wz);
    water += vec3(.01,.20,.21) * shrineCrest(vec2(wx, wz), 5.5, .35, 14.) * (.25 + .75 * near) * mix(still, 1., near)
           + vec3(0.,.12,.13) * shrineCrest(vec2(wx + 3.7, wz), 17., .8, 5.) * fine * (1. - .6 * near) * (.5 + .5 * near) * still;
    // Rings leaving the island: the grains draw their bright edge (material 10), this is the swell under it.
    float rd = length(vec2(wx, (wz - SHRINE_SKY_Z - .10) / .85)) / fit;
    float ring = pow(.5 + .5 * cos((rd - .55) / 3.6 * 6. * TAU - uTime * .05 * 6. * TAU), 5.);
    water += vec3(0.,.085,.095) * ring * smoothstep(.5, .9, rd) * (1. - smoothstep(2.2, 4.1, rd));
    water += vec3(.02,.13,.14) * exp(-deep * 22.) * mix(.25, 1., smoothstep(.38, .60, abs(l.x)));
    water *= 1. - .12 * smoothstep(.4, 1.2, deep);
    // The shrine upside down in it, and a little of the sky, strongest by the far shore.
    water *= 1. - .62 * hidden;
    color = water + cloud * vec3(.55,.50,.62) * mix(.20, .60, exp(-deep * 3.)) * (1. - .96 * hidden) + shrine * vec3(.72,.82,.90);
  }

  // Heaps of bones in the middle distance: low dark mounds in their own layers, a little narrower than the bones
  // on them (so they never show past them), and darker water under them. The size is shrineHeapSize in the field
  // chunk. On a phone only one heap a side stays.
  for (int i = 0; i < 4; i++) {
    vec4 h = SHRINE_SKY_HEAPS[i];
    float kh = 3.5 / (3.5 - h.y), keep = h.z < 0. ? 1. - phone : 1.;
    vec2 w = (d - cam * (1. - kh)) / kh - vec2(shrineSkyAside(h.x, .05) / kh, yw - SHRINE_SKY_TILT * (h.y - SHRINE_SKY_Z));
    // Only the skulls, not the ox skull on top, and 85% of their footprint, so the shape never shows past them.
    float tall = (.11 + (floor(h.w) - 1.) * .080) * .88, broad = (abs(h.z) * .059 + .035) * .85;
    float up = w.y < 0. ? -w.y / .92 : w.y;
    float dome = broad * pow(max(0., 1. - up / tall), .45);
    float inside = smoothstep(-.010, .012, dome - abs(w.x)) * (1. - smoothstep(tall - .02, tall, up)) * keep;
    color = w.y < 0. ? color * (1. - .30 * inside) : mix(color, vec3(.010,.030,.036), .80 * inside);
  }
  // Bones right under the eye: large dark shapes with soft edges, out of focus. On a phone the first of each side
  // slides into its corner and the rest go (shrineNearBase in the field chunk).
  for (int i = 0; i < 6; i++) {
    vec4 b = SHRINE_SKY_NEAR[i];
    float kb = 3.5 / (3.5 - b.z), r = abs(b.w);
    float keep = i == 0 || i == 3 ? 1. : 1. - phone;
    float lake = yw - SHRINE_SKY_TILT * (b.z - SHRINE_SKY_Z);
    vec2 base = vec2(mix(shrineSkyAside(b.x, .12), sign(b.x) * (uAspect + (b.x > 0. ? .15 : .05)), keep * phone) / kb, lake + b.y - keep * phone * max(0., lake + .06 + .93 / kb));
    vec2 w = (d - cam * (1. - kb)) / kb - base;
    vec2 o = b.w < 0. ? vec2(w.x / (.52 * r), (w.y + .22 * r) / (.85 * r)) : vec2(w.x / (r * (w.y < .15 * r ? .84 : 1.)), (w.y - .15 * r) / (r * (w.y < .15 * r ? .93 : .85)));
    // Above the water the bone itself; below it a fainter shadow lying on the lake.
    float above = smoothstep(-b.y - .012, -b.y + .012, w.y);
    color *= 1. - keep * mix(.35, .94, above) * (1. - smoothstep(.74, 1.06, length(vec2(o.x, above > .5 ? o.y : (-2. * b.y - w.y - .15 * r) / r))));
  }
  return color;
}
