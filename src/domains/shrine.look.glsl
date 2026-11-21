// 복마어주자: vermilion timber, orange-gold tiles, teal-white teeth, dark blue horns, and all of it again, a little
// dimmer and cooler, in teal water. The fraction of the material is a shade set by the sampler (0 dim to .45 hot),
// plus .5 for the mirror image.
// The shrine's fit, as shrineFit in the field chunk (keep in sync).
float shrineLookFit() {
  float phone = 1. - smoothstep(.6, .9, uAspect);
  return min(1., uAspect / .47) * mix(mix(1., .94, smoothstep(.9, 1.3, uAspect)), .84, phone);
}
vec4 shrineLook(float material, float extra, float grain, vec3 p) {
  float k = 3.5 / (3.5 - p.z);
  if (material == 16.) {
    // A cut: white while it is drawn, then a faint red afterglow. The clock is shrineCutClock in the field chunk
    // (lane in the fraction, tenths): keep the two in sync.
    float lane = floor(extra * 10. + .5), clock = uTime + lane * .37 + lane * lane * .05;
    float into = clock - floor(clock / .7) * .7;
    return vec4(mix(vec3(1.,.95,.93), vec3(1.,.35,.30), smoothstep(.05, .16, into)), .9);
  }
  // Heaps and bones that go on a phone look like the ones that stay; the side walls are timber.
  if (material == 9.) material = 1.;
  if (material == 19.) material = 13.;
  if (material == 20.) material = 14.;
  bool mirrored = extra >= .5;
  float shade = clamp((mirrored ? extra - .5 : extra) / .45, 0., 1.);
  vec3 tint = vec3(1.); float light = .5;
  if (material == 1.) {
    // Timber: deep vermilion in the shade, orange where it burns.
    tint = mix(vec3(.80,.06,.02), vec3(1.,.38,.07), shade * shade);
    light = .26 + 1.10 * shade + .18 * grain;
  } else if (material == 2.) {
    // Tiles: hot gold in the middle of the eave, the brightest thing on screen, orange then vermilion toward its ends.
    float centre = 1. - smoothstep(.04, .46, abs(p.x) * k / shrineLookFit());
    tint = mix(vec3(1.,.26,.05), vec3(1.,.72,.22), centre * (.55 + .45 * shade));
    light = (.40 + 1.70 * shade) * (.60 + .80 * centre) * (.8 + .4 * grain);
  } else if (material == 3.) {
    tint = mix(vec3(.05,.46,.28), vec3(.30,.95,.60), shade);
    light = .16 + .95 * shade + .15 * grain;
  } else if (material == 4.) {
    tint = mix(vec3(.22,.82,.80), vec3(.74,1.,.96), shade);
    light = .40 + .95 * shade;
  } else if (material == 5.) {
    // Teeth: blue at the gum, teal-white at the tip.
    tint = mix(vec3(.14,.34,.78), vec3(.72,.98,1.), smoothstep(.05, .80, shade));
    light = .20 + 1.00 * shade + .12 * grain;
  } else if (material == 6.) {
    // Horns: a heavy deep navy body, a pale lilac rim outside and a pale streak inside the curve.
    tint = mix(vec3(.10,.12,.38), vec3(.84,.86,1.), smoothstep(.15, .9, shade));
    light = .30 + 1.55 * shade * shade / .9 * (.75 + .25 * grain);
  } else if (material == 7.) {
    tint = mix(vec3(.04,.30,.36), vec3(.55,.92,.95), shade * shade);
    light = .10 + .70 * shade + .10 * grain;
  } else if (material == 8.) {
    tint = vec3(1.,.93,.88); light = 1.2;
  } else if (material == 10.) {
    tint = vec3(.25,.92,.90); light = .30 + .45 * grain;
  } else if (material == 11.) {
    tint = vec3(.30,.90,.92); light = .34 + .5 * grain;
  } else if (material == 12.) {
    tint = mix(vec3(.20,.85,.88), vec3(.80,1.,1.), grain * grain); light = .32 + .7 * grain;
  } else if (material == 13.) {
    // Bone in teal light, dimmer with distance; the brightest crowns go pale.
    tint = mix(vec3(.10,.38,.42), vec3(.84,.96,.90), sqrt(shade));
    light = (.20 + 1.45 * shade + .10 * grain) * mix(.70, 1., smoothstep(-4.5, -.5, p.z));
  } else if (material == 14.) {
    // Right under the eye: large and soft.
    tint = mix(vec3(.10,.36,.40), vec3(.70,.92,.88), sqrt(shade));
    light = .22 + 1.5 * shade + .1 * grain;
  } else if (material == 15.) {
    tint = mix(vec3(1.,.62,.16), vec3(1.,.16,.05), grain);
    // The brightest are the smallest and roundest grains.
    light = (.45 + 2.4 * pow(1. - grain, 3.)) * mix(.7, 1.6, smoothstep(-12., 1., p.z)) * (1. + 4. * smoothstep(1., 2.4, p.z));
  } else if (material == 17.) {
    tint = mix(vec3(.90,.06,.04), vec3(1.,.22,.08), grain * grain); light = .14 + .30 * grain * grain;
  } else if (material == 18.) {
    tint = vec3(.35,.90,.88); light = .22 + .5 * grain * grain;
  }
  if (mirrored) {
    // In the water: cooler, a little dimmer, and broken into bands by the swell.
    float y = p.y * k;
    float band = .74 + .26 * sin(y * 170. + uTime * 2.1) * sin(y * 47. - uTime * .7);
    // The horns stay whole in the water: a gentler band, or their rims break into legs.
    if (material == 6.) band = .85 + .15 * (band - .74) / .26;
    tint = mix(tint, tint * vec3(.55,.95,1.) + vec3(0.,.08,.09), .48);
    light *= (material == 13. ? .50 : .78) * band;
  }
  // On an upright screen the shrine is drawn just as large with fewer than half the grains (and the screen has
  // more pixels to fill), so each grain burns brighter there.
  // (Bones step inward and crowd together there, so they get less.)
  if (material != 16.) light *= mix(material == 13. || material == 14. ? 1.15 : 2.1, 1., smoothstep(.5, 1.2, uAspect));
  return vec4(tint, light);
}
// Only the cuts are drawn as dashes along their motion. Glints and ripples move too slowly for that (their dashes
// would point every way), so their lines are built from many still specks instead.
float shrineStreak(float material) { return material == 16. ? 1. : 0.; }
