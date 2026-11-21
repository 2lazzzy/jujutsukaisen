import test from 'node:test';
import assert from 'node:assert/strict';
import { CAST_MS, DOMAIN_COUNT, FIST_MS, HOLD_MS, LOST_MS, TITLE, coverPoint, domainController, preview, wander } from '../src/input.ts';

const sign = (n: number) => ({ gesture: 'stream' as const, sign: n });
const fist = { gesture: 'fist' as const, sign: 0 };

test('a held sign writes the title, then opens its domain and keeps it open', () => {
  for (let n = 1; n <= DOMAIN_COUNT; n++) {
    const control = domainController();
    control.hand(sign(n), 0);
    assert.equal(control.figure(HOLD_MS - 1), 0);
    control.hand(sign(n), HOLD_MS - 1);
    assert.equal(control.figure(HOLD_MS - 1), 0);
    control.hand(sign(n), HOLD_MS);
    assert.equal(control.figure(HOLD_MS), TITLE);
    assert.equal(control.figure(HOLD_MS + CAST_MS - 1), TITLE);
    assert.equal(control.figure(HOLD_MS + CAST_MS), n + 1);
    // Lowering the fingers or pointing does not close it.
    control.hand(sign(0), HOLD_MS + CAST_MS + 500);
    assert.equal(control.figure(60_000), n + 1);
  }
});

test('a sign that flickers away starts its hold again', () => {
  const control = domainController();
  control.hand(sign(1), 0);
  control.hand(sign(0), 300);
  control.hand(sign(1), 350);
  control.hand(sign(1), 700);
  assert.equal(control.domain, 0);
  control.hand(sign(1), 350 + HOLD_MS);
  assert.equal(control.domain, 1);
});

test('a held fist releases an open domain, but not one still being cast', () => {
  const control = domainController();
  control.cast(2, 0);
  control.hand(fist, 100);
  control.hand(fist, 100 + FIST_MS);
  assert.equal(control.domain, 2);
  control.hand(sign(0), CAST_MS);
  control.hand(fist, CAST_MS + 10);
  control.hand(fist, CAST_MS + FIST_MS - 10);
  assert.equal(control.domain, 2);
  control.hand(fist, CAST_MS + 10 + FIST_MS);
  assert.equal(control.figure(CAST_MS + 10 + FIST_MS), 0);
});

test('another sign recasts, a long absence releases, and odd requests are ignored', () => {
  const control = domainController();
  control.cast(1, 0);
  control.hand(sign(3), 5000);
  control.hand(sign(3), 5000 + HOLD_MS);
  assert.equal(control.figure(5000 + HOLD_MS), TITLE);
  assert.equal(control.figure(5000 + HOLD_MS + CAST_MS), 4);
  control.cast(3, 9000);
  assert.equal(control.figure(9000), 4);
  control.cast(0, 9000);
  control.cast(DOMAIN_COUNT + 1, 9000);
  assert.equal(control.domain, 3);
  control.hand(null, 10_000);
  control.hand(null, 10_000 + LOST_MS - 1);
  assert.equal(control.domain, 3);
  control.hand(null, 10_000 + LOST_MS);
  assert.equal(control.domain, 0);
});

test('the demonstration wanders, opens the ring, then casts each domain in turn from its own start', () => {
  for (let i = 0; i < DOMAIN_COUNT; i++) {
    const start = i * 12;
    assert.equal(preview(start).figure, 0);
    assert.equal(preview(start + 2.5).gesture, 'open');
    assert.equal(preview(start + 3.3).figure, TITLE);
    assert.equal(preview(start + 3.2 + CAST_MS / 1000 + .01).figure, i + 2);
    assert.equal(preview(start + 11).figure, i + 2);
    assert.equal(preview(start + 11.5).figure, 0);
  }
  assert.equal(preview(DOMAIN_COUNT * 12 + 6).figure, 2);
});

test('the wandering stream never casts and stays on screen', () => {
  for (let t = 0; t < 60; t += .37) {
    const pose = wander(t);
    assert.equal(pose.figure, 0);
    assert.equal(pose.gesture, 'stream');
    assert.ok(pose.x > .1 && pose.x < .9 && pose.y > .2 && pose.y < .8);
  }
});

test('camera points follow the picture when it covers a wider or a taller screen', () => {
  const wide = coverPoint(.25, .25, 16 / 9, 4 / 3);
  assert.equal(wide.x, .25);
  assert.ok(Math.abs(wide.y - (.5 - .25 * (16 / 9) / (4 / 3))) < 1e-9);
  const tall = coverPoint(.25, .25, 9 / 16, 4 / 3);
  assert.equal(tall.y, .25);
  assert.ok(Math.abs(tall.x - (.5 - .25 * (4 / 3) / (9 / 16))) < 1e-9);
  assert.deepEqual(coverPoint(.5, .5, 2, 1), { x: .5, y: .5 });
});
