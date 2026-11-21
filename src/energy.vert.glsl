precision highp float;
precision highp int;
in vec3 position;
uniform sampler2D uPos, uVel, uFigureMap, uPreviousMap;
uniform vec2 uPointer, uDevice, uCamera;
uniform float uAspect, uRing, uPaletteMix, uPalette, uPreviousPalette, uTime, uGain;
const float TAU = 6.2831853;
out vec2 vBrush;
out vec3 vTint;
out float vLight;

float hash(uint n) {
  n ^= n >> 16; n *= 2246822519u; n ^= n >> 13; n *= 3266489917u; n ^= n >> 16;
  return float(n) / 4294967296.0;
}
vec2 unit(vec2 a) { return a / max(.0001,length(a)); }

// #domains

// Colour and brightness of a settled grain: figure 1 is the title, 2 and up the domains. p is in design units.
vec4 pigment(float figure, float code, float grain, vec3 p) {
  float material = floor(code + .001), extra = fract(code + .001);
  if (figure < 1.5) return vec4(.93, .90, 1., .50 + .45 * grain);
  if (figure < 2.5) return voidLook(material, extra, grain, p);
  if (figure < 3.5) return shrineLook(material, extra, grain, p);
  if (figure < 4.5) return gardenLook(material, extra, grain, p);
  if (figure < 5.5) return perfectionLook(material, extra, grain, p);
  return loveLook(material, extra, grain, p);
}
// Grains that keep pointing along their motion instead of settling into still specks.
float streaks(float figure, float code) {
  float material = floor(code + .001);
  if (figure < 1.5) return 0.;
  if (figure < 2.5) return voidStreak(material);
  if (figure < 3.5) return shrineStreak(material);
  if (figure < 4.5) return gardenStreak(material);
  if (figure < 5.5) return perfectionStreak(material);
  return loveStreak(material);
}

void main() {
  uint i = uint(gl_InstanceID);
  int width = textureSize(uPos, 0).x;
  ivec2 uv = ivec2(gl_InstanceID % width, gl_InstanceID / width);
  vec4 particle = texelFetch(uPos,uv,0);
  vec3 p = particle.xyz;
  float settled = particle.w;
  vec4 motion = texelFetch(uVel,uv,0);
  vec3 vel = motion.xyz;
  float a = hash(i + 198u), b = hash(i + 18349u), c = hash(i + 75301u);
  vec2 view = vec2(max(1.,uAspect),max(1.,1./uAspect));
  vec2 hand = (uPointer-.5) * vec2(2.,-2.) * view;
  float rare = smoothstep(.84,1.,b);
  vTint = mix(vec3(.24,.34,1.), vec3(.70,.50,1.), .15+.85*a);
  vTint = mix(vTint, vec3(.80,.96,1.), rare * .75);
  vLight = (.022 + .13 * c*c + .60 * pow(b, 7.)) * mix(.76,1.13,clamp(.5+p.z*2.,0.,1.));
  float still = settled;
  if (settled > .001) {
    float code = texelFetch(uFigureMap,uv,0).w;
    vec3 design = p / view.y;
    vec4 color = pigment(uPalette,code,c,design);
    float streak = streaks(uPalette,code);
    if (uPaletteMix < 1.) {
      float before = texelFetch(uPreviousMap,uv,0).w;
      color = mix(pigment(uPreviousPalette,before,c,design),color,uPaletteMix);
      streak = mix(streaks(uPreviousPalette,before),streak,uPaletteMix);
    }
    vTint = mix(vTint,color.rgb,settled);
    vLight = mix(vLight,color.a,settled);
    still *= 1. - streak;
  }
  vec2 radial = unit(p.xy-hand);
  vec2 tangent = vec2(radial.y,-radial.x);
  float inFormation = max(uRing,still);
  vec2 streamDir = unit(vel.xy + vec2(.0003,.0001));
  vec2 ringDir = unit(radial + tangent * (.07 + .12 * b));
  vec2 dir = unit(mix(streamDir, ringDir, uRing));
  dir = unit(mix(dir, vec2(cos(a*6.283), sin(a*6.283)), still));
  // The eye sits 3.5 design units in front of the screen plane and moves with the hand.
  float perspective = 3.5 * view.y / max(.4 * view.y, 3.5 * view.y - p.z);
  vec2 pos = (p.xy * perspective + uCamera * (1. - perspective)) / view;
  // Depth of field: what comes close to the eye grows large and soft, what is far away thins out.
  float close = smoothstep(1.25, 3.4, perspective);
  float soften = 1. + 2.6 * close;
  float glint = pow(b, 5.);
  float lengthWorld = (.004 + .016 * c + .023 * glint) * mix(1.,1.28,inFormation);
  lengthWorld *= mix(1.,.25 + .17*c,still);
  float pixels = min(uDevice.x,uDevice.y);
  float halfLength = max(.98, lengthWorld * .25 * pixels * perspective) * soften;
  float halfWidth = (.49 + .39*c + .70*glint) * clamp(pixels/820.,.78,1.8);
  halfWidth *= mix(1., 1.18, still) * soften * clamp(.45 + .55 * perspective, .55, 1.);
  vec2 extent = dir*position.x*halfLength + vec2(-dir.y,dir.x)*position.y*halfWidth*1.9;
  gl_Position = vec4(pos + 2.*extent/uDevice, 0., 1.);
  vBrush = position.xy;
  vLight *= 1. - smoothstep(.98,1.06,abs(pos.x));
  vLight *= motion.w * .20 * uGain / pow(soften, 1.5);
}
