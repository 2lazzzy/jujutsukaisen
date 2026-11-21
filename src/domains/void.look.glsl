// 무량공처: white rim, blue-white disk, violet arms.
vec4 voidLook(float material, float extra, float grain, vec3 p) {
  vec3 tint; float light;
  tint = vec3(1.); light = 1.05 + .45 * grain;
  if (material == 2.) { tint = mix(vec3(.50,.72,1.), vec3(1.), grain); light = .50 + .55 * grain; }
  if (material == 3.) { tint = mix(vec3(.32,.42,1.), vec3(.80,.60,1.), grain); light = .28 + .60 * grain * grain; }
  if (material == 4.) { tint = vec3(.85,.95,1.); light = .25 + .95 * grain * grain; }
  if (material == 5.) { tint = vec3(.90,.94,1.); light = .15 + .75 * grain * grain * grain; }
  if (material == 6.) { tint = vec3(.80,.90,1.); light = .55; }
  return vec4(tint, light);
}
float voidStreak(float material) { return material == 4. ? 1. : 0.; }
