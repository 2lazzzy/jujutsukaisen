import { PARTICLE_COUNT } from '../seeds.ts';

export const TITLE_TEXT = '領域展開';
export const TITLE_FONT = '"Yuji Syuku", "Hiragino Mincho ProN", "Noto Serif CJK JP", "Nanum Myeongjo", serif';

/** Sample the cast title into particle targets. x runs -.5 to .5 across the text and y uses the same unit. */
export function createTitleFigure(next: () => number) {
  const width = 1400, height = 420, pitch = 330;
  const data = new Float32Array(PARTICLE_COUNT * 4);
  const canvas = document.createElement('canvas');
  canvas.width = width;
  canvas.height = height;
  const ctx = canvas.getContext('2d', { willReadFrequently: true });
  if (!ctx) return data;
  ctx.font = `400 300px ${TITLE_FONT}`;
  ctx.textAlign = 'center';
  ctx.textBaseline = 'middle';
  ctx.fillStyle = '#fff';
  const chars = [...TITLE_TEXT];
  chars.forEach((char, i) => ctx.fillText(char, width / 2 + (i - (chars.length - 1) / 2) * pitch, height / 2 + 8));

  const pixels = ctx.getImageData(0, 0, width, height).data;
  const ink: number[] = [];
  let left = width, right = 0;
  for (let i = 0; i < width * height; i++) {
    if (pixels[i * 4 + 3] < 128) continue;
    ink.push(i);
    left = Math.min(left, i % width);
    right = Math.max(right, i % width);
  }
  if (!ink.length) return data;
  const span = right - left + 1, center = (left + right) / 2;
  for (let i = 0; i < PARTICLE_COUNT; i++) {
    const pixel = ink[Math.floor((i + next()) / PARTICLE_COUNT * ink.length)];
    data[i * 4] = (pixel % width + next() - .5 - center) / span;
    data[i * 4 + 1] = (height / 2 - Math.floor(pixel / width) + next() - .5) / span;
    data[i * 4 + 2] = (next() - .5) * .02;
    data[i * 4 + 3] = 1;
  }
  return data;
}
