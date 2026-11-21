vec3 voidSky(vec2 d, vec2 cam, out vec3 rim) {
  vec3 there;
  // 무량공처: blue bloom around a sphere that lets no light out.
  vec2 c = d - vec2(0., .06);
  float r = length(c);
  there = vec3(.010,.014,.045);
  there += vec3(.10,.14,.42) * exp(-r * 1.3) * .55;
  there += vec3(.42,.30,.75) * exp(-r * r * .9) * .12;
  there += vec3(.75,.85,1.) * exp(-max(0., r - .40) * 9.) * .55;
  there += vec3(.70,.82,1.) * exp(-abs(c.y) * 70.) * exp(-abs(c.x) * 1.1) * .5;
  there *= .03 + .97 * smoothstep(.385, .405, r);
  rim = vec3(.75,.88,1.);
  return there;
}
