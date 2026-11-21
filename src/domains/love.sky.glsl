// 진안상애: a black sky with a pale glow along the horizon, and the wasteland itself as solid broken slabs.
// Grains cannot draw anything solid or dark, so the mass of the rubble is painted here: twelve rows of leaning
// slabs from right under the eye to far away, then three far ridges with swords too far to count. Every row
// has its own depth, so the rows slide against each other and hide one another as the eye moves.

// ======== MIRROR block: the rubble (the same lines, in the same order, in love.ts and love.field.glsl) ========
// Height of the ground: flat, with three heaps (loveMound is the heaps alone; loveGround adds -.62).
float loveMound(vec2 xz) {   // MIRROR: ground
  vec2 a = (xz - vec2(-1., -8.)) / vec2(2.6, 2.4);
  vec2 b = (xz - vec2(3.4, -12.)) / vec2(3.2, 3.);
  vec2 c = (xz - vec2(1.3, -3.6)) / vec2(1.3, 1.2);
  return 1.2 * exp(-dot(a, a)) + 1.6 * exp(-dot(b, b)) + .45 * exp(-dot(c, c));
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

// The skyline of a far ridge: blocks of several widths with tilted tops. x is in block widths.
float loveRidge(float x, float seed) {
  float wide = floor(x), fine = floor(x * 2.7 + seed);
  float h = .58 * skyHash(vec2(wide, seed)) + .30 * skyHash(vec2(fine, seed + 3.));
  h += (skyHash(vec2(fine, seed + 9.)) - .5) * .35 * (fract(x * 2.7 + seed) - .5);
  return h * (.35 + .65 * skyNoise(vec2(x * .21, seed)));
}

vec3 loveSky(vec2 d, vec2 cam, out vec3 rim) {
  rim = vec3(1., .86, .95);
  float pixel = fwidth(d.y);
  float fit = loveFit();
  vec3 glow = vec3(.36, .35, .43);
  vec3 colour = vec3(0.);   // what the solid things in front of the sky add up to
  float seen = 1.;          // how much of what lies behind them still shows

  // The rows of slabs, nearest first. A slab is a leaning block with a tilted top, inked like a drawing: a
  // pale top face, a grey side toward the light, a dark hatched side away from it, and a black outline.
  // love.ts builds the same slabs to lay grains along their edges: keep the two in step.
  for (int row = 0; row < 12; row++) {
    float z = LOVE_ROW_Z[row], k = 3.5 / (3.5 - z), far = float(row) / 11.;
    vec2 p = skyLayer(d, cam, z);
    p.x /= fit;
    float tall = loveTall(far), wide = loveWide(far);
    float lift = (p.y + .62 - loveMound(vec2(p.x, z))) / loveSquash(z);
    // Two sheets of mist drift between the rows, one each way.
    if (row == 4 || row == 8) {
      float way = row == 4 ? 1. : -.7;
      float sheet = skyFbm(vec2(p.x * .32 + uTime * .022 * way + z, p.y * .8 - z));
      colour += seen * vec3(.075, .072, .10) * smoothstep(.38, .78, sheet) * exp(-pow((lift - .3 * tall) / (1.1 * tall), 2.));
    }
    if (lift > tall * 1.4 + LOVE_SLOPE * .3 * wide + .05) continue;
    // The nearest rows are out of focus.
    float blur = pixel / k * (1. + 9. * smoothstep(1.25, 2., k));
    float cell = floor(p.x / wide);
    // Below the slabs lies the ground itself.
    float cover = 1. - smoothstep(-blur, blur, lift), tone = .16, rank = -1., top = 0.;
    for (int n = -2; n <= 2; n++) {
      float c = cell + float(n), id = float(row);
      float halfWide = loveSlabHalfWide(c, id, wide);
      float dx = p.x - loveSlabCentre(c, id, wide) - (loveDice(c, id, 3.) - .5) * LOVE_LEAN * lift;
      if (abs(dx) > halfWide + blur) continue;
      float order = loveDice(c, id, 5.);
      if (order < rank) continue;
      float below = loveSlabHeight(c, id, tall) + (loveDice(c, id, 4.) - .5) * LOVE_SLOPE * dx - lift;
      float inside = min(halfWide - abs(dx), below);
      float here = smoothstep(-blur, blur, inside);
      if (here <= 0.) continue;
      rank = order;
      cover = max(cover, here);
      float shadeBy = loveDice(c, id, 0.);
      float cap = wide * (.08 + .25 * loveDice(c, id, 6.));
      float split = (loveDice(c, id, 7.) - .5) * 1.3 * halfWide;
      top = below < cap ? 1. : 0.;
      // A lit top over two dark sides, the one away from the light darkest.
      float face = top > .5 ? 1. : (dx < split ? .35 : .15);
      float sharp = 1. - smoothstep(.5, 2., blur / (wide * .02));
      float hatch = step(.55, fract((dx * .7 + lift) / (wide * .07) + shadeBy * 5.));
      if (below > cap) face *= 1. - (dx >= split ? .5 : .16) * hatch * sharp;
      float edge = min(min(below, abs(below - cap)), halfWide - abs(dx));
      if (below > cap) edge = min(edge, abs(dx - split));
      tone = face * (.70 + .45 * shadeBy) * (1. - .8 * sharp * (1. - smoothstep(blur * .5, blur * 2., edge)));
    }
    // Near slabs are dark, far ones pale in the haze of the horizon. Only the top faces catch the light,
    // like the white tops of inked rubble; the sides stay nearly black, and the edge grains draw the blocks.
    vec3 body = mix(vec3(.05, .05, .07), vec3(.22, .22, .29), pow(far, 1.1)) * tone;
    body = mix(body, mix(vec3(.26, .26, .33), vec3(.32, .32, .40), far) * tone, top);
    body = mix(body, glow * .66, .8 * pow(far, 2.5));
    colour += seen * cover * body;
    seen *= 1. - cover;
    if (seen < .02) break;
  }

  // Three far ridges, nearest first, pale in the haze, with a field of swords on each: a thin upright line
  // with a short bar for the guard.
  for (int layer = 0; layer < 3 && seen > .02; layer++) {
    float f = float(2 - layer);
    float z = -46. + 12.5 * f;
    float k = 3.5 / (3.5 - z);
    vec2 p = skyLayer(d, cam, z);
    float block = 5.5 - 1.6 * f, tall = 5.4 - 1.9 * f;
    float w = pixel / k;
    float cell = block * .23;
    float here = floor(p.x / cell);
    float sword = 0.;
    for (int n = -1; n <= 1; n++) {
      float c = here + float(n);
      vec2 r = vec2(skyHash(vec2(c, 31. + f)), skyHash(vec2(c, 47. + f)));
      float x0 = (c + .5 + (r.x - .5) * .7) * cell;
      float foot = -.62 + tall * loveRidge(x0 / block + 13. * f, 7. * f) - .05;
      float height = .75 + .5 * r.y;
      float lift = p.y - foot;
      float off = p.x - x0 - (r.y - .5) * .45 * lift;
      float blade = (1. - smoothstep(.3 * w, 1.3 * w, abs(off))) * step(0., lift) * step(lift, height);
      float guard = (1. - smoothstep(3. * w, 4.5 * w, abs(off))) * (1. - smoothstep(.5 * w, 1.6 * w, abs(lift - height * .72)));
      sword = max(sword, max(blade, guard) * step(.18, r.x));
    }
    colour += seen * sword * vec3(.50, .50, .62);
    seen *= 1. - sword;
    float top = -.62 + tall * loveRidge(p.x / block + 13. * f, 7. * f);
    float under = 1. - smoothstep(-w, w, p.y - top);
    vec3 shade = glow * (.62 - .14 * f) * (1. - .35 * smoothstep(0., 1.2, top - p.y));
    colour += seen * under * shade;
    seen *= 1. - under;
  }

  // The sky: black above, a pale glow along the horizon, which follows the eye.
  float up = d.y - cam.y;
  float mist = skyFbm(vec2(d.x * .8 + uTime * .012, d.y * 2.6));
  vec3 sky = vec3(.004, .004, .011) + glow * exp(-pow(max(up, 0.) * 1.9, 1.3)) * (.8 + .4 * mist);
  sky += vec3(.07, .05, .08) * exp(-abs(up) * 9.);
  colour += seen * sky;

  // Mist drifts low over the rubble.
  float low = skyFbm(vec2(d.x * .5 + uTime * .016 + 5., d.y * 1.6 - uTime * .004));
  colour += vec3(.050, .046, .072) * smoothstep(.40, .80, low) * exp(-pow((up + .12) / .30, 2.));
  return colour;
}
