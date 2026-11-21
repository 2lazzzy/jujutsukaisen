import test from "node:test";
import assert from "node:assert/strict";
import { classifyHandGesture, mirroredTips, SIGNS, type Landmark } from "../src/hand.ts";
import { DOMAINS } from "../src/domains/index.ts";
import { DOMAIN_COUNT } from "../src/input.ts";

const point = (x: number, y: number, z = 0): Landmark => ({ x, y, z });

/** A flat hand seen from the front with the named fingers raised (thumb, index, middle, ring, little). */
function makeHand(raised: string[]) {
  const hand = Array.from({ length: 21 }, () => point(0, 0));
  const fingers = [[5, 6, 7, 8], [9, 10, 11, 12], [13, 14, 15, 16], [17, 18, 19, 20]];
  fingers.forEach(([mcp, pip, dip, tip], i) => {
    const x = [-0.28, 0, 0.18, 0.34][i];
    const extended = raised.includes(["index", "middle", "ring", "little"][i]);
    hand[mcp] = point(x, -0.22);
    hand[pip] = extended ? point(x, -0.42) : point(x, -0.28);
    hand[dip] = extended ? point(x, -0.64) : point(x + 0.06, -0.23);
    hand[tip] = extended ? point(x, -0.84) : point(x + 0.1, -0.16);
  });
  if (raised.includes("thumb")) {
    hand[2] = point(-0.46, -0.03); hand[3] = point(-0.62, 0); hand[4] = point(-0.76, 0.03);
  } else {
    hand[2] = point(-0.12, -0.08); hand[3] = point(-0.06, -0.14); hand[4] = point(0, -0.16);
  }
  return hand;
}

test("a closed hand is a fist, a single finger a stream, a full hand open", () => {
  assert.equal(classifyHandGesture(makeHand([])).gesture, "fist");
  assert.equal(classifyHandGesture(makeHand(["index"])).gesture, "stream");
  assert.equal(classifyHandGesture(makeHand(["thumb", "index", "middle", "ring", "little"])).gesture, "open");
});

test("each hand sign is read from the raised fingers, with or without the thumb", () => {
  for (const thumb of [[], ["thumb"]]) {
    assert.equal(classifyHandGesture(makeHand([...thumb, "index", "middle"])).sign, 1);
    assert.equal(classifyHandGesture(makeHand([...thumb, "index", "little"])).sign, 2);
    assert.equal(classifyHandGesture(makeHand([...thumb, "little"])).sign, 3);
    assert.equal(classifyHandGesture(makeHand([...thumb, "index", "middle", "ring"])).sign, 4);
    assert.equal(classifyHandGesture(makeHand([...thumb, "middle", "ring", "little"])).sign, 5);
  }
});

test("pointing, a fist, an open hand and other finger sets are not signs", () => {
  for (const raised of [[], ["index"], ["thumb"], ["index", "middle", "ring", "little"], ["thumb", "index", "middle", "ring", "little"], ["middle"], ["ring", "little"], ["index", "ring"], ["middle", "ring"]]) {
    assert.equal(classifyHandGesture(makeHand(raised)).sign, 0, raised.join("+") || "fist");
  }
});

test("the tracker's signs are the domains' signs, in the same order", () => {
  assert.deepEqual(SIGNS, DOMAINS.map(domain => domain.fingers));
  assert.equal(DOMAINS.length, DOMAIN_COUNT);
  assert.equal(new Set(SIGNS.map(String)).size, SIGNS.length);
});

test("a sign keeps steering from the index fingertip when it is raised", () => {
  assert.equal(classifyHandGesture(makeHand(["index", "middle"])).lead, 8);
  assert.equal(classifyHandGesture(makeHand(["little"])).lead, 20);
});

test("all five fingertips are mirrored in anatomical order and clipped to the screen", () => {
  const hand = makeHand(["thumb", "index", "middle", "ring", "little"]);
  const projected = hand.map(p => point(.5 + p.x * .2, .65 + p.y * .2));
  projected[20] = point(1.02, .21);
  assert.deepEqual(mirroredTips(projected), [4,8,12,16,20].map(i => ({
    x: Math.max(0, 1-projected[i].x), y: projected[i].y,
  })));
});
