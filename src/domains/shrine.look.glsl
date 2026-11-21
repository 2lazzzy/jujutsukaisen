// 복마어주자: red timber, pale bone, white cuts.
vec4 shrineLook(float material, float extra, float grain, vec3 p) {
  vec3 tint; float light;
  tint = vec3(.80,.10,.07); light = .34 + .34 * grain;
  if (material == 2.) { tint = vec3(1.,.90,.76); light = .50 + .42 * grain; }
  if (material == 3.) { tint = vec3(.95,.10,.07); light = .22 + .30 * grain; }
  if (material == 4.) { tint = vec3(1.,.93,.90); light = 1.; }
  if (material == 5.) { tint = vec3(1.,.26,.12); light = .30 + .95 * grain * grain * grain; }
  if (material == 6.) { tint = vec3(1.,.15,.07); light = .20 + .25 * grain; }
  return vec4(tint, light);
}
float shrineStreak(float material) { return material == 5. ? 1. : 0.; }
