# Domains

A domain is four files in this folder, all starting with its key (`void`, `shrine`, `garden`, `perfection`, `love`):

| File | What it decides | Pasted into |
|---|---|---|
| `<key>.ts` | where each grain belongs (the point sampler) | - |
| `<key>.field.glsl` | where each grain is right now, and how bright | `../field.glsl` |
| `<key>.look.glsl` | each grain's colour | `../energy.vert.glsl` |
| `<key>.sky.glsl` | the backdrop behind the grains | `../backdrop.frag.glsl` |

`index.ts` lists the domains; the engine does the rest: the title, the shell that leaves the hand and sets each grain
down where it belongs, fingers stirring the grains, the camera picture, sound.

## The space

Everything is in **design units**. x points right, y up, z toward the viewer.

- The screen plane is z = 0. On it y runs from -1 (bottom edge) to 1 (top edge) on every screen. x is visible from
  `-uAspect` to `+uAspect` (`uAspect` = width / height: 1.78 on a laptop, about 0.46 on a phone held upright).
- The eye sits at z = 3.5. A point at depth z appears `k = 3.5 / (3.5 - z)` times its size, measured from the eye's
  axis: z = -3.5 is half size, z = -31.5 a tenth, z = +1.75 double. Depths from about -40 to +2.8 are usable.
- **The eye moves with the hand** (up to about 0.45 x aspect sideways and 0.3 up and down, plus a slow sway).
  Things at z = 0 stay put, far things follow the eye, near things slide against it. Layers at different depths
  sliding apart is the 2.5D effect: spread the scene over depth, do not paint it all on z = 0.
- Depth of field: where k > 1.25 grains grow large, soft and dim (at k = 3.4 they are 3.6 times as large). Use it
  for an out-of-focus foreground. Far grains (k < 1) get thinner.

## The grains

- 360,000 on a desktop, 160,000 on a phone. Each is a soft dash one to three pixels wide.
- They are **added** to the picture: overlapping grains get brighter and finally white, and nothing can be drawn
  black. Darkness is the absence of grains, or the sky chunk. Keep dense areas dimmer or their colour washes out.
- Final strength of a grain is about `look.a * glow * 0.09` (at 360,000 grains). `look.a` of 0.2 is faint, 0.5 normal,
  1 and above bright.

## `<key>.ts`: the sampler

```ts
import { random, type ParticlePoint } from '../seeds.ts';   // keep the .ts extension

export function <key>Point(next: () => number, slot: number): ParticlePoint {
  return [x, y, z, material + extra];
}
```

- Called once per grain. `slot` runs from 0 to 1 across the grains: give each part of the picture a share with
  `if (slot < .3) ...`. `next()` is a uniform random number in [0, 1), the same on every reload.
- `x, y, z` are whatever your field chunk wants to receive as `q`: usually the resting place in design units, but they
  may be parameters instead (an angle and a radius, a place along a curve, a phase in a loop).
- `material` is a whole number from 1 to 99 that you choose: one per kind of grain. `extra` is a fraction from 0 to
  0.99 for one more number per grain. List your materials in a comment at the top of the file.
- It must be quick: all grains in under about 300 ms. Build tables once at module level (`random(seed)` gives a
  private generator); do not allocate or search long lists per call. No DOM, no canvas: it also runs in Node tests.

## `<key>.field.glsl`: movement

```glsl
vec3 <key>Place(vec3 q, float material, float extra, Grain g, inout float glow, inout bool snap, inout float quick) {
  return place;   // design units, for this instant
}
```

Runs every frame for every grain. Animate with `uTime` (seconds).

- `g.a g.b g.c g.d`: four random numbers in [0, 1) that stay with the grain.
- `gHand`: the hand (or pointer) on the screen plane, in design units. `uAspect`, `uTime`, `uDt` are there too.
- `glow` multiplies the grain's brightness (0 hides it, values above 1 flash). `quick` is how fast the brightness
  follows `glow`, per second (4 by default; set 60 for a flash).
- Grains follow their place like a spring with a lag of about 0.07 s, so smooth motion needs nothing special.
  When a looping motion starts over, set `snap = true` on that step or the grain will streak across the screen:
  `float t = cycle(base, rate, snap);` returns a phase in [0, 1) that advances by `rate` per second from `base`
  and sets `snap` when it wraps.
- Helpers: `TAU`, `hash(uint)`, `hash2(float, float)` (a random number for a pair of whole numbers),
  `turn(angle)` (a 2 x 2 rotation), `cycle`.

## `<key>.look.glsl`: colour

```glsl
vec4 <key>Look(float material, float extra, float grain, vec3 p) { return vec4(tint, light); }
float <key>Streak(float material) { return 0.; }
```

- `tint` is rgb from 0 to 1 and `light` the brightness described above. `grain` is a random number in [0, 1) that
  stays with the grain: use it to vary shade and brightness. `p` is where the grain is now, in design units: use
  `p.z` to fade or tint with depth. `uTime` is available.
- `<key>Streak` returns 1 for kinds of grain that should be drawn as dashes along their motion (rain, sparks,
  anything rushing) and 0 for kinds that rest as still specks.

## `<key>.sky.glsl`: backdrop

```glsl
vec3 <key>Sky(vec2 d, vec2 cam, out vec3 rim) { rim = ...; return colour; }
```

- `d` is this pixel on the screen plane in design units and `cam` the eye's offset. Return the colour behind the
  grains. Keep it dark (mostly below 0.25): the grains are added on top.
- `rim` is the colour of the shell's edge and of the flash as the domain opens.
- The sky can do what grains cannot: solid dark shapes, soft gradients, fog, cloud texture, glows, water tint.
- `skyLayer(d, cam, z)` gives the point of a flat layer at depth z that lies under this pixel. Draw backdrop features
  in layer coordinates and they slide exactly like grains at that depth.
- Helpers: `skyHash(vec2)`, `skyNoise(vec2)`, `skyFbm(vec2)`, `skyLayer`, `uTime`, `uAspect`.

## Rules

- Start every function, constant and `#define` of your own with the key (`shrineTooth`, `SHRINE_POOL`): all chunks
  share one shader.
- GLSL ES 3.00. No reserved words as names (`flat`, `sample`, `input`, `output`, `filter`, `smooth`, `common`,
  `active`, `partition`, `half`, `fixed`, `patch`, `centroid`). Write floats with a point (`2.`, not `2`). Loops
  need constant bounds; keep them short, the field chunk runs 360,000 times a frame.
- No texture, image, video or audio from the original work goes into the repository. Draw with code.
- On an upright phone only x from about -0.46 to 0.46 is visible: use `uAspect` to keep the subject on screen.

## Looking at it

With the dev server running (`pnpm dev`, or the port you were given):

```bash
node tools/shot.mjs --port 8139 --cast 2 --at 2.0,6.5 --out /tmp/shrine.png
node tools/shot.mjs --port 8139 --cast 2 --at 6.5 --cam 0.6,0.1 --out /tmp/shrine-right.png
node tools/shot.mjs --port 8139 --cast 2 --at 6.5 --size 420x860 --out /tmp/shrine-phone.png
```

`--cast` is the domain's number (its place in `index.ts`, starting at 1), `--at` the seconds after loading (the
title takes 1.25 s, the shell about another 2 s; from 5 s on the domain is complete), `--cam` pins the eye for
comparing two viewpoints, `--size` the window. It prints the frame rate and any console error, shader compile
errors included.
