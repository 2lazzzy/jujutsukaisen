precision highp float;
precision highp int;
uniform sampler2D uPos, uVel, uFigureMap;
uniform vec2 uPointer, uMotion, uOrigin;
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
// The great serpent rises out of the shadow on the left and holds its head high on the right.
vec2 serpent(float s, float t) {
  float lift = pow(max(s, 0.), .8);
  return vec2(mix(-1.62, .62, s) + .10 * sin(s * 9. - t * 1.6) * lift,
              -.66 + 1.22 * lift * (.78 + .22 * sin(s * 8. - t * 2.)));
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
  float pace = .16 * (.74 + .48 * a);
  float travel = fract(hash(i + 281902u) - uTime * pace);
  if (uFigure > .5) {
    vec4 target = texelFetch(uFigureMap, uv, 0);
    vec3 q = target.xyz;
    float material = floor(target.w + .001), extra = fract(target.w + .001);
    // Every domain is drawn for a screen one unit tall above and below the centre.
    float scale = view.y;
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
      vec3 place;
      if (uFigure < 2.5) {
        // 무량공처: the disk and the galaxy keep orbiting the sphere, and light rushes past the viewer.
        const vec2 core = vec2(0., .06);
        if (material == 2.) {
          float phi = q.y * TAU + uTime * .5 * pow(q.x, -1.5);
          vec2 orbit = vec2(cos(phi), sin(phi)) * q.x;
          vec2 ring = turn(-.20) * vec2(orbit.x, orbit.y * .16);
          place = vec3((core + ring) * scale, -.12 * orbit.y * scale);
          // The far half of the disk passes behind the sphere.
          if (orbit.y > 0. && length(ring) < .405) glow = 0.;
        } else if (material == 3.) {
          float phi = q.y * TAU + uTime * .05 / q.x;
          vec2 arm = turn(.14) * (vec2(cos(phi), sin(phi) * .60) * q.x);
          place = vec3((core + arm) * scale, q.z * scale);
          if (length(arm) < .43) glow = 0.;
        } else if (material == 4.) {
          float rate = .22 * (.6 + .8 * a);
          float cycle = fract(q.z + uTime * rate);
          snap = cycle < fract(q.z + (uTime - uDt) * rate);
          float along = 1. - cycle;
          float depth = 2.7 - 27. * along;
          place = vec3((core + q.xy) * scale + hand * .5 * along * along * (3.5 - depth) / 3.5, depth);
          // Light comes out from behind the sphere, never across its face.
          vec2 seen = place.xy * 3.5 / (3.5 - depth) / scale - core;
          glow = (1. - smoothstep(.72, 1., along)) * smoothstep(0., .045, along) * smoothstep(.40, .46, length(seen));
        } else if (material == 5.) {
          place = vec3(q.xy * scale, q.z);
          glow = (.4 + .6 * sin(uTime * (.8 + 2. * b) + a * TAU)) * step(.43, length(q.xy - core));
        } else if (material == 6.) {
          place = vec3((core + q.xy) * scale, 0.);
          glow = .7 + .3 * sin(uTime * 2.3 + q.x * 9.);
        } else {
          place = vec3((core + q.xy * (1. + .012 * sin(uTime * 1.7 + atan(q.y, q.x) * 3.))) * scale, 0.);
        }
      } else if (uFigure < 3.5) {
        // 복마어주자: the shrine stands still while cuts cross the air and embers rise.
        const float pool = -.42;
        if (material == 4.) {
          float lane = floor(q.z * 8.);
          float period = .70 + .30 * hash2(lane, 3.);
          float clock = uTime / period + lane * .37;
          float beat = floor(clock), within = fract(clock);
          snap = floor((uTime - uDt) / period + lane * .37) != beat;
          float r1 = hash2(lane, beat), r2 = hash2(lane + 31., beat), r3 = hash2(lane + 57., beat);
          float r4 = hash2(lane + 83., beat), r5 = hash2(lane + 109., beat);
          vec2 centre = (vec2(r1, r2) * 2. - 1.) * view * vec2(.8, .7);
          // Three of the cuts stay close to the hand.
          if (lane < 3.) centre = hand + (vec2(r1, r2) - .5) * .7;
          float angle = (r3 < .5 ? 1. : -1.) * mix(.30, 1.25, r4);
          vec2 stroke = vec2(cos(angle), sin(angle));
          float reach = .8 + 1.5 * r5;
          vec2 at = centre + stroke * q.x * reach * .5
                  + vec2(-stroke.y, stroke.x) * (q.y * .006 + .06 * reach * (1. - q.x * q.x) * (r5 - .5));
          place = vec3(at, 0.);
          // Each cut is drawn in an instant from one end to the other, then fades.
          float drawn = smoothstep(0., .03, within - .05 * (q.x * .5 + .5));
          glow = 2.4 * drawn * (1. - smoothstep(.10, .40, within));
          quick = 60.;
        } else if (material == 5.) {
          float rate = .030 + .045 * a, base = (q.y + 1.1) / 2.2;
          float cycle = fract(base + uTime * rate);
          snap = cycle < fract(base + (uTime - uDt) * rate);
          place = vec3((q.x + .05 * sin(uTime * .7 + a * TAU + cycle * 5.)) * scale, (cycle * 2.2 - 1.1) * scale, q.z * scale);
          glow = smoothstep(0., .06, cycle) * (1. - smoothstep(.9, 1., cycle));
        } else {
          vec2 at = q.xy;
          if (material == 3.) at.x += .010 * sin(uTime * 2. + q.y * 46.) * smoothstep(0., .1, pool - q.y);
          if (material == 6.) glow = .55 + .45 * sin(uTime * 3.1 + a * TAU);
          // On a narrow screen the shrine steps back to fit; the open water does not.
          float fit = material == 3. && extra < .25 ? 1. : min(1., uAspect / 1.05);
          place = vec3(vec2(at.x * fit, pool + (at.y - pool) * fit) * scale, q.z);
        }
      } else {
        // 감합암예정: ribs and shadow drift toward the viewer; the shikigami move on their own.
        const float ground = -.56;
        if (material == 1. || material == 2.) {
          float cycle = fract(q.z + uTime * .03);
          snap = cycle < fract(q.z + (uTime - uDt) * .03);
          float along = 1. - cycle;
          glow = (1. - smoothstep(.62, 1., along)) * smoothstep(0., .045, along);
          float depth = 2.7 - 27. * along;
          vec2 at = q.xy;
          if (material == 2.) {
            at.y += .016 * sin(q.x * 9. + uTime * 1.3 + along * 40.);
            glow *= .30 + .70 * pow(.5 + .5 * sin(q.x * 14. + along * 60. - uTime * 1.8), 6.);
          }
          place = vec3(at * scale + hand * .5 * along * along * (3.5 - depth) / 3.5, depth);
        } else if (material == 5.) {
          float rate = .05 + .06 * a, base = (q.y - ground) / 1.5;
          float lift = fract(base + uTime * rate);
          snap = lift < fract(base + (uTime - uDt) * rate);
          place = vec3((q.x + .04 * sin(uTime * .8 + a * TAU + lift * 6.)) * scale, (ground + 1.5 * lift) * scale, mix(.4, -7., q.z));
          glow = smoothstep(0., .08, lift) * (1. - smoothstep(.55, 1., lift));
        } else if (material == 6. || material == 9.) {
          float t = uTime * .7;
          vec2 spine = serpent(q.x, t);
          vec2 heading = normalize(serpent(q.x + .012, t) - spine);
          float body = pow(sin(3.14159 * clamp(q.x * .96 + .02, 0., 1.)), .35);
          float head = smoothstep(.86, .93, q.x) * (1. - smoothstep(.975, 1., q.x));
          place = vec3((spine + vec2(-heading.y, heading.x) * q.y * .062 * body * (1. + .85 * head)) * scale, -.9);
        } else if (material == 7.) {
          float id = floor(extra * 23.);
          float around = id / 22. * TAU + uTime * .45;
          float hop = abs(sin(uTime * 5. + id * 1.7)) * .05;
          float facing = sin(around) > 0. ? -1. : 1.;
          place = vec3(vec2(cos(around) * 1.25 + q.x * facing, ground + .02 + hop + q.y) * scale, -1.2 + sin(around) * 1.4);
        } else {
          // The dogs breathe; on a narrow screen they come in from the sides.
          float side = sign(q.x);
          float inward = 1.12 * (1. - clamp(uAspect / 1.6, .40, 1.));
          place = vec3(vec2(q.x - side * inward, q.y + .006 * sin(uTime * 1.4 + side)) * scale, q.z);
        }
      }
      // The shell leaves the hand, carries each grain outward, and sets it down where it belongs.
      vec2 apparent = place.xy * 3.5 / max(.4, 3.5 - place.z);
      vec2 away = apparent - uOrigin;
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
      vec2 seen = p.xy * 3.5 / max(.4, 3.5 - p.z);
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
