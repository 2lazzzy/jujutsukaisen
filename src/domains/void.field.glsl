// 무량공처: the disk and the galaxy keep orbiting the sphere, and light rushes past the viewer.
vec3 voidPlace(vec3 q, float material, float extra, Grain g, inout float glow, inout bool snap, inout float quick) {
  const vec2 core = vec2(0., .06);
  vec3 place;
  if (material == 2.) {
    float phi = q.y * TAU + uTime * .5 * pow(q.x, -1.5);
    vec2 orbit = vec2(cos(phi), sin(phi)) * q.x;
    vec2 ring = turn(-.20) * vec2(orbit.x, orbit.y * .16);
    place = vec3(core + ring, -.12 * orbit.y);
    // The far half of the disk passes behind the sphere.
    if (orbit.y > 0. && length(ring) < .405) glow = 0.;
  } else if (material == 3.) {
    float phi = q.y * TAU + uTime * .05 / q.x;
    vec2 arm = turn(.14) * (vec2(cos(phi), sin(phi) * .60) * q.x);
    place = vec3(core + arm, q.z);
    if (length(arm) < .43) glow = 0.;
  } else if (material == 4.) {
    float along = 1. - cycle(q.z, .22 * (.6 + .8 * g.a), snap);
    float depth = 2.7 - 27. * along;
    place = vec3(core + q.xy, depth);
    // Light comes out from behind the sphere, never across its face.
    vec2 seen = place.xy * 3.5 / (3.5 - depth) - core;
    glow = (1. - smoothstep(.72, 1., along)) * smoothstep(0., .045, along) * smoothstep(.40, .46, length(seen));
  } else if (material == 5.) {
    place = vec3(q.xy, q.z);
    glow = (.4 + .6 * sin(uTime * (.8 + 2. * g.b) + g.a * TAU)) * step(.43, length(q.xy - core));
  } else if (material == 6.) {
    place = vec3(core + q.xy, 0.);
    glow = .7 + .3 * sin(uTime * 2.3 + q.x * 9.);
  } else {
    place = vec3(core + q.xy * (1. + .012 * sin(uTime * 1.7 + atan(q.y, q.x) * 3.)), 0.);
  }
  return place;
}
