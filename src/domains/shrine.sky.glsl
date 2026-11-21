vec3 shrineSky(vec2 d, vec2 cam, out vec3 rim) {
  vec3 there;
  // 복마어주자: a red dusk over a pool of blood.
  float below = clamp((-.42 - d.y) / .58, 0., 1.);
  vec3 sky = mix(vec3(.20,.012,.016), vec3(.02,0.,.004), smoothstep(-.42, .9, d.y));
  sky += vec3(.50,.05,.03) * exp(-length((d - vec2(0., -.05)) * vec2(.9, 1.6)) * 2.2) * .30;
  there = d.y > -.42 ? sky : mix(vec3(.16,.008,.012), vec3(.03,0.,.004), below);
  rim = vec3(1.,.30,.22);
  return there;
}
