export const FIELD_WIDTH = 400;
export const FIELD_HEIGHT = 250;
export const PARTICLE_COUNT = FIELD_WIDTH * FIELD_HEIGHT;

export type ParticlePoint = readonly [number, number, number, number];

// A small deterministic generator keeps every domain identical between reloads.
export function random(seed: number) {
  let value = seed >>> 0;
  return () => {
    value += 0x6d2b79f5;
    let t = value;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

/** Initial stream positions and velocities for the GPU. */
export function createSeeds(): { position: Float32Array; velocity: Float32Array } {
  const position = new Float32Array(PARTICLE_COUNT * 4);
  const velocity = new Float32Array(PARTICLE_COUNT * 4);
  const next = random(0x5eedcafe);
  for (let i = 0; i < PARTICLE_COUNT; i += 1) {
    const x = -1.85 + (i / (PARTICLE_COUNT - 1)) * 3.7 + (next() - 0.5) * 0.025;
    const k = i * 4;
    position[k] = x;
    position[k + 1] = 0.15 * Math.sin(x * 3) + 0.07 * Math.sin(x * 7) + (next() - 0.5) * 0.17;
    position[k + 2] = (next() - 0.5) * 0.26;
    velocity[k] = 0.4 + next() * 0.14;
    velocity[k + 1] = 0.025 * Math.cos(x * 3) + (next() - 0.5) * 0.025;
    velocity[k + 2] = (next() - 0.5) * 0.035;
    velocity[k + 3] = 1;
  }
  return { position, velocity };
}

/** Fill one target texture from a point sampler. `slot` runs 0..1 across the particles. */
export function sampleFigure(sample: (next: () => number, slot: number) => ParticlePoint, seed: number) {
  const next = random(seed);
  const data = new Float32Array(PARTICLE_COUNT * 4);
  for (let i = 0; i < PARTICLE_COUNT; i += 1) data.set(sample(next, i / PARTICLE_COUNT), i * 4);
  return data;
}
