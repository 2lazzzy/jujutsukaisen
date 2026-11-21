// 감합암예정: a wire gymnasium that stands still, a mass hanging in the middle of it, and tendrils that crawl
// from the mass over the ceiling toward the viewer. The beast in the foreground only breathes.
//
// Much of this is laid out "as seen": a place on the screen plus a depth factor k (1 on the screen plane, 0.2 at
// the far wall, 2 right in front of the eye). gardenLift turns that into a real place in space, so everything
// still slides with the eye as its depth demands.
const float GARDEN_BEAST_K = 1.85;
const float GARDEN_TENDRILS = 36.;

vec3 gardenLift(vec2 seen, float k) { return vec3(seen / k, 3.5 - 3.5 / k); }

// Where the beast stands on the screen and how large: lower and smaller on an upright phone. Its anchor follows a
// third of the eye's offset (cam, design units), so it still slides far against the room but its hand never
// covers the mass. (gardenBeastAnchor in garden.look.glsl and garden.sky.glsl is the same.)
void gardenBeastFrame(vec2 cam, out vec2 anchor, out float size) {
  float wide = smoothstep(.5, 1.5, uAspect);
  size = mix(.56, 1., wide);
  anchor = vec2(mix(uAspect - .06, max(uAspect - .70, 1.08), wide), mix(-.72, -.22, wide))
       + cam * vec2(cam.x > 0. ? .85 : .55, .35)
         + vec2(.012 * sin(uTime * .7), .008 * sin(uTime * .9 + 1.));
}

// One tendril: its place on the screen (xy) and its depth factor (z) at `phase` (0 to 1) along it.
// Branch 0 is the tendril itself; branches 1 to 3 leave it part way and wander off. `s` returns the distance
// from the root and `kHeld` the depth factor at the place `held` along it.
vec3 gardenTendril(float id, float branch, float phase, float held, vec2 root, out float s, out float kHeld) {
  float wide = smoothstep(.5, 1.5, uAspect);
  float r1 = hash2(id, 1.), r2 = hash2(id, 2.), r3 = hash2(id, 3.), r4 = hash2(id, 4.), r5 = hash2(id, 5.);
  // Of every six, one heads for the far wall, two stay in the middle of the hall, two reach the screen plane
  // and one comes right up to the eye.
  float kind = mod(id, 6.);
  bool deep = kind < .5, close = kind == 4., near = kind == 2. || kind == 5.;
  float kEnd = deep ? mix(.19, .27, r2) : close ? mix(1.45, 2.0, r2) : near ? mix(.95, 1.35, r2) : mix(.50, .90, r2);
  // They fan out from a little below level on the right, over the top, to a little below level on the left,
  // more of them upward than sideways (the fan is flattened under the ceiling, so the sides would crowd).
  float fan = (id + .5 + .6 * (r1 - .5)) / GARDEN_TENDRILS * 2. - 1.;
  float angle = 1.5708 + sign(fan) * pow(abs(fan), 1.3) * 2.02;
  // Two of the near ones bend down past the side walls toward the lower corners and frame the picture.
  bool low = id == 4. || id == 34.;
  if (low) angle = id == 4. ? -.40 : 3.55;
  s = phase;
  float sk = held;
  float swing = 0., fork = 0., drift = 0., shorter = 1., bend = close ? 1. : 1.4;
  if (branch > .5) {
    float seed = id * 4. + branch;
    float b1 = hash2(seed, 11.), b2 = hash2(seed, 12.), b3 = hash2(seed, 13.);
    fork = mix(.12, .60, b1);
    s = mix(fork, 1., phase);
    sk = mix(fork, 1., held);
    float v = s - fork;
    swing = (b2 < .5 ? -1. : 1.) * (.55 * pow(v, 1.1) + .10 * v * sin(v * 20. + b3 * TAU - uTime * .4));
    // The thinnest branches jitter like lightning.
    if (branch > 2.5) swing += .06 * v * sin(v * 55. + b1 * TAU + uTime * .9);
    drift = b3 - .5;   // a branch comes nearer than its tendril, or falls behind it
    shorter = 1. - .25 * v;
  }
  kHeld = mix(.375, kEnd, pow(sk, bend)) * (1. + .06 * sk * sin(sk * 5. + r1 * TAU)) * (1. + drift * (sk - fork));
  float k = mix(.375, kEnd, pow(s, bend)) * (1. + .06 * s * sin(s * 5. + r1 * TAU)) * (1. + drift * (s - fork));
  vec2 crown = vec2(cos(angle) * .20, sin(angle) * .03) * mix(.6, 1., wide);
  // It sets off any which way, so that they tangle over the mass, then turns to its own heading,
  // curls one way or the other and wavers like a root.
  angle += (r5 - .5) * 1.5 * (1. - smoothstep(0., .32, s)) + (r4 - .5) * (low ? .3 : 1.2) * pow(s, 1.2) + swing
         + sqrt(s) * (.13 * sin(s * 5. + r5 * TAU + uTime * .21) + .05 * sin(s * 13. + r4 * TAU - uTime * .33));
  vec2 dir = vec2(cos(angle), sin(angle));
  // The ones that come to the eye droop over their last stretch, so they hang down across the top of the picture,
  // large and soft, in front of everything.
  if (close || low) dir.y = mix(dir.y, -.25, smoothstep(.6, 1., s));
  float reach = mix(.85, 1.2, r3) * pow(s, .9) * shorter * (deep ? .40 : 1.);
  // They leave from all along the crown of the mass, not from one point, and spread under the ceiling.
  vec2 at = root + crown + dir * reach * vec2(1.75 * mix(.5, 1., wide), dir.y > 0. ? .74 : low ? 1.25 : .50);
  // A few of the near ones lean toward the hand.
  if (id == 8. || id == 17. || id == 26.) at += (gHand - at) * .42 * smoothstep(.25, 1., s);
  return vec3(at, k);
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

vec3 gardenPlace(vec3 q, float material, float extra, Grain g, inout float glow, inout bool snap, inout float quick) {
  float wide = smoothstep(.5, 1.5, uAspect);
  float fit = clamp(uAspect / 1.5, .46, 1.);   // the hall is narrower on an upright phone
  float ms = mix(.90, 1.12, wide);             // and the mass a little smaller
  float bob = .03 * sin(uTime * .5);           // the mass bobs; its tendrils and tentacle follow
  vec2 root = vec2(0., (.22 + bob + .90 * ms) * .375);   // where the tendrils leave the mass, as seen
  vec3 mass = vec3(0., .22 + bob, -5.5);       // the middle of the mass

  if (material < 3.5) {
    // The room. Light runs out along the floor from under the mass; the lattice only flickers a little.
    float away = length(vec2(q.x, q.z + 5.5));
    glow = .70 + .55 * pow(.5 + .5 * sin(away * 1.1 - uTime * 1.3), 4.);
    if (material == 3.) glow = .75 + .40 * pow(.5 + .5 * sin(q.z * .9 + q.y * 2. + uTime * .9), 3.);
    return vec3(q.x * fit, q.y, q.z);
  }
  if (material == 4.) {
    float id = floor(q.z), branch = floor(fract(q.z) * 4.);
    // Each grain keeps to its own stretch of the tendril: it slides outward a little way, fades and starts again,
    // so the whole tendril flows away from the mass. On the way it holds the depth k0 of the middle of its
    // stretch and is put where, from the eye's present place, it covers the tendril: a grain's dash follows its
    // motion in space, and at one depth that motion runs along the line the eye sees.
    float phase = cycle(g.c, .40 + .35 * g.a, snap);
    float s, k0;
    vec3 at = gardenTendril(id, branch, clamp(q.x + .09 * (phase - .5), 0., 1.), q.x, root, s, k0);
    at.xy += uCamera / gScale * (k0 - at.z);
    // Every third tendril is a thick trunk. All of them taper from the root to the tip.
    float thick = k0 * (.024 * pow(1. - s, 2.) + .0100) * (branch < .5 ? (mod(id, 3.) == 1. ? 2.3 : 1.) : branch > 2.5 ? .40 : .65);
    // The ones that droop toward the eye swell as they hang down, so they cross the top of the picture as thick,
    // soft strands.
    if (mod(id, 6.) == 4. && branch < .5) thick *= 1. + 1.6 * smoothstep(.45, 1., s);
    // |q.y| below a third is the bright core, the rest a sheath of glow around it.
    at.xy += 3.4 * thick * abs(q.y) * vec2(cos(g.b * TAU), sin(g.b * TAU));
    float beat = hash2(id, 1.);
    float pulse = pow(.5 + .5 * sin(TAU * (s * 2.2 - uTime * .30 + beat)), 10.) + .6 * pow(.5 + .5 * sin(TAU * (s * 5. - uTime * .55 + beat * 3.)), 16.);
    glow = smoothstep(0., .18, phase) * (1. - smoothstep(.82, 1., phase)) * smoothstep(0., .03, s) * (1. - smoothstep(.90, 1., s)) * (.85 + 1.4 * pulse)
         * (smoothstep(0., .15, s) * .6 + .4);   // dimmer where they all knot over the crown
    // Now and then a whole tendril flickers like a discharge.
    if (hash2(id, floor(uTime * 2.5 + beat * 7.)) > .93) glow *= 1.5 + .7 * sin(uTime * 38. + beat * 9.);
    quick = 9.;   // the fade at each end of a stretch must be over before the grain starts again
    return gardenLift(at.xy, k0);
  }
  if (material == 5.) {
    // A flare where a tendril knots: a soft round bloom that swells and fades.
    float s, k0;
    float along = .20 + .50 * hash2(q.x, 21.);
    vec3 at = gardenTendril(mod(q.x * 5. + 1., GARDEN_TENDRILS), 0., along, along, root, s, k0);
    float twinkle = pow(.5 + .5 * sin(uTime * (1.2 + 2. * hash2(q.x, 22.)) + q.x * 2.), 2.);
    glow = .35 + .65 * twinkle;
    vec2 ray = q.yz;
    // The first two are the glare where all the tendrils meet, over the crown of the mass.
    if (q.x < 1.5) { at = vec3(root + vec2(q.x < .5 ? -.03 : .04, .015), .375); ray *= 1.4; glow = .6 + .3 * twinkle; }
    return gardenLift(at.xy + ray * .06 * at.z * (.8 + .3 * twinkle), at.z);
  }
  if (material == 6. || material == 7.) {
    // An upside-down jellyfish: three skirts, widest at the crown and narrowing downward, each off the middle and
    // tilted a little. Each is a dome whose hem hangs in a few deep lappets of uneven depth, ruffled finely along
    // the edge. The lappets lift and fall. KEEP IN SYNC with gardenMass in garden.look.glsl and garden.sky.glsl.
    float top = gardenTierTop(q.z), drop = gardenTierDrop(q.z), rim = gardenTierRim(q.z), lappets = gardenTierLappets(q.z);
    float quarter = q.y * 1.5708, hem = pow(q.y, 3.);
    float lappet = pow(abs(sin(q.x * lappets * .5)), .55);
    float uneven = .08 + .22 * gardenUneven(floor(q.x * lappets / TAU), q.z);
    float breath = sin(uTime * .8 + q.z * 2.1 + q.x);
    float r = rim * pow(sin(quarter), .7) * (1. + hem * (.09 * lappet - .03 + .03 * breath)) * (1. + .06 * sin(q.x * 23. + uTime * .6) * hem);
    float v = -drop * (1. - cos(quarter)) - hem * lappet * (uneven + .03 * breath);
    float tilt = gardenTierTilt(q.z);
    vec2 side = turn(tilt) * vec2(r * cos(q.x), v);
    return mass + vec3(side.x + gardenTierOff(q.z), top + side.y, r * sin(q.x) * .85) * ms;
  }
  if (material == 17.) {
    // The disc where the mass opens: spokes from the middle and a rim of small ovals, turning slowly.
    float a = q.x * (q.z < .5 ? 1. : TAU / 12.) + uTime * .12;
    vec2 at = GARDEN_DISC.zw * (q.z < .5 ? q.y * (.62 + .38 * hash2(floor(q.x * 2.55 + .5), 41.)) : 1.) * vec2(cos(a), sin(a));
    if (q.z > .5) at += vec2(-sin(a), cos(a)) * .038 * cos(q.y) + vec2(cos(a), sin(a)) * .022 * sin(q.y);
    glow = .8 + .4 * sin(uTime * 1.3 - q.y * 6.);
    return mass + vec3(GARDEN_DISC.x + at.x, GARDEN_DISC.y + at.y, .24 + .25 * at.y) * ms;
  }
  if (material == 8.) {
    // Seven oral arms: frilled ribbons hanging from the bottom of the column, swaying.
    float arm = q.x, h = hash2(arm, 31.);
    float a = arm / 7. * TAU + .4 + .3 * h, down = q.y;
    float sway = .06 * down * sin(down * 7. - uTime * 1.1 + arm * 1.3);
    float width = .045 * (1. - .55 * down) * (1. + .22 * sin(down * 16. + arm + uTime * .8));
    vec3 at = vec3(cos(a) * (.16 + .05 * down) + sway + q.z * width, -.46 - (.32 + .10 * h) * down, sin(a) * (.16 + .05 * down) * .85);
    return mass + at * ms;
  }
  if (material == 9.) {
    float s = cycle(q.x, .026, snap);
    float girth, ahead;
    vec3 at = gardenTentacle(s, bob, girth);
    vec2 along = normalize(gardenTentacle(s + .012, bob, ahead).xy - at.xy);
    vec2 across = vec2(-along.y, along.x);
    float fade = smoothstep(0., .03, s) * (1. - smoothstep(.97, 1., s));
    if (extra > .6) {
      // A wide, soft glow around the tube.
      at.xy += across * girth * 1.6 * (g.a * 2. - 1.);
      glow = fade * (.7 + .3 * sin(s * 12. - uTime * .8));
      return gardenLift(at.xy, at.z);
    }
    if (extra > .25) {
      // The sheen: a bright line along the upper side of the tube.
      at.xy += across * girth * (.52 + .16 * (g.a - .5));
      glow = fade * (.8 + .5 * sin(s * 40. - uTime * 1.2));
    } else {
      // The skin: a round tube, so more grains gather at its two edges; rings of light run down it to the tip.
      at.xy += across * girth * cos(q.y);
      glow = fade * (.50 + .85 * pow(.5 + .5 * sin(s * 70. - uTime * 2.2), 3.));
    }
    return gardenLift(at.xy, at.z * (1. + .02 * sin(q.y)));
  }
  if (material >= 10. && material <= 12.) {
    vec2 anchor; float size;
    gardenBeastFrame(uCamera / gScale, anchor, size);
    vec2 b = q.xy + .004 * vec2(sin(uTime * 1.3 + g.a * TAU), cos(uTime * 1.1 + g.b * TAU));
    // Light from the tendrils runs over its fur.
    glow = .75 + .45 * sin(uTime * 1.1 + b.x * 4. - b.y * 3.);
    return gardenLift(anchor + b * size, GARDEN_BEAST_K * (1. + q.z));
  }
  // The crouching figure, in front of the mass on the centre circle.
  if (material == 13.) return vec3(.08 + q.x * ms * 1.15, -1.05 + q.y * ms * 1.15, -4.6 + q.z);
  if (material == 14.) {
    if (q.z > 3.5) {
      // Streams of shadow creeping from the pools along the floor toward the mass. KEEP IN SYNC with garden.sky.glsl.
      vec2 a = q.z < 4.5 ? vec2(-1.6, -1.4) : q.z < 5.5 ? vec2(1.4, -.6) : vec2(2.4, -9.2);
      vec2 c = q.z < 4.5 ? vec2(-.6, -4.7) : q.z < 5.5 ? vec2(.5, -4.4) : vec2(.9, -6.6);
      float t = cycle(q.y, .05 + .02 * g.a, snap);
      vec2 dir = c - a, side = normalize(vec2(-dir.y, dir.x));
      float w = .16 * (1. - .6 * t) * (1. + .3 * sin(t * 11. + uTime * .7 + q.z));
      vec2 f = a + dir * t + side * (.12 * sin(t * 7. + q.z * 2. - uTime * .35) + q.x / 3.14159 * w);
      glow = smoothstep(0., .1, t) * (1. - smoothstep(.85, 1., t)) * (.45 + .8 * pow(.5 + .5 * sin(t * 25. - uTime * 2.), 3.)) * (1. - .5 * abs(q.x / 3.14159));
      return vec3(f.x * fit, -1.045, f.y);
    }
    // Each pool is a dark sheen: most grains are dim specks scattered over it, a quarter make its wobbling edge.
    vec2 c = q.z < .5 ? vec2(0., -5.5) : q.z < 1.5 ? vec2(-1.6, -1.4) : q.z < 2.5 ? vec2(2.4, -9.2) : vec2(1.4, -.6);
    vec2 r = q.z < .5 ? vec2(2.4, 1.9) : q.z < 1.5 ? vec2(1.1, .7) : q.z < 2.5 ? vec2(1.3, 1.5) : vec2(1.0, .65);
    float edge = 1. + .16 * sin(q.x * 3. + c.x * 2.) + .09 * sin(q.x * 5. - c.y + uTime * .25);
    float spread = g.d < .70 ? .86 * sqrt(g.a) : .86 + .07 * g.a;
    glow = g.d < .70 ? .38 * (.45 + .55 * sin(uTime * (.5 + g.b) + g.c * TAU))
                     : .9 + .8 * pow(.5 + .5 * sin(q.x * 4. + uTime * .9 + c.x), 4.);
    vec2 f = c + r * spread * edge * vec2(cos(q.x), sin(q.x));
    return vec3(f.x * fit, -1.045, f.y);
  }
  // Motes drift up through the whole depth of the hall.
  float rise = cycle(q.y, .010 + .014 * g.a, snap);
  vec2 at = vec2(q.x * mix(.4, 1., wide) + .05 * sin(uTime * .4 + g.b * TAU), mix(-1.25, 1.30, rise));
  glow = smoothstep(0., .08, rise) * (1. - smoothstep(.90, 1., rise)) * (.5 + .5 * sin(uTime * (.8 + g.c) + g.d * TAU));
  return gardenLift(at, q.z);
}
