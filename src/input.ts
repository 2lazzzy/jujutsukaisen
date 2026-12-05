export const TITLE = 1;
export const DOMAIN_COUNT = 5;
export const HOLD_MS = 450;
export const CAST_MS = 1250;
export const FIST_MS = 350;
export const LOST_MS = 12000;
// After someone has used it, the demonstration waits this long before casting on its own again.
export const ATTRACT_MS = 20000;
// The shell waits while the grains fall into the hand, then leaves it at this speed (screen half-heights per second).
export const WAVE_DELAY = .28;
export const WAVE_SPEED = 3;

export type Gesture = 'stream' | 'open' | 'fist';

export type FieldInput = {
  x: number;
  y: number;
  gesture: Gesture;
  openness: number;
  strength: number;
  tips?: {x: number; y: number}[];
  /** 0 nothing, 1 the title being written, 2 and up the open domain. */
  figure: number;
};

type SignedPose = { gesture: Gesture; sign: number };

/**
 * A held hand sign casts a domain: the title is written first, then the domain opens and stays
 * until a fist, another sign, or a long absence of the hand.
 */
export function domainController() {
  let domain = 0, castAt = 0;
  let sign = 0, signSince = 0, fistSince = -1, lostSince = -1;
  return {
    get domain() { return domain; },
    cast(next: number, now: number) {
      if (next === domain || next < 1 || next > DOMAIN_COUNT) return;
      domain = next;
      castAt = now;
    },
    release() { domain = 0; },
    isOpen(now: number) { return domain > 0 && now - castAt >= CAST_MS; },
    hand(pose: SignedPose | null, now: number) {
      if (!pose) {
        sign = 0;
        fistSince = -1;
        if (lostSince < 0) lostSince = now;
        if (now - lostSince >= LOST_MS) domain = 0;
        return;
      }
      lostSince = -1;
      if (pose.gesture === 'fist') {
        sign = 0;
        if (fistSince < 0) fistSince = now;
        if (this.isOpen(now) && now - fistSince >= FIST_MS) domain = 0;
        return;
      }
      fistSince = -1;
      if (pose.sign !== sign) {
        sign = pose.sign;
        signSince = now;
      }
      if (sign && now - signSince >= HOLD_MS) this.cast(sign, now);
    },
    figure(now: number) {
      return !domain ? 0 : now - castAt < CAST_MS ? TITLE : domain + 1;
    },
  };
}

/** Where a point of the mirrored camera image lands when the image covers the screen. */
export function coverPoint(x: number, y: number, screenAspect: number, videoAspect: number) {
  return screenAspect > videoAspect
    ? { x, y: (y - .5) * screenAspect / videoAspect + .5 }
    : { x: (x - .5) * videoAspect / screenAspect + .5, y };
}

const PREVIEW_LOOP = 12;

/** With nobody at the controls: a wandering stream that never casts anything. */
export function wander(t: number): FieldInput {
  return { x: .5 + .34 * Math.sin(t * .84 + .42), y: .5 + .19 * Math.sin(t * 1.38), gesture: 'stream', tips: undefined, figure: 0, openness: .45, strength: 0 };
}

/** Which domain (1 and up) the demonstration casts in its loop at `t`. */
export const previewDomain = (t: number) => Math.floor(t / PREVIEW_LOOP) % DOMAIN_COUNT + 1;

/** The demonstration: the wandering stream, an open ring, then each domain in turn. `t` counts from its start. */
export function preview(t: number): FieldInput {
  const phase = t % PREVIEW_LOOP;
  if (phase < 2.2 || phase >= 11.2) return wander(t);
  const domain = previewDomain(t);
  return {
    x: .5 + .045 * Math.sin(t * .64),
    y: .5 + .030 * Math.sin(t * .73 + .4),
    gesture: phase < 3.2 ? 'open' : 'stream',
    tips: undefined,
    figure: phase < 3.2 ? 0 : phase < 3.2 + CAST_MS / 1000 ? TITLE : domain + 1,
    openness: phase < 3.2 ? 1 : .45,
    strength: 0,
  };
}
