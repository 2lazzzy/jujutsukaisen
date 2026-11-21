vec3 gardenSky(vec2 d, vec2 cam, out vec3 rim) {
  vec3 there;
  // 감합암예정: almost nothing but shadow, a little lighter where the ribs lead.
  vec2 end = d - cam;
  there = vec3(.004,.008,.024);
  there += vec3(.05,.09,.26) * exp(-length(end) * 2.0) * .5;
  there += vec3(.012,.03,.10) * clamp(-end.y / .7, 0., 1.);
  rim = vec3(.45,.62,1.);
  return there;
}
