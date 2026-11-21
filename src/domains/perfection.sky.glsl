// ==== perfection: the hands ====
// This block is the same, letter for letter, in perfection.field.glsl and perfection.sky.glsl: the grains and the
// pen drawing behind them must agree on where every finger is. Change one, copy it to the other, and raise
// PERFECTION_BLOCK in both. Check before saving:
//   diff <(sed -n '1,/==== end/p' perfection.field.glsl) <(sed -n '1,/==== end/p' perfection.sky.glsl)
const float PERFECTION_BLOCK = 4.;
// A hand has a wrist, three axes (x across the palm toward the thumb, y toward the fingertips, z out of the palm;
// one unit is the width of the palm) and five fingers of three bones that curl.
// The hands are listed from the farthest to the nearest, and each hides what lies behind it:
//   0 to 5    empty rows, kept so the numbering of the rest stays (the wall of hands read as stripes; ink took it)
//   6 to 13   small ones deep in the well: two tiny ones far down, the rest coming up round the edge of the
//             dark middle, fingers outward, their arms sinking back into it
//   14 to 19  the ring that closes around the dark middle (17 a half closed fist turned three quarters)
//   20 to 23  the clasped pair, in four layers: the fingers of one, the other's palm, the first one's palm,
//             the other's fingers. So the fingers of each lie between and over the other's.
//   24, 25    two large ones just in front of the ring
//   26 to 29  huge soft ones right in front of the eye, at the edges of the screen
const int PERFECTION_HANDS = 30;
const int PERFECTION_WALL = 6;
const int PERFECTION_CLASP = 20;
const vec2 PERFECTION_SUN = vec2(-.45, .89);   // where the pen imagines the light: shading goes on the other side
// x, y = the direction from the heart out to the wrist, z = how close the fingertips come to the heart,
// w = how wide the palm appears. For the clasped pair z is how far the middle of the pair lies from the heart,
// for the hands in the well how far from it the wrist comes up.
const vec4 PERFECTION_AT[30] = vec4[30](
  vec4(-.30, -.95,  .85, .66), vec4( .25,  .97,  .76, .64), vec4(-.66,  .75,  .78, .70),
  vec4( .52, -.86,  .88, .70), vec4(-.99, -.12,  .80, .80), vec4( .96,  .28,  .86, .80),
  vec4( .71,  .71,  .10, .048), vec4(-.91, -.42,  .13, .060), vec4(-.22,  .97,  .33, .110), vec4( .80, -.60,  .36, .120),
  vec4(-.10, -.99,  .31, .125), vec4(-.88,  .47,  .40, .135), vec4( .87,  .50,  .37, .125), vec4(-.70, -.71,  .36, .140),
  vec4(-.12,  .99,  .22, .60), vec4( .94, -.34,  .28, .67), vec4(-.74,  .67,  .20, .65),
  vec4(-.96, -.30,  .18, .74), vec4(-.97,  .16,  .26, .72), vec4( .46, -.89,  .20, .74),
  vec4( .92,  .42, 1.10, .38), vec4( .92,  .42, 1.10, .38), vec4( .92,  .42, 1.10, .38), vec4( .92,  .42, 1.10, .38),
  vec4(-.87,  .50,  .95, .62), vec4( .93, -.36, 1.20, .64),
  vec4(-.80, -.60,  .85, 1.10), vec4( .75,  .66,  .85, .95), vec4(-.70,  .72,  .55, 1.00), vec4( .80, -.60,  .50, 1.15));
const float PERFECTION_DEPTH[30] = float[30](
  -26., -24., -22., -20., -18., -16.,
  -28., -22., -12., -10.5, -9., -8., -7., -6.,
  -3.4, -2.8, -2.2, -1.8, -1.0, -.8,
  -.45, -.45, -.45, -.45,
  .6, .9,
  1.5, 1.75, 1.95, 2.15);
// How each is turned: x = how far its aim strays from the heart, y = pitch (negative: the fingertips reach away
// from the viewer), z = roll (0 shows the palm, 3.14 the back), w = 1 for a right hand, -1 for a left one.
const vec4 PERFECTION_POSE[30] = vec4[30](
  vec4( .10, -.15,  .20,  1.), vec4(-.12, -.15, 3.00, -1.), vec4( .12, -.12,  .15, -1.),
  vec4(-.14, -.15, 2.95,  1.), vec4(-.08, -.10,  .25, -1.), vec4( .12, -.12, 3.05,  1.),
  vec4( .10,  .65,  .30,  1.), vec4(-.12,  .65, 2.90, -1.), vec4( .08,  .60,  .10,  1.), vec4(-.10,  .55, 3.30, -1.),
  vec4( .14,  .60, -.25,  1.), vec4(-.08,  .55, 2.95,  1.), vec4( .10,  .60,  .20, -1.), vec4(-.12,  .55, 3.25,  1.),
  vec4( .25, -.50,  .15,  1.), vec4(-.22, -.40, 3.40,  1.), vec4(-.25, -.45, 2.85, -1.),
  vec4( .05,  .05, 2.55,  1.), vec4( .20, -.35,  .25,  1.), vec4( .25, -.40, -.20, -1.),
  vec4( 0.,   .06, 3.02,  1.), vec4( 0.,   .06,  .12,  1.), vec4( 0.,   .06, 3.02,  1.), vec4( 0.,   .06,  .12,  1.),
  vec4( .06, -.28, 3.35, -1.), vec4(-.10, -.25,  .20,  1.),
  vec4( .14, -.25,  .30,  1.), vec4(-.10, -.20, 2.85, -1.), vec4( .06, -.30, 3.50, -1.), vec4(-.22, -.15,  .20,  1.));
// How each lives: x = how curled its fingers rest, y = how far the curl swings, z = its phase,
// w = how much it turns toward the viewer's hand.
const vec4 PERFECTION_LIFE[30] = vec4[30](
  vec4(.30, .14, 0.3, 0.), vec4(.40, .16, 1.9, 0.), vec4(.25, .14, 3.1, 0.),
  vec4(.45, .16, 4.6, 0.), vec4(.30, .14, 5.4, 0.), vec4(.38, .16, 0.9, 0.),
  vec4(.30, .25, 0.3, 0.), vec4(.45, .30, 1.9, 0.), vec4(.25, .20, 3.3, 0.), vec4(.55, .30, 4.7, 0.),
  vec4(.30, .25, 6.0, 0.), vec4(.45, .30, 0.9, 0.), vec4(.30, .25, 2.5, 0.), vec4(.50, .30, 4.1, 0.),
  vec4(.30, .20, 3.9, .30), vec4(.50, .28, 5.0, .30), vec4(.38, .24, 2.2, .30),
  vec4(.75, .10, 2.9, .10), vec4(.22, .18, 0.6, .40), vec4(.20, .18, 1.1, .40),
  vec4(.34, .10, 0.4, 0.), vec4(.34, .10, 2.0, 0.), vec4(.34, .10, 0.4, 0.), vec4(.34, .10, 2.0, 0.),
  vec4(.32, .18, 1.3, .70), vec4(.26, .16, 4.0, .70),
  vec4(.22, .16, 0.0, 1.), vec4(.30, .18, 1.7, 1.), vec4(.35, .15, 3.1, 1.), vec4(.18, .15, 4.4, 1.));
// The four fingers, index to little: where the knuckle sits (x, y), how long the finger is, how thick,
// and how far it fans out when the hand is open.
const vec4 PERFECTION_KNUCKLE_X = vec4(.335, .112, -.112, -.33);
const vec4 PERFECTION_KNUCKLE_Y = vec4(1.10, 1.15, 1.12, 1.02);
const vec4 PERFECTION_LENGTH = vec4(1.12, 1.24, 1.15, .90);
const vec4 PERFECTION_GIRTH = vec4(.082, .085, .080, .071);
const vec4 PERFECTION_FAN = vec4(.12, .03, -.07, -.18);

struct PerfectionHand {
  vec3 wrist, side, reach, face;   // the wrist and the three axes, in the world
  vec3 look;                       // the direction to the eye, in the hand's frame
  vec2 guest;                      // the viewer's hand, in the hand's frame
  float size, k, scale;            // palm width on the screen, perspective of the wrist, world units per palm width
  float grab, squeeze, arm;        // closing on the viewer's hand, the tightening of the whole domain, forearm length
};

// The dark middle that every hand reaches for.
vec2 perfectionHeart() { return vec2(0., mix(-.05, .05, smoothstep(.5, 1.5, uAspect))); }

// How much to hold back around the title (near the bottom of the screen, higher on a narrow one) so it stays readable.
float perfectionTitle(vec2 s) {
  float narrow = 1. - smoothstep(.58, .66, uAspect);
  vec2 off = vec2(s.x, s.y - mix(-.85, -.62, narrow)) / mix(vec2(.42, .15), vec2(.27, .12), narrow);
  return exp(-dot(off, off));
}

// An integer hash (the same on every GPU): the bits of the two numbers, mixed.
float perfectionRand(vec2 p) {
  uvec2 v = floatBitsToUint(p + 0.) * 1664525u + 1013904223u;
  v.x += v.y * 1664525u; v.y += v.x * 1664525u;
  v ^= v >> 16u;
  v.x += v.y * 1664525u; v.y += v.x * 1664525u;
  v ^= v >> 16u;
  return float(v.x ^ v.y) * 2.3283064e-10;
}

// Now and then the whole domain tightens: every hand pushes in and half closes, then lets go.
float perfectionSqueeze() { return pow(.5 + .5 * sin(uTime * .24 - 1.2), 3.); }

// How long the forearm is (in palm widths) and where along it the arm has sunk into the dark. Deep and ring
// hands keep only their wrist; the near ones show their arms running off the screen.
float perfectionArm(int id) { return id < 14 ? 3.0 : id < 20 ? 2.4 : id < 26 ? 3.0 : 2.6; }
float perfectionFade(int id) { return id < 14 ? .42 : id < 20 ? .30 : .60; }
// The forearm's thickness at `run` palm widths behind the knuckle end of the wrist: narrow at the wrist, then swelling.
float perfectionWristR(float run, float arm) {
  return run < .52 ? mix(.29, .25, run / .52) * (1. - .44 * (run / .52) * (1. - run / .52))
                   : mix(.25, .42, (run - .52) / (arm - .30)) * (1. - .44 * ((run - .52) / (arm - .30)) * (1. - (run - .52) / (arm - .30)));
}

// Where a hand's wrist appears on the screen with the eye at rest, which way it points, and its size.
void perfectionAim(int id, vec2 guest, float squeeze, out vec2 seen, out vec2 ahead, out float size) {
  vec4 at = PERFECTION_AT[id], life = PERFECTION_LIFE[id];
  vec2 heart = perfectionHeart();
  // On a narrow screen all of it shrinks, and the hands keep coming in from the sides and the diagonals,
  // so that their fingers cross the middle of the screen.
  float wide = smoothstep(.5, 1.5, uAspect);
  size = at.w * mix(.66, 1., wide);
  vec2 away = normalize(vec2(at.x * mix(1.3, 1., wide), at.y));
  if (id < 14) {
    // The hands in the well come up round the edge of the dark middle, fingers outward, arms sinking into it.
    seen = heart + away * at.z * mix(.75, 1., wide);
    float stray = PERFECTION_POSE[id].x + .06 * sin(uTime * .38 + life.z * 2.3);
    ahead = normalize(away + vec2(-away.y, away.x) * stray);
    seen += ahead * size * (.25 * sin(uTime * .45 + life.z) + .40 * squeeze);
    return;
  }
  // The near ones keep to the corners there: straight above the middle they would be a blur over everything.
  if (id >= 24) away = normalize(mix(vec2(sign(at.x) * max(abs(at.x), .85), at.y), away, wide));
  if (id >= PERFECTION_CLASP && id < PERFECTION_CLASP + 4) {
    // The clasped pair lie toward each other, one palm up and one palm down, half a finger apart so that the
    // fingers of one pass between the fingers of the other. They tighten and loosen.
    vec2 middle = heart + away * at.z * mix(.72, 1., wide);
    middle.x = min(middle.x, uAspect - .22);
    float lie = -.72 + .05 * sin(uTime * .23);
    vec2 axis = vec2(cos(lie), sin(lie));
    float mine = (id == PERFECTION_CLASP + 1 || id == PERFECTION_CLASP + 3) ? -1. : 1.;
    seen = middle + mine * axis * size * (1.27 + .05 * sin(uTime * .5));
    if (mine > 0.) seen += vec2(-axis.y, axis.x) * size * .112;
    ahead = -mine * axis;
    return;
  }
  // On a narrow screen the wrists come in closer, so that the fingers cross the middle, and the hands from below
  // stop under the title and reach up toward it.
  float under = (1. - wide) * smoothstep(-.45, -.75, away.y) * .78;
  seen = heart + away * (at.z * mix(.42, 1., wide) + under + 2.2 * size * mix(id < 24 ? .70 : id < 26 ? .85 : 1.05, 1., wide));
  // Every other hand points at the heart, or at the viewer's hand as far as it cares to,
  // and keeps drifting in and out along that line.
  vec2 toward = heart + (guest - heart) * life.w - seen;
  vec2 n = toward / max(length(toward), .001);
  float stray = PERFECTION_POSE[id].x + .05 * sin(uTime * .38 + life.z * 2.3);
  ahead = normalize(n + vec2(-n.y, n.x) * stray);
  seen += n * size * (.10 * sin(uTime * .45 + life.z) + .30 * squeeze - .08);
}

// A quick test before a hand is posed: can the screen point s lie on it at all?
bool perfectionNear(int id, vec2 s, vec2 cam, vec2 seen, vec2 ahead, float size) {
  float k = 3.5 / (3.5 - PERFECTION_DEPTH[id]);
  vec2 q = (s - seen - cam * (1. - k)) / size;
  vec2 p = vec2(q.x * ahead.y - q.y * ahead.x, dot(q, ahead));
  if (abs(p.x) > 1.9 || p.y > 3.0 || p.y < -perfectionArm(id) * 1.2 - .3) return false;
  return p.y > -.5 || abs(p.x) < .8 - .22 * p.y;
}

PerfectionHand perfectionPose(int id, vec2 guest, float squeeze, vec2 seen, vec2 ahead, float size) {
  PerfectionHand H;
  vec4 pose = PERFECTION_POSE[id], life = PERFECTION_LIFE[id];
  float depth = PERFECTION_DEPTH[id];
  float pitch = pose.y + .07 * sin(uTime * .27 + life.z * 1.3);
  float roll = pose.z + .20 * sin(uTime * .31 + life.z * 1.7);
  H.size = size;
  H.k = 3.5 / (3.5 - depth);
  H.scale = size / H.k;
  H.reach = vec3(ahead * cos(pitch), sin(pitch));
  vec3 level = vec3(ahead.y, -ahead.x, 0.);
  vec3 lift = cross(level, H.reach);
  H.side = (level * cos(roll) + lift * sin(roll)) * pose.w;
  H.face = lift * cos(roll) - level * sin(roll);
  H.wrist = vec3(seen / H.k, depth);
  vec3 eye = normalize(vec3(0., 0., 3.5) - H.wrist);
  H.look = vec3(dot(eye, H.side), dot(eye, H.reach), dot(eye, H.face));
  vec2 palm = (guest - seen) / size;
  H.guest = vec2(dot(palm, level.xy) * cos(roll) * pose.w, dot(palm, ahead));
  // A hand that follows the viewer closes when the viewer's hand comes in front of its palm.
  vec2 off = H.guest - vec2(0., 1.3);
  H.grab = life.w > 0. ? (.35 + .45 * life.w) * exp(-dot(off, off) * size * size * .9) : 0.;
  H.squeeze = squeeze;
  H.arm = perfectionArm(id);
  return H;
}

// How far a finger (0 index to 3 little, 4 thumb) is curled right now (0 straight, 1 a fist), and how far it
// leans sideways toward the viewer's hand. Fingers curl and open one after another.
float perfectionCurl(int id, float finger, PerfectionHand H, out float lean) {
  int seed = id == PERFECTION_CLASP ? PERFECTION_CLASP + 2 : id == PERFECTION_CLASP + 3 ? PERFECTION_CLASP + 1 : id;
  vec4 life = PERFECTION_LIFE[id];
  lean = clamp(((finger < 3.5 ? PERFECTION_KNUCKLE_X[int(finger)] : .6) - H.guest.x) * -.35 / max(H.guest.y - 1.1, .6), -.50, .50) * life.w;
  float wave = sin(uTime * (.50 + .12 * fract(float(seed) * .618)) + life.z + finger * .62);
  float own = (fract(float(seed) * .618 + finger * .377) - .5) * .22;   // no two fingers of a hand rest alike
  return clamp(life.x + own + life.y * wave + H.grab + .22 * H.squeeze, .03, 1.);
}

// The bones of a finger, in the hand's frame: where it starts, the direction it runs in when straight, the
// direction it folds toward, its length and thickness, and the angle of each of its three bones.
void perfectionBones(float finger, float curl, float lean, out vec3 root, out vec3 axis, out vec3 fold,
                     out float len, out float girth, out vec3 angles) {
  vec3 bends;
  if (finger < 3.5) {
    int f = int(finger);
    float fan = PERFECTION_FAN[f] * (1.3 - 1.1 * curl) + lean;
    root = vec3(PERFECTION_KNUCKLE_X[f], PERFECTION_KNUCKLE_Y[f], 0.);
    axis = vec3(sin(fan), cos(fan), 0.);
    fold = vec3(0., 0., 1.);
    len = PERFECTION_LENGTH[f];
    girth = PERFECTION_GIRTH[f];
    bends = curl * vec3(1.05, 1.80, 1.20);
  } else {
    // The thumb starts near the wrist, stands out to the side, and folds across the palm.
    float open = max(.35, .95 - .60 * curl) + lean;
    root = vec3(.34, .16, .02);
    axis = vec3(sin(open), cos(open), 0.);
    fold = normalize(vec3(-cos(open) * .7, sin(open) * .7, .72));
    len = 1.08;
    girth = .108;
    bends = curl * vec3(.18, .85, 1.0);
  }
  angles = vec3(bends.x, bends.x + bends.y, bends.x + bends.y + bends.z);
}

// Where a point of the hand (given in the hand's frame) appears on the screen, and its perspective.
vec2 perfectionSee(PerfectionHand H, vec3 at, vec2 cam, out float kz) {
  vec3 p = H.wrist + (H.side * at.x + H.reach * at.y + H.face * at.z) * H.scale;
  kz = 3.5 / max(.4, 3.5 - p.z);
  return p.xy * kz + cam * (1. - kz);
}

// Distance from s to a bone drawn from a to b on the screen, as thick as ra at a and rb at b and a little
// waisted in between. `t` is the place along it (0 at a, 1 at b), `across` the place across it (-1 to 1).
float perfectionBone(vec2 s, vec2 a, vec2 b, float ra, float rb, out float t, out float across) {
  vec2 pa = s - a, ba = b - a;
  float l2 = max(dot(ba, ba), 1e-8);
  t = dot(pa, ba) / l2;
  float h = clamp(t, 0., 1.);
  float r = mix(ra, rb, h) * (1. - .60 * h * (1. - h));
  across = (pa.x * ba.y - pa.y * ba.x) / (sqrt(l2) * r);
  return length(pa - ba * h) - r;
}

// The outline of a hand as the eye sees it: the distance from the screen point s to it (negative inside),
// in design units. `slack` widens the search for soft edges.
//   dist = distance to the nearest finger, to the next nearest finger, to the palm and forearm
//   on   = on the nearest finger: which finger, the place along it (0 knuckle to 1 tip), the place across it
//          (-1 to 1), and whether its palm side (positive) or its nail side (negative) faces the eye
//   more = on the nearest finger: where the middle of its palm side lies across it (-1 to 1), which of its two
//          edges is lit (1 or -1), how much of that bone's length the eye sees (1 side on, near 0 end on), and
//          which bone. Where the forearm is nearer than any finger: the place
//          across the forearm, its lit edge, the place along it (0 at the wrist to 1), 0. On the palm: 0, 1, 0, 0.
float perfectionShape(int id, PerfectionHand H, vec2 s, vec2 cam, float slack, out vec4 on, out vec4 more, out vec3 dist) {
  dist = vec3(1e3);
  on = vec4(0.);
  more = vec4(0., 1., 0., 0.);
  bool fingers = id != PERFECTION_CLASP + 1 && id != PERFECTION_CLASP + 2;
  bool body = id != PERFECTION_CLASP && id != PERFECTION_CLASP + 3;
  float ka, kb, t, x;
  if (body) {
    // The palm: three broad bones from the heel of the hand to the knuckles.
    // Lifted toward the eye as far as the grains of the slab's rounded edge lie, so that pen and grains agree.
    float lifted = H.look.z < 0. ? -.10 : .10;
    for (int m = -1; m < 2; m++) {
      vec2 a = perfectionSee(H, vec3(float(m) * .15, .10, lifted), cam, ka);
      vec2 b = perfectionSee(H, vec3(float(m) * .31, 1.0, lifted), cam, kb);
      dist.z = min(dist.z, perfectionBone(s, a, b, .17 * H.scale * ka, .19 * H.scale * kb, t, x));
    }
    // The forearm runs back from the wrist: narrow at the wrist, then widening. Two bones.
    vec2 a = perfectionSee(H, vec3(0., .22, 0.), cam, ka);
    vec2 w = perfectionSee(H, vec3(0., -.30, 0.), cam, kb);
    vec2 n = normalize(vec2(w.y - a.y, a.x - w.x));
    float d = perfectionBone(s, a, w, .29 * H.scale * ka, .25 * H.scale * kb, t, x);
    float run = clamp(t, 0., 1.) * .52;
    vec2 b = perfectionSee(H, vec3(0., -H.arm, 0.), cam, ka);
    float tb, xb, db = perfectionBone(s, w, b, .25 * H.scale * kb, .42 * H.scale * ka, tb, xb);
    if (db < d) { d = db; x = xb; run = .52 + clamp(tb, 0., 1.) * (H.arm - .30); }
    if (d < dist.z) {
      dist.z = d;
      more = vec4(x, dot(n, PERFECTION_SUN) < 0. ? -1. : 1., clamp(run / (H.arm + .22), .001, 1.), 0.);
    }
  }
  if (fingers) for (int f = 0; f < 5; f++) {
    float finger = float(f), lean, curl = perfectionCurl(id, finger, H, lean);
    vec3 root, axis, fold, angles;
    float len, girth;
    perfectionBones(finger, curl, lean, root, axis, fold, len, girth, angles);
    vec2 a = perfectionSee(H, root, cam, ka);
    float far = (len + girth) * H.scale * ka * 1.15 + slack;
    if (dot(s - a, s - a) > far * far) continue;
    float end = f < 4 ? .75 : .70;   // how much thinner the tip is than the root
    float best = 1e3, done = 0., ra = girth * H.scale * ka;
    vec4 here = vec4(0.), there = vec4(0.);
    vec3 at = root;
    for (int b = 0; b < 3; b++) {
      float angle = angles[b];
      float piece = b == 0 ? .46 * len : b == 1 ? .28 * len : .26 * len - girth * end;
      vec3 dir = axis * cos(angle) + fold * sin(angle);
      at += dir * piece;
      vec2 c = perfectionSee(H, at, cam, kb);
      float rb = girth * (b == 0 ? 1.10 : b == 1 ? 1.0 : end) * H.scale * kb;
      float d = perfectionBone(s, a, c, ra, rb, t, x);
      if (d < best) {
        best = d;
        vec3 over = fold * cos(angle) - axis * sin(angle);   // out of the palm side of this bone
        vec2 n = normalize(vec2(c.y - a.y, a.x - c.x) + vec2(1e-6, 0.));
        vec3 overWorld = H.side * over.x + H.reach * over.y + H.face * over.z;
        // Past the end of a middle bone (its rounded knuckle, when the next bone curls away) the place runs on,
        // so the fold at the joint stays a line instead of covering the whole knuckle.
        here = vec4(finger, (done + clamp(t, b == 0 ? 0. : -.4, b == 2 ? 1. : 1.4) * piece) / len, x, dot(over, H.look));
        float seenLen = length(c - a) / max(piece * H.scale * kb, 1e-6);
        there = vec4(dot(overWorld.xy, n), dot(n, PERFECTION_SUN) < 0. ? -1. : 1., clamp(seenLen, .05, 1.), float(b));
      }
      a = c;
      ra = rb;
      done += piece;
    }
    if (best < dist.x) {
      dist.y = dist.x;
      dist.x = best;
      on = here;
      if (best < dist.z) more = there;
    } else dist.y = min(dist.y, best);
  }
  return min(dist.x, dist.z);
}

// The pen on a finger: folds on the palm side of each joint, wrinkles over each knuckle on the nail side.
// `along` runs from the knuckle to the tip, `across` from -1 to 1 over that side. Returns how much ink
// a pen `nib` wide (in palm widths) leaves there.
float perfectionFolds(float along, float across, float len, bool nailSide, float nib) {
  float bow = 1. - across * across, ink;
  if (!nailSide) {
    float d = min(abs(along - .455 + .014 * bow), abs(along - .735 + .012 * bow)) * len;
    ink = (1. - smoothstep(nib * .5, nib, d)) * step(abs(across), .82);
    d = abs(along - .495 + .014 * bow) * len;
    ink = max(ink, (1. - smoothstep(nib * .5, nib, d)) * step(abs(across), .50));
  } else {
    float spread = 1. - .5 * across * across;
    float d = min(abs(along - .46), abs(abs(along - .46) - .036 * spread)) * len;
    ink = (1. - smoothstep(nib * .5, nib, d)) * step(abs(across), .62);
    d = abs(abs(along - .74) - .018 * spread) * len;
    ink = max(ink, (1. - smoothstep(nib * .5, nib, d)) * step(abs(across), .52));
  }
  return ink;
}

// The pen on the palm (its three lines) or on the back of the hand (a tendon to each knuckle).
// `p` is a place in the hand's frame.
float perfectionPalmPen(vec2 p, bool back, float nib) {
  float d;
  if (!back) {
    d = abs(p.y - (.90 + .54 * p.x + .77 * p.x * p.x)) + max(p.x - .20, 0.) + max(-.44 - p.x, 0.);
    d = min(d, abs(p.y - (.676 + .466 * p.x - .576 * p.x * p.x)) + max(p.x - .42, 0.) + max(-.28 - p.x, 0.));
    d = min(d, abs(length(p - vec2(.55, .30)) - .55) + max(p.y - .80, 0.) + max(.06 - p.y, 0.) + max(p.x - .40, 0.));
  } else {
    d = 1e3;
    for (int f = 0; f < 4; f++) {
      vec2 a = vec2(PERFECTION_KNUCKLE_X[f], PERFECTION_KNUCKLE_Y[f] - .20), b = vec2(PERFECTION_KNUCKLE_X[f] * .35, .20);
      vec2 pa = p - a, ba = b - a;
      d = min(d, length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0., .62)));
    }
  }
  return 1. - smoothstep(nib * .5, nib, d);
}
// ==== end of the hands ====

// One round drop in each cell of a grid: a few big ones, many small.
float perfectionDrops(vec2 p, float most) {
  vec2 cell = floor(p);
  vec2 at = .3 + .4 * vec2(skyHash(cell), skyHash(cell + 7.3));
  float r = most * pow(skyHash(cell + 3.1), 3.);
  return 1. - smoothstep(r - .03, r, length(fract(p) - at));
}

// Pen hatching: groups of slanted strokes that come in from the shadowed edge, each a different length,
// only over the shadowed half. `slant` is how far a stroke runs along the limb as it crosses it.
// `run` is the place along the limb in palm widths, `edge` runs from -1 at the shadowed outline to 1 at the lit one,
// `often` is the share of the limb that carries strokes and `deep` how far the longest reach across it.
// Big hands get many fine strokes; small ones, where the pen is wide next to the hand, fewer.
float perfectionHatch(float which, float run, float edge, float nib, float often, float deep, float slant) {
  float rows = clamp(.48 / nib, 14., 30.);
  float row = (run + edge * slant) * rows;
  float line = floor(row);
  float group = step(1. - often, perfectionRand(vec2(floor(line / 5.), which)));
  float longer = .08 + .92 * pow(perfectionRand(vec2(line, which + 3.)), .7);
  group *= step(.25, perfectionRand(vec2(line, which + 9.)));   // the pen skips a stroke now and then
  float stroke = 1. - smoothstep(nib * .30, nib * .60, abs(fract(row) - .5) / rows);
  // Strokes start at the shadowed outline and never cross into the lit half.
  float reach = min(-.86 + deep * longer, -.04);
  return stroke * group * (1. - smoothstep(reach - .10, reach, edge));
}

// 자폐원돈과: black, spattered with ink, with a dim cold glow at the bottom of the well. In front of that the hands
// are drawn the way the manga draws them: flat bone white flesh, a black outline, folds at the joints, nails, lines
// on the palm and pen hatching on the shadowed side. They are the same hands the grains sit on (the block above
// poses both), from the farthest to the nearest, each one covering what lies behind it. The grains bring the light.
vec3 perfectionSky(vec2 d, vec2 cam, out vec3 rim) {
  rim = vec3(.82, .84, 1.);
  float px = fwidth(d.y);   // one pixel, in design units
  vec2 view = vec2(max(1., uAspect), max(1., 1. / uAspect));
  vec2 guest = (uPointer - .5) * vec2(2., -2.) * view / view.y;   // the viewer's hand, as the field chunk has it
  float squeeze = perfectionSqueeze();
  vec3 there = vec3(.005, .005, .007);
  // The glow at the bottom of the well, with the very middle left dark.
  vec2 well = d - cam * (1. - 3.5 / 43.5) - perfectionHeart();
  float r = length(well * vec2(.8, 1.));
  there += vec3(.04, .04, .08) * exp(-r * r * 2.2) * smoothstep(.02, .45, r);
  // Ink thrown at the farthest wall: blots, and a spray of drops that thickens around them.
  vec2 wall = skyLayer(d, cam, -30.) * .25;
  wall += .25 * vec2(skyNoise(wall * 1.9 + 2.), skyNoise(wall * 1.9 + 11.));
  float mass = skyFbm(mat2(.825, .565, -.565, .825) * wall * 1.9 + 4.);
  float spray = smoothstep(.42, .60, mass);
  float ink = max(smoothstep(.615, .63, mass), perfectionDrops(wall * 7., .30) * spray);
  ink = max(ink, perfectionDrops(wall * 19. + 5., .30) * spray * .8);
  there += vec3(.12, .12, .13) * ink;

  // Paper tooth, and a hand-drawn wobble for the outlines.
  float tooth = .80 + .28 * skyNoise(d * 5.3 + 3.) + .10 * skyNoise(d * 140.);
  vec2 rough = .006 * (vec2(skyNoise(d * 13.), skyNoise(d * 13. + 17.)) - .5);
  // From the nearest back: each hand lays its flesh over what is still uncovered, and a pixel that is covered
  // stops looking for hands behind.
  vec3 front = vec3(0.);
  float open = 1.;
  for (int i = PERFECTION_HANDS - 1; i >= PERFECTION_WALL; i--) {
    if (open < .004) break;
    vec2 seen, ahead;
    float size;
    perfectionAim(i, guest, squeeze, seen, ahead, size);
    if (!perfectionNear(i, d, cam, seen, ahead, size)) continue;
    PerfectionHand H = perfectionPose(i, guest, squeeze, seen, ahead, size);
    // The hands right in front of the eye are out of focus: soft at the edges, not quite solid, the pen blurred.
    float focus = smoothstep(1.12, 2.1, H.k);
    float blur = .022 * focus, soft = px * .75 + blur;
    vec4 on, more;
    vec3 dist;
    float edge = perfectionShape(i, H, d + rough * size * (1. - focus), cam, soft, on, more, dist);
    float cover = 1. - smoothstep(-soft, soft, edge);
    if (cover < .004) continue;
    bool arm = dist.z < dist.x && more.z > .02;
    if (dist.z < dist.x) cover *= 1. - smoothstep(.13 * perfectionFade(i), perfectionFade(i), more.z);   // the arm sinks into the dark
    cover *= mix(1., .95, focus);

    // The pen: as wide as it would be on paper, but never thinner than a pixel; lines too thin to draw fade.
    float nib = max(.016 * size, 1.15 * px);
    float faint = clamp(.016 * size / (1.15 * px), .30, 1.) * (1. - focus) * (1. - focus);
    float pen = nib / size;   // in palm widths
    float line = smoothstep(-nib - soft, -nib + soft * .5, edge);   // the outline
    bool palmUp = H.look.z > 0.;
    float shade = 0., nail = 0.;   // -1 on the shadowed side of a limb, 1 on the lit side
    if (dist.x < 0. && (palmUp || dist.z > 0.)) {
      // On a finger.
      float along = on.y, x = clamp(on.z, -1., 1.);
      bool thumb = on.x > 3.5, nailSide = on.w < 0.;
      float len = thumb ? 1. : PERFECTION_LENGTH[int(on.x)];
      float grown = thumb ? smoothstep(.22, .45, along) : smoothstep(.05, .20, along);
      // Its own outline where it lies over the palm, and a line between two fingers that touch.
      if (dist.z < 0.) line = max(line, smoothstep(-nib - soft, -nib + soft * .5, dist.x) * grown);
      line = max(line, (1. - smoothstep(nib * .5, nib * 1.3, dist.y - dist.x)) * (1. - smoothstep(-nib, nib * .5, dist.y)) * grown);
      float xs = clamp(nailSide ? x + more.x : x - more.x, -1., 1.);
      // No folds on a bone seen end on: every pixel of it lies at its root, so the fold would cover all of it.
      float sideOn = dist.x <= dist.z ? smoothstep(.30, .60, more.z) : 1.;
      line = max(line, perfectionFolds(along, xs, len, nailSide, pen) * sideOn);
      float plateIn = 0.;
      if (nailSide && along > .68 && (dist.x > dist.z || more.w > 1.5)) {
        // A nail on the last bone: a thin line round a pale plate.
        float narrow = sqrt(max(.04, 1. - more.x * more.x));
        vec2 plate = vec2((x + more.x) / (.60 * narrow), (along - .865) / .100);
        plate *= plate;
        float rr = sqrt(sqrt(dot(plate, plate)));
        float gap = abs(rr - 1.) * .100 * len;
        line = max(line, .85 * (1. - smoothstep(pen * .25, pen * .5, gap)));
        plateIn = 1. - smoothstep(.80, .95, rr);
      }
      // Hatching, but not past the last joint, where it would blacken the nail or the knuckle.
      line = max(line, .9 * perfectionHatch(on.x * 7. + float(i), along * len, x * more.y, pen, .5, .9, .11) * (1. - smoothstep(.66, .72, along)));
      nail = plateIn;
      shade = x * more.y;
    } else if (arm) {
      shade = clamp(more.x, -1., 1.) * more.y;
      // Two creases across the wrist.
      float crease = min(abs(more.z * (H.arm + .22) - .20), abs(more.z * (H.arm + .22) - .27));
      if (palmUp) line = max(line, (1. - smoothstep(pen * .5, pen, crease)) * step(abs(more.x), .7));
      // A long broken stroke down the shadowed side of the forearm, and a few groups of hatching.
      float run = more.z * (H.arm + .22);
      float dash = step(.38, perfectionRand(vec2(floor(run * 2.6), 71. + float(i)))) * smoothstep(.28, .36, run) * step(1., H.k);
      line = max(line, .8 * dash * (1. - smoothstep(pen * .5, pen, abs(shade + .45) * .36)));
      line = max(line, .9 * perfectionHatch(41. + float(i), run, shade, pen, .25, .6, .14));
    } else {
      // On the palm or the back of the hand: find the place in the hand's frame that lies under this pixel.
      vec3 middle = H.wrist + (H.reach * .55 + H.face * (palmUp ? .13 : -.13)) * H.scale;
      float kc = 3.5 / max(.4, 3.5 - middle.z);
      vec2 origin = middle.xy * kc + cam * (1. - kc);
      vec2 jx = (H.side.xy + (middle.xy - cam) * (kc / 3.5) * H.side.z) * (H.scale * kc);
      vec2 jy = (H.reach.xy + (middle.xy - cam) * (kc / 3.5) * H.reach.z) * (H.scale * kc);
      float det = jx.x * jy.y - jx.y * jy.x;
      if (abs(det) > 1e-6) {
        vec2 off = d - origin;
        vec2 p = vec2(off.x * jy.y - off.y * jy.x, jx.x * off.y - jx.y * off.x) / det + vec2(0., .55);
        float lit = dot(H.side.xy, PERFECTION_SUN) < 0. ? -1. : 1.;
        line = max(line, perfectionPalmPen(p, !palmUp, pen * (palmUp ? 1. : .7)) * (palmUp ? 1. : .45));
        shade = clamp(p.x / .46, -1., 1.) * lit;
        float across = clamp(p.x / .46, -1., 1.) * lit;
        line = max(line, .9 * perfectionHatch(53. + float(i), p.y + .15 * p.x * p.x, across, pen, .35, .45, .16));
      }
    }
    // Flesh: paper white near, greyer and a little blue only for the hands deep down.
    float nearness = smoothstep(.10, .90, H.k);
    vec3 flesh = mix(vec3(.70, .72, .88), vec3(.97, .95, .92), smoothstep(.25, .55, H.k))
               * mix(.22, .78, pow(nearness, 1.1)) * mix(1., .92, focus) * tooth;
    flesh *= (1. + .22 * shade) * (1. + .15 * nail) * (1. - .94 * faint * line);
    front += open * cover * flesh;
    open *= 1. - cover;
  }
  // A shadow under the title.
  there = front + open * there;
  there *= 1. - .62 * perfectionTitle(d);
  // A last spatter of ink over everything: drops of every size round a few wet patches, and long flung streaks.
  vec2 spot = skyLayer(d, cam, -6.) * 1.3;
  float wet = smoothstep(.42, .58, skyFbm(spot * .8 + 2.));
  float spat = max(perfectionDrops(spot * 1.6 + 9., .24), perfectionDrops(spot * 4.5 + 2., .30) * .9) * wet;
  vec2 flung = mat2(.80, .60, -.60, .80) * spot;
  spat = max(spat, perfectionDrops(flung * vec2(1.1, 7.) + 4., .40) * smoothstep(.52, .62, skyFbm(spot * .5 + 7.)));
  there *= 1. - mix(.45, .85, open) * spat;   // the hands catch less of it than the dark
  return there;
}
