// 무량공처: white, ice blue, azure, indigo and violet on black.
// Keep VOID_C and VOID_R in sync with void.field.glsl, void.sky.glsl and void.ts (CORE_R).
const vec3 VOID_C = vec3(0., .12, -3.5);
const float VOID_R = .88;

vec4 voidLook(float material, float extra, float grain, vec3 p) {
  const vec3 white = vec3(1.), ice = vec3(.70, .87, 1.), azure = vec3(.28, .50, 1.), indigo = vec3(.24, .22, .90), violet = vec3(.64, .40, 1.);
  float fit = clamp(uAspect * 1.25, .55, 1.14);
  vec3 rel = (p - VOID_C) / fit;
  // How large the grain appears (1 on the screen plane) and how far out of focus it is. The engine dims grains
  // that are out of focus, so near things get more light to start with.
  float k = 3.5 / max(.4, 3.5 - p.z);
  float near = smoothstep(1.25, 3.4, k);
  float g2 = grain * grain, g4 = g2 * g2, g10 = g4 * g4 * g2;
  vec3 tint = white;
  float light = 1.;
  if (material == 1.) {
    // Rim: a white hairline (extra 0) and a fainter ice-blue feathering outside it.
    tint = mix(ice, white, extra < .25 ? .8 + .2 * grain : .3 + .5 * grain);
    light = extra < .25 ? 1.0 + .6 * grain : .30 + .45 * grain;
  } else if (material == 2.) {
    // Iris: white at the rim, ice blue, then azure and violet at the tips. Grains thin out along a filament,
    // so each one is given more light the farther out it is.
    float len = .03 + .9 * extra * extra;
    float reach = clamp((length(rel.xy) - VOID_R) / (3. * len), 0., 1.);
    tint = mix(white, ice, smoothstep(0., .2, reach));
    tint = mix(tint, azure, smoothstep(.15, .7, reach));
    tint = mix(tint, violet, smoothstep(.5, 1., reach) * grain);
    light = (.36 + 1.1 * g2) * exp(1.7 * reach) * mix(1., 1.5, smoothstep(.1, .5, len));
  } else if (material == 3.) {
    // Galaxy threads: azure near the sphere, indigo far out, some of them violet; never grey or white. Kept
    // faint and even, so that they read as a blue haze along the arms and not as scratches.
    float heat = 1. - smoothstep(1.6, 4.4, length(rel));
    tint = mix(indigo, azure, smoothstep(0., .55, heat));
    tint = mix(tint, ice, .5 * smoothstep(.6, 1., heat));
    tint = mix(tint, violet, smoothstep(.6, .95, extra) * (1. - .7 * heat));
    tint = mix(tint, white, g2 * .15);
    light = (.5 + .7 * grain) * mix(1.1, .8, heat);
  } else if (material == 15.) {
    // Galaxy stars: mostly faint blue specks, a few brilliant white ones.
    float heat = 1. - smoothstep(1.6, 4.8, length(rel));
    tint = mix(azure, ice, .2 + .8 * heat);
    tint = extra > .86 ? mix(violet, white, .3 + .5 * g10) : mix(tint, white, .15 + .8 * g10);
    light = (.45 + 1.1 * g2 + 8. * g10) * mix(1.15, .85, heat);
  } else if (material == 14.) {
    tint = mix(ice, white, .3 + .7 * grain);
    light = (.45 + 1.1 * g2) * exp(-(length(rel) - 1.62) * 3.);
  } else if (material == 4.) {
    // Far stars: blue dust for the most part, with white, ice and a few violet stars standing out of it.
    tint = extra < .5 ? mix(azure, ice, extra * 2.) : extra < .8 ? ice : violet;
    tint = mix(tint, white, .1 + .8 * g4);
    light = .30 + 1.1 * g2 + 9. * g10;
  } else if (material == 17.) {
    // Star swarms: white at the crowded middle, ice blue and a little violet around it.
    tint = mix(extra > .5 ? mix(violet, ice, .5) : mix(azure, ice, .6), white, .15 + .8 * g4);
    light = .55 + 1.2 * g2 + 7. * g10;
  } else if (material == 5. || material == 6.) {
    tint = mix(mix(azure, ice, extra), white, .15 + .7 * g4);
    if (extra > .85) tint = mix(violet, white, .3);
    // Out of focus they are spread thin and would turn grey: more light and a bluer tint keep them glowing.
    tint = mix(tint, vec3(.52, .74, 1.), .6 * near);
    light = (.45 + 1.0 * g2 + 6. * g10) * (1. + 10. * near);
  } else if (material == 16.) {
    // Sparks: white while they are sharp, ice blue as they blur past the eye.
    tint = mix(mix(ice, white, .3 + .6 * grain), vec3(.52, .74, 1.), .6 * near);
    light = (.8 + 2.5 * g4) * (1. + 7. * near);
  } else if (material == 8.) {
    tint = mix(ice, white, .5 + .5 * grain);
    light = 1. + .6 * grain;
  } else if (material == 13.) {
    tint = mix(azure, ice, .6 + .4 * grain);
    light = .6 + .6 * grain;
  } else if (material == 9.) {
    tint = mix(ice, white, .4 + .5 * grain);
    light = .5 + .5 * grain;
  } else {
    // Rushing light: a white head and a tail that cools to azure and violet as it thins out. A line stretches
    // over the screen as it comes closer, so its grains are given more light the nearer they are.
    tint = mix(white, ice, smoothstep(0., .25, extra));
    tint = mix(tint, azure, smoothstep(.2, .8, extra));
    tint = mix(tint, violet, smoothstep(.6, 1., extra) * step(11.5, material));
    float fade = 1. - extra;
    light = (.10 + .90 * fade) * fade * (.75 + .65 * grain) * clamp(4. * k * k, .7, 3.5);
  }
  return vec4(tint, light);
}
// The rim, the iris, the galaxy's threads and ring, the flares, the dust that passes the eye and the sparks are
// drawn as dashes along their motion; the rest are specks.
float voidStreak(float material) {
  return material == 1. || material == 2. || material == 3. || material == 6. || material == 9.
      || material == 13. || material == 14. || material == 16. ? 1. : 0.;
}
