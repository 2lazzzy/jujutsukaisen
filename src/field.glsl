precision highp float;
precision highp int;
uniform sampler2D uPos, uVel, uFigureMap;
uniform vec2 uPointer, uMotion, uOrigin, uCamera;
uniform vec2 uTrail[32];
uniform vec4 uFingers[5];
uniform float uDt, uTime, uAspect, uRing, uFigure, uBuild, uOpenness, uHasTips, uWave;
layout(location=0) out vec4 nextPosition;
layout(location=1) out vec4 nextVelocity;

const float TAU = 6.2831853;
float hash(uint n) {
  n ^= n >> 16; n *= 2246822519u; n ^= n >> 13; n *= 3266489917u; n ^= n >> 16;
  return float(n) / 4294967296.0;
}
mat2 turn(float a) { return mat2(cos(a), sin(a), -sin(a), cos(a)); }
float hash2(float lane, float beat) { return hash(uint(lane) * 7919u + uint(beat) * 104729u + 77u); }

// ---- shared with every domain's field chunk (src/domains/README.md) ----
struct Grain { float a; float b; float c; float d; };
vec2 gHand;     // the hand in design units
float gScale;   // world units per design unit
// A phase that keeps advancing at `rate` (> 0) per second and starts over. Sets snap on the step it wraps.
float cycle(float base, float rate, inout bool snap) {
  float now = fract(base + uTime * rate);
  if (now < fract(base + (uTime - uDt) * rate)) snap = true;
  return now;
}
// #domains

// Where a point appears on the screen plane: the eye sits 3.5 design units in front of it and moves with the hand.
vec2 project(vec3 p) {
  float k = 3.5 * gScale / max(.4 * gScale, 3.5 * gScale - p.z);
  return p.xy * k + uCamera * (1. - k);
}

// Gather nearby grains, move the guide, then let pigment appear as the grains arrive.
vec3 timing(float time, float start, float duration) {
  return vec3(smoothstep(start - .20, start + .03, time),
              smoothstep(start, start + duration, time),
              smoothstep(start + duration * .64, start + duration + .04, time));
}

void main() {
  ivec2 uv = ivec2(gl_FragCoord.xy);
  uint i = uint(uv.y * textureSize(uPos, 0).x + uv.x);
  float a = hash(i + 198u), b = hash(i + 18349u), c = hash(i + 75301u), d = hash(i + 934017u);
  vec4 previous = texelFetch(uPos, uv, 0);
  vec4 motion = texelFetch(uVel, uv, 0);
  vec3 p = previous.xyz, v = motion.xyz;
  float settled = previous.w;
  vec2 view = vec2(max(1., uAspect), max(1., 1./uAspect));
  vec2 hand = (uPointer - .5) * vec2(2., -2.) * view;
  gScale = view.y;
  gHand = hand / gScale;
  float pace = .16 * (.74 + .48 * a);
  float travel = fract(hash(i + 281902u) - uTime * pace);
  if (uFigure > .5) {
    vec4 target = texelFetch(uFigureMap, uv, 0);
    vec3 q = target.xyz;
    float material = floor(target.w + .001), extra = fract(target.w + .001);
    float gathering = 1., deposit, glow = 1., quick = 4.;
    bool snap = false;
    vec3 goal;
    if (uFigure < 1.5) {
      // The title is written left to right by a gust, then holds.
      float width = min(2.6, 1.74 * view.x);
      float across = q.x + .5;
      vec3 place = vec3(q.x * width, .03 + q.y * width, q.z);
      vec3 phase = timing(uBuild, .05 + .42 * across + .05 * a, .25);
      gathering = phase.x; deposit = phase.z;
      float wind = 1. - phase.y;
      vec3 guide = place + wind * vec3(-.34 - .22 * b, .30 * (c - .5) + .12 * sin(TAU * (across + phase.y)), .12 * (d - .5));
      goal = mix(guide, place, deposit);
    } else {
      Grain g = Grain(a, b, c, d);
      vec3 place;
      if (uFigure < 2.5) place = voidPlace(q, material, extra, g, glow, snap, quick);
      else if (uFigure < 3.5) place = shrinePlace(q, material, extra, g, glow, snap, quick);
      else if (uFigure < 4.5) place = gardenPlace(q, material, extra, g, glow, snap, quick);
      else if (uFigure < 5.5) place = perfectionPlace(q, material, extra, g, glow, snap, quick);
      else place = lovePlace(q, material, extra, g, glow, snap, quick);
      place *= gScale;
      // The shell leaves the hand, carries each grain outward, and sets it down where it belongs.
      vec2 away = project(place) - uOrigin;
      float far = length(away);
      float span = min(far, 4.4);
      float front = uWave * (.82 + .18 * a);
      deposit = smoothstep(span - .02, span + .18, front);
      vec3 guide = vec3(uOrigin + away / max(far, .0001) * min(span, front), 0.);
      goal = mix(guide, place, deposit);
    }
    float response = mix(.95, mix(13., 17., a), gathering);
    v += (goal - p) * response * response * uDt;
    if (uHasTips > .5 && uFigure > 1.5) {
      // Fingers stir what has already been set down.
      vec2 seen = project(p);
      vec2 impulse = vec2(0.);
      for (int j=0; j<5; j++) {
        vec2 delta = seen - uFingers[j].xy;
        impulse += uFingers[j].zw * exp(-dot(delta,delta)*14.);
      }
      v.xy += impulse * 45. * deposit * uDt;
    }
    v /= 1. + 2. * response * uDt;
    p += v * uDt;
    if (snap && deposit > .99) {
      p = goal;
      v = vec3(0.);
    }
    float arrival = deposit * (1. - smoothstep(.025, .25, length(goal - p)));
    settled = mix(settled, deposit * mix(settled, 1., arrival), 1. - exp(-9. * uDt));
    nextPosition = vec4(p, settled);
    nextVelocity = vec4(v, mix(motion.w, mix(.30, 1., gathering) * glow, 1. - exp(-quick * uDt)));
    return;
  }
  float along = pow(travel, 1.48);
  float segment = along * 31.;
  int k = min(int(segment), 30);
  vec2 path = mix(uTrail[k], uTrail[k+1], fract(segment));
  vec2 heading = uTrail[k] - uTrail[k+1];
  heading /= max(.0001,length(heading));
  vec2 normal = vec2(-heading.y,heading.x);
  float strand = floor(a * 8.);
  float swell = smoothstep(0.,.22,along);
  float ribbon = (.016 + .090 * swell) * (c+d-1.)
               + swell * (.045*sin(along*17. - uTime*1.4 + strand*.75)
                        + .039*sin(along*9. + uTime*.7));
  vec3 stream = vec3(path + normal * ribbon, (.012 + .095*swell) * (a-.5));
  float front = exp(-along * 11.);
  vec3 feed = vec3(mix(heading * (.12+.23*along),uMotion,front),0.);

  // Moving radial waves keep refilling the same spokes, including while the hand is still.
  float ray = floor(a * 110.);
  float theta = (ray + .55 * (c - .5)) * TAU / 110. + .10 * sin(uTime * .6) + .04 * sin(ray * 1.6);
  float wave = .5 - .5 * cos(TAU * (b + uTime * (.135 + .055 * d)));
  float r = .255 + .455 * (.62 * wave + .38 * c);
  r *= (.94 + .08 * uOpenness) * (1. + .038 * sin(theta * 5. + uTime) + .022 * sin(theta * 13.));
  vec2 disc = vec2(cos(theta), sin(theta)) * r;
  float depth = (c - .5) * .052 + .024 * sin(theta * 2. + uTime * .6);
  vec3 target = vec3(hand + disc, depth);
  float formation = uRing;
  // Recycle at the faint tail, without a bright shortcut across a curved stroke.
  if (formation < .05 && settled < .015 && travel + pace * uDt >= 1.) {
    p = stream;
    v = feed;
  }
  vec3 error = mix(stream - p, target - p, formation);
  float spring = mix(34. + 410.*front, 50., formation);
  float drag = mix(9.5 + 24.5*front, 12.5, formation);
  vec2 radial = p.xy - hand;
  vec2 curl = vec2(radial.y, -radial.x) * .7;
  vec3 drive = mix(feed, vec3(curl, 0.), formation);
  vec2 impulse = vec2(0.);
  if (uHasTips > .5) {
    for (int j=0; j<5; j++) {
      vec2 delta = p.xy-uFingers[j].xy;
      impulse += uFingers[j].zw * exp(-dot(delta,delta)*17.);
    }
    impulse *= mix(1.8,9.,formation);
  }
  v += (spring * error + drive * drag * mix(.58, .17, formation) + vec3(impulse,0.)) * uDt;
  v /= 1. + drag * uDt;
  p += v * uDt;
  nextPosition = vec4(p, settled * exp(-7.5 * uDt));
  float trailLight = (.16 + .84 * (1. - smoothstep(.12,1.,along))) * (1. + .60*front);
  trailLight *= 1.-smoothstep(.90,1.,travel);
  float light = mix(trailLight,1.,formation);
  nextVelocity = vec4(v, mix(light, motion.w, settled * exp(-5. * uDt)));
}
