precision highp float;
in vec2 vPoint;
uniform sampler2D uVideo;
uniform vec2 uOrigin, uPointer;
uniform float uAspect, uTime, uDomain, uMix, uWave, uFlash, uDim, uVideoOn, uVideoAspect;
out vec4 outColor;

const float TAU = 6.2831853;

void main() {
  vec2 view = vec2(max(1., uAspect), max(1., 1./uAspect));
  vec2 world = vPoint * view;
  vec2 d = world / view.y;

  // This world: near-black, or the mirrored camera dimmed toward blue.
  vec3 here = vec3(.012,.020,.045) * (1. - .30 * dot(vPoint,vPoint));
  if (uVideoOn > .001) {
    vec2 uv = vPoint * .5 + .5;
    if (uAspect > uVideoAspect) uv.y = (uv.y - .5) * uVideoAspect / uAspect + .5;
    else uv.x = (uv.x - .5) * uAspect / uVideoAspect + .5;
    uv.x = 1. - uv.x;
    vec3 seen = texture(uVideo, uv).rgb;
    seen = mix(vec3(dot(seen, vec3(.30,.59,.11))), seen, .55) * vec3(.50,.58,.82) * .62;
    here = mix(here, seen * (1. - .25 * dot(vPoint,vPoint)), uVideoOn);
  }
  here *= 1. - .62 * uDim;

  // The domain's own sky.
  vec3 there, rim;
  if (uDomain < 1.5) {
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
  } else if (uDomain < 2.5) {
    // 복마어주자: a red dusk over a pool of blood.
    float below = clamp((-.42 - d.y) / .58, 0., 1.);
    vec3 sky = mix(vec3(.20,.012,.016), vec3(.02,0.,.004), smoothstep(-.42, .9, d.y));
    sky += vec3(.50,.05,.03) * exp(-length((d - vec2(0., -.05)) * vec2(.9, 1.6)) * 2.2) * .30;
    there = d.y > -.42 ? sky : mix(vec3(.16,.008,.012), vec3(.03,0.,.004), below);
    rim = vec3(1.,.30,.22);
  } else {
    // 감합암예정: almost nothing but shadow, a little lighter where the ribs lead.
    vec2 hand = (uPointer - .5) * vec2(2., -2.) * view;
    vec2 end = world - hand * .5;
    there = vec3(.004,.008,.024);
    there += vec3(.05,.09,.26) * exp(-length(end / view.y) * 2.0) * .5;
    there += vec3(.012,.03,.10) * clamp(-end.y / (.7 * view.y), 0., 1.);
    rim = vec3(.45,.62,1.);
  }
  there *= 1. - .22 * dot(vPoint,vPoint);

  float reach = length(world - uOrigin);
  float inside = (1. - smoothstep(uWave - .10, uWave + .02, reach)) * uMix;
  vec3 color = mix(here, there, inside);
  float edge = (reach - uWave) / .075;
  color += rim * exp(-edge * edge) * uMix * (1. - smoothstep(2.4, 4.6, uWave)) * .9;
  color += mix(vec3(.80,.78,1.), rim, .35) * uFlash;
  outColor = vec4(color, 1.);
}
