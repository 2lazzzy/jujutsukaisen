import field from './field.glsl?raw';
import vertex from './energy.vert.glsl?raw';
import fragment from './energy.frag.glsl?raw';
import backdrop from './backdrop.frag.glsl?raw';
import { DOMAINS } from './domains';

// Every domain brings three GLSL chunks (src/domains/README.md); they are pasted into the engine's shaders.
const chunks = import.meta.glob('./domains/*.glsl', { query: '?raw', import: 'default', eager: true }) as Record<string, string>;
const assemble = (shader: string, kind: string) =>
  shader.replace('// #domains', DOMAINS.map(domain => chunks[`./domains/${domain.key}.${kind}.glsl`]).join('\n'));

export const fieldShader = assemble(field, 'field');
export const grainVertex = assemble(vertex, 'look');
export const grainFragment = fragment;
export const backdropShader = assemble(backdrop, 'sky');
