// 감합암예정: ribs and shadow drift toward the viewer; the shikigami move on their own.
// The great serpent rises out of the shadow on the left and holds its head high on the right.
vec2 gardenSerpent(float s, float t) {
  float lift = pow(max(s, 0.), .8);
  return vec2(mix(-1.62, .62, s) + .10 * sin(s * 9. - t * 1.6) * lift,
              -.66 + 1.22 * lift * (.78 + .22 * sin(s * 8. - t * 2.)));
}
vec3 gardenPlace(vec3 q, float material, float extra, Grain g, inout float glow, inout bool snap, inout float quick) {
  const float ground = -.56;
  if (material == 1. || material == 2.) {
    float along = 1. - cycle(q.z, .03, snap);
    glow = (1. - smoothstep(.62, 1., along)) * smoothstep(0., .045, along);
    vec2 at = q.xy;
    if (material == 2.) {
      at.y += .016 * sin(q.x * 9. + uTime * 1.3 + along * 40.);
      glow *= .30 + .70 * pow(.5 + .5 * sin(q.x * 14. + along * 60. - uTime * 1.8), 6.);
    }
    return vec3(at, 2.7 - 27. * along);
  }
  if (material == 5.) {
    float lift = cycle((q.y - ground) / 1.5, .05 + .06 * g.a, snap);
    glow = smoothstep(0., .08, lift) * (1. - smoothstep(.55, 1., lift));
    return vec3(q.x + .04 * sin(uTime * .8 + g.a * TAU + lift * 6.), ground + 1.5 * lift, mix(.4, -7., q.z));
  }
  if (material == 6. || material == 9.) {
    float t = uTime * .7;
    vec2 spine = gardenSerpent(q.x, t);
    vec2 heading = normalize(gardenSerpent(q.x + .012, t) - spine);
    float body = pow(sin(3.14159 * clamp(q.x * .96 + .02, 0., 1.)), .35);
    float head = smoothstep(.86, .93, q.x) * (1. - smoothstep(.975, 1., q.x));
    return vec3(spine + vec2(-heading.y, heading.x) * q.y * .062 * body * (1. + .85 * head), -.9);
  }
  if (material == 7.) {
    float id = floor(extra * 23.);
    float around = id / 22. * TAU + uTime * .45;
    float hop = abs(sin(uTime * 5. + id * 1.7)) * .05;
    float facing = sin(around) > 0. ? -1. : 1.;
    return vec3(cos(around) * 1.25 + q.x * facing, ground + .02 + hop + q.y, -1.2 + sin(around) * 1.4);
  }
  // The dogs breathe; on a narrow screen they come in from the sides.
  float side = sign(q.x);
  float inward = 1.12 * (1. - clamp(uAspect / 1.6, .40, 1.));
  return vec3(q.x - side * inward, q.y + .006 * sin(uTime * 1.4 + side), q.z);
}
