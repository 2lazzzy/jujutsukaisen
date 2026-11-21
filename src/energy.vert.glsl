precision highp float;
precision highp int;
in vec3 position;
uniform sampler2D uPos, uVel, uFigureMap, uPreviousMap;
uniform vec2 uPointer, uDevice;
uniform float uAspect, uRing, uPaletteMix, uPalette, uPreviousPalette;
out vec2 vBrush;
out vec3 vTint;
out float vLight;

float hash(uint n) {
  n ^= n >> 16; n *= 2246822519u; n ^= n >> 13; n *= 3266489917u; n ^= n >> 16;
  return float(n) / 4294967296.0;
}
vec2 unit(vec2 a) { return a / max(.0001,length(a)); }

// Colour and brightness of a settled grain: figure 1 is the title, 2 무량공처, 3 복마어주자, 4 감합암예정.
vec4 pigment(float figure, float code, float grain) {
  float m = floor(code + .001);
  vec3 tint = vec3(.93,.90,1.);
  float light = .50 + .45 * grain;
  if (figure > 3.5) {
    tint = vec3(.60,.70,.86); light = .34 + .30 * grain;
    if (m == 2.) { tint = vec3(.24,.42,.86); light = .30 + .60 * grain * grain; }
    if (m == 3.) { tint = vec3(.92,.95,1.); light = .50 + .40 * grain; }
    if (m == 4.) { tint = vec3(.34,.36,.78); light = .30 + .30 * grain; }
    if (m == 5.) { tint = vec3(.24,.34,.82); light = .16 + .50 * grain * grain * grain; }
    if (m == 6.) { tint = mix(vec3(.26,.46,.95), vec3(.75,.88,1.), grain * grain); light = .36 + .40 * grain; }
    if (m == 7.) { tint = vec3(.92,.95,1.); light = .50 + .35 * grain; }
    if (m >= 8.) { tint = vec3(.75,.95,1.); light = 1.3; }
  } else if (figure > 2.5) {
    tint = vec3(.80,.10,.07); light = .34 + .34 * grain;
    if (m == 2.) { tint = vec3(1.,.90,.76); light = .50 + .42 * grain; }
    if (m == 3.) { tint = vec3(.95,.10,.07); light = .22 + .30 * grain; }
    if (m == 4.) { tint = vec3(1.,.93,.90); light = 1.; }
    if (m == 5.) { tint = vec3(1.,.26,.12); light = .30 + .95 * grain * grain * grain; }
    if (m == 6.) { tint = vec3(1.,.15,.07); light = .20 + .25 * grain; }
  } else if (figure > 1.5) {
    tint = vec3(1.); light = 1.05 + .45 * grain;
    if (m == 2.) { tint = mix(vec3(.50,.72,1.), vec3(1.), grain); light = .50 + .55 * grain; }
    if (m == 3.) { tint = mix(vec3(.32,.42,1.), vec3(.80,.60,1.), grain); light = .28 + .60 * grain * grain; }
    if (m == 4.) { tint = vec3(.85,.95,1.); light = .25 + .95 * grain * grain; }
    if (m == 5.) { tint = vec3(.90,.94,1.); light = .15 + .75 * grain * grain * grain; }
    if (m == 6.) { tint = vec3(.80,.90,1.); light = .55; }
  }
  return vec4(tint, light);
}
// Rushing light, embers and wisps keep pointing along their motion instead of settling into still grains.
float streaks(float figure, float code) {
  float m = floor(code + .001);
  return (figure > 1.5 && figure < 2.5 && m == 4.) || (figure > 2.5 && m == 5.) ? 1. : 0.;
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
    vec4 color = pigment(uPalette,code,c);
    float streak = streaks(uPalette,code);
    if (uPaletteMix < 1.) {
      float before = texelFetch(uPreviousMap,uv,0).w;
      color = mix(pigment(uPreviousPalette,before,c),color,uPaletteMix);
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
  float perspective = 3.5 / max(.4, 3.5 - p.z);
  vec2 pos = p.xy * perspective / view;
  float glint = pow(b, 5.);
  float lengthWorld = (.004 + .016 * c + .023 * glint) * mix(1.,1.28,inFormation);
  lengthWorld *= mix(1.,.25 + .17*c,still);
  float pixels = min(uDevice.x,uDevice.y);
  float halfLength = max(.98, lengthWorld * .25 * pixels * perspective);
  float halfWidth = (.49 + .39*c + .70*glint) * clamp(pixels/820.,.78,1.8);
  halfWidth *= mix(1., 1.18, still);
  vec2 extent = dir*position.x*halfLength + vec2(-dir.y,dir.x)*position.y*halfWidth*1.9;
  gl_Position = vec4(pos + 2.*extent/uDevice, 0., 1.);
  vBrush = position.xy;
  vLight *= 1. - smoothstep(.98,1.06,abs(pos.x));
  vLight *= motion.w * .20;
}
