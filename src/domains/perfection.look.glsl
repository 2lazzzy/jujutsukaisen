// 자폐원돈과: the light on the hands. The pen drawing underneath (the sky chunk) already gives the flesh its bone
// white and the black lines; the grains are a smooth, even wash of light over it, faintly cold only far down.
vec4 perfectionLook(float material, float extra, float grain, vec3 p) {
  // How much the engine will blur and dim a grain this close to the eye.
  float soften = 1. + 2.6 * smoothstep(1.25, 3.4, 3.5 / max(.4, 3.5 - p.z));
  float close = smoothstep(.3, 1.6, p.z);
  float deep = 1. - smoothstep(-14., -1., p.z);
  vec3 tint = mix(vec3(.97, .95, .92), vec3(.70, .73, .95), .04 + .56 * deep);
  // In focus: an even wash. In front of the eye: softer still, the flesh underneath carries it.
  float light = mix(.80 + .25 * grain, .20 + .06 * grain, close);
  if (material == 2.) light *= .9;                                           // rim light inside the outline
  if (material == 3.) tint = mix(tint, vec3(.86, .88, 1.), .4);              // nails
  if (material == 5.) { light = .10 + .7 * grain * grain * grain; tint = vec3(.82, .84, .96); }   // specks
  // Out-of-focus hands stay pale instead of fading away, and far ones sink into the dark.
  light *= pow(soften, 1.2) * mix(1., .65, deep);
  return vec4(tint, light);
}
float perfectionStreak(float material) { return 0.; }
