import type { ParticlePoint } from '../seeds.ts';
import { voidPoint } from './void.ts';
import { shrinePoint } from './shrine.ts';
import { gardenPoint } from './garden.ts';
import { perfectionPoint } from './perfection.ts';
import { lovePoint } from './love.ts';

export type Domain = {
  /** File prefix of the domain's sampler and GLSL chunks. */
  key: string;
  name: string;
  hanja: string;
  /** The hand sign that casts it: index, middle, ring and little finger, raised or not. The thumb is free. */
  fingers: readonly [boolean, boolean, boolean, boolean];
  point: (next: () => number, slot: number) => ParticlePoint;
  seed: number;
  /** Where the caster's face sits across `public/portraits/<key>.jpg` (0 left, 1 right), for narrow screens. */
  face: number;
};

// The order here is the order of the number keys and of the figures in the shaders.
export const DOMAINS: readonly Domain[] = [
  { key: 'void', name: '무량공처', hanja: '無量空処', fingers: [true, true, false, false], point: voidPoint, seed: 0xec11b5e, face: .44 },
  { key: 'shrine', name: '복마어주자', hanja: '伏魔御廚子', fingers: [true, false, false, true], point: shrinePoint, seed: 0x3a9da1a, face: .47 },
  { key: 'garden', name: '감합암예정', hanja: '嵌合暗翳庭', fingers: [false, false, false, true], point: gardenPoint, seed: 0xc0221d0, face: .5 },
  { key: 'perfection', name: '자폐원돈과', hanja: '自閉円頓裹', fingers: [true, true, true, false], point: perfectionPoint, seed: 0x5e1fbad, face: .44 },
  { key: 'love', name: '진안상애', hanja: '真贋相愛', fingers: [false, true, true, true], point: lovePoint, seed: 0x10ca7a5, face: .46 },
];
