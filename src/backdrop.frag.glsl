precision highp float;
in vec2 vPoint;
uniform sampler2D uVideo;
uniform vec2 uOrigin, uPointer, uCamera;
uniform float uAspect, uTime, uDomain, uMix, uWave, uFlash, uDim, uVideoOn, uVideoAspect;
out vec4 outColor;

const float TAU = 6.2831853;

// ---- shared with every domain's sky chunk (src/domains/README.md) ----
float skyHash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float skyNoise(vec2 p) {
  vec2 i = floor(p), f = fract(p);
  f = f * f * (3. - 2. * f);
  return mix(mix(skyHash(i), skyHash(i + vec2(1., 0.)), f.x), mix(skyHash(i + vec2(0., 1.)), skyHash(i + vec2(1., 1.)), f.x), f.y);
}
float skyFbm(vec2 p) {
  float sum = 0., weight = .5;
  for (int octave = 0; octave < 5; octave++) { sum += weight * skyNoise(p); p = p * 2.03 + 17.3; weight *= .5; }
  return sum;
}
// The point of a flat layer at depth z (design units, negative is farther) that lies under this pixel.
vec2 skyLayer(vec2 d, vec2 cam, float z) {
  float k = 3.5 / max(.4, 3.5 - z);
  return (d - cam * (1. - k)) / k;
}
// #domains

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

  // The domain's own sky, seen from an eye that moves with the hand.
  vec3 there, rim;
  vec2 cam = uCamera / view.y;
  if (uDomain < 1.5) there = voidSky(d, cam, rim);
  else if (uDomain < 2.5) there = shrineSky(d, cam, rim);
  else if (uDomain < 3.5) there = gardenSky(d, cam, rim);
  else if (uDomain < 4.5) there = perfectionSky(d, cam, rim);
  else there = loveSky(d, cam, rim);
  there *= 1. - .22 * dot(vPoint,vPoint);

  float reach = length(world - uOrigin);
  float inside = (1. - smoothstep(uWave - .10, uWave + .02, reach)) * uMix;
  vec3 color = mix(here, there, inside);
  float edge = (reach - uWave) / .075;
  color += rim * exp(-edge * edge) * uMix * (1. - smoothstep(2.4, 4.6, uWave)) * .9;
  color += mix(vec3(.80,.78,1.), rim, .35) * uFlash;
  outColor = vec4(color, 1.);
}
