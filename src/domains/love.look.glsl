// 진안상애: silver-white steel on pale rubble, with a faint warm pink-violet in the cords, petals and glints.
// Far things are bluer, as if seen through haze.
vec4 loveLook(float material, float extra, float grain, vec3 p) {
  float haze = smoothstep(-22., -1., p.z);
  vec3 steel = mix(vec3(.70, .75, .95), vec3(.93, .95, 1.), haze);
  float vary = .7 + .6 * grain;
  // Far swords are a few thin grains each: brighter, so they still stand out against the glow of the horizon.
  float far = mix(1.55, 1.15, smoothstep(-16., -1., p.z));
  vec3 tint = steel;
  float light = 1.;
  // slab edges, and the dust of light on their top faces
  // The two nearest rows are out of focus: dimmer, so they do not glitter like blades.
  float soft = mix(1., .6, step(.5, p.z));
  if (material == 1.) { tint = mix(vec3(.56, .62, .84), vec3(.82, .85, .96), haze); light = (.40 + 2.4 * extra) * mix(.7, 1., haze) * vary * soft; }
  if (material == 2.) { tint = mix(vec3(.56, .60, .80), vec3(.76, .78, .92), haze); light = (.28 + 1.5 * extra * extra) * mix(.7, 1., haze) * vary * soft; }
  // blade, cutting edge, hilt, guard
  // Near blades are out of focus and their grains pile up: dim the flat so the cutting edge alone stays bright.
  // On an upright phone the out-of-focus giant blades pile up at the edge: dimmer still.
  float narrow = (1. - smoothstep(.5, 1.5, uAspect)) * step(1., p.z);
  if (material == 3.) light = (.30 + 2.6 * extra) * vary * far * mix(1., .45, smoothstep(.3, 1.6, p.z)) * mix(1., .55, narrow);
  if (material == 4.) { tint = vec3(1., .98, 1.); light = 3. * far * mix(1., .55, narrow); }
  if (material == 5.) {
    tint = mix(vec3(.96, .90, .97), vec3(1., .96, .94), grain); light = (.25 + 2.3 * extra) * vary * far;
    // the wrap is a faint pink-violet under the white diamonds
    if (extra < .2) { tint = mix(vec3(.88, .66, .88), vec3(.76, .68, 1.), grain); light = 1.05 * vary * far; }
  }
  if (material == 6.) { tint = mix(steel, vec3(.92, .90, 1.), .5); light = (.30 + 2.6 * extra) * vary * far; }
  if (material == 7. || material == 8. || material == 13.) {
    // cords: white strands and pink-violet ones
    tint = extra > .5 ? mix(vec3(1., .60, .80), vec3(.86, .66, 1.), grain) : vec3(1., .96, 1.);
    // A little dimmer than the swords, so the eye stays on them.
    light = (material == 7. ? 2.6 : 2.3) * mix(.8, 1., haze) * (.7 + .6 * grain);
  }
  if (material == 9.) { tint = vec3(.80, .83, .96); light = .25 + 1.6 * grain * grain * grain; }
  if (material == 10.) { tint = mix(vec3(1., .62, .78), vec3(1., .84, .92), grain); light = 2.2; }
  if (material == 11.) { tint = vec3(1., .84, .95); light = 4.; }
  if (material == 12.) { tint = mix(vec3(1., .70, .88), vec3(.84, .70, 1.), grain); light = 2.4; }
  return vec4(tint, light);
}
// The hum rises as short dashes; everything else rests as specks.
float loveStreak(float material) { return material == 12. ? 1. : 0.; }
