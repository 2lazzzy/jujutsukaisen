// 복마어주자: the shrine stands still while cuts cross the air and embers rise.
vec3 shrinePlace(vec3 q, float material, float extra, Grain g, inout float glow, inout bool snap, inout float quick) {
  const float pool = -.42;
  vec2 half_ = vec2(uAspect, 1.);
  if (material == 4.) {
    float lane = floor(q.z * 8.);
    float period = .70 + .30 * hash2(lane, 3.);
    float clock = uTime / period + lane * .37;
    float beat = floor(clock), within = fract(clock);
    if (floor((uTime - uDt) / period + lane * .37) != beat) snap = true;
    float r1 = hash2(lane, beat), r2 = hash2(lane + 31., beat), r3 = hash2(lane + 57., beat);
    float r4 = hash2(lane + 83., beat), r5 = hash2(lane + 109., beat);
    vec2 centre = (vec2(r1, r2) * 2. - 1.) * half_ * vec2(.8, .7);
    // Three of the cuts stay close to the hand.
    if (lane < 3.) centre = gHand + (vec2(r1, r2) - .5) * .7;
    float angle = (r3 < .5 ? 1. : -1.) * mix(.30, 1.25, r4);
    vec2 stroke = vec2(cos(angle), sin(angle));
    float reach = .8 + 1.5 * r5;
    vec2 at = centre + stroke * q.x * reach * .5
            + vec2(-stroke.y, stroke.x) * (q.y * .006 + .06 * reach * (1. - q.x * q.x) * (r5 - .5));
    // Each cut is drawn in an instant from one end to the other, then fades.
    float drawn = smoothstep(0., .03, within - .05 * (q.x * .5 + .5));
    glow = 2.4 * drawn * (1. - smoothstep(.10, .40, within));
    quick = 60.;
    return vec3(at, 0.);
  }
  if (material == 5.) {
    float rise = cycle((q.y + 1.1) / 2.2, .030 + .045 * g.a, snap);
    glow = smoothstep(0., .06, rise) * (1. - smoothstep(.9, 1., rise));
    return vec3(q.x + .05 * sin(uTime * .7 + g.a * TAU + rise * 5.), rise * 2.2 - 1.1, q.z);
  }
  vec2 at = q.xy;
  if (material == 3.) at.x += .010 * sin(uTime * 2. + q.y * 46.) * smoothstep(0., .1, pool - q.y);
  if (material == 6.) glow = .55 + .45 * sin(uTime * 3.1 + g.a * TAU);
  // On a narrow screen the shrine steps back to fit; the open water does not.
  float fit = material == 3. && extra < .25 ? 1. : min(1., uAspect / 1.05);
  return vec3(at.x * fit, pool + (at.y - pool) * fit, q.z);
}
