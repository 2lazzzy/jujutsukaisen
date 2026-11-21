// 감합암예정: blue-grey bone, deep blue shadow, pale shikigami.
vec4 gardenLook(float material, float extra, float grain, vec3 p) {
  vec3 tint; float light;
  tint = vec3(.60,.70,.86); light = .34 + .30 * grain;
  if (material == 2.) { tint = vec3(.24,.42,.86); light = .30 + .60 * grain * grain; }
  if (material == 3.) { tint = vec3(.92,.95,1.); light = .50 + .40 * grain; }
  if (material == 4.) { tint = vec3(.34,.36,.78); light = .30 + .30 * grain; }
  if (material == 5.) { tint = vec3(.24,.34,.82); light = .16 + .50 * grain * grain * grain; }
  if (material == 6.) { tint = mix(vec3(.26,.46,.95), vec3(.75,.88,1.), grain * grain); light = .36 + .40 * grain; }
  if (material == 7.) { tint = vec3(.92,.95,1.); light = .50 + .35 * grain; }
  if (material >= 8.) { tint = vec3(.75,.95,1.); light = 1.3; }
  return vec4(tint, light);
}
float gardenStreak(float material) { return material == 5. ? 1. : 0.; }
