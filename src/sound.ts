/** Synthesised cues, so the page ships no audio files. Silent until a tap or key press unlocks audio. */
export function createSound() {
  let ctx: AudioContext | null = null;
  let muted = false;
  let noise: AudioBuffer | null = null;
  // The spoken chants (public/voice/<key>.mp3), decoded once on first use.
  const voices = new Map<string, Promise<AudioBuffer | null>>();
  let speaking: AudioBufferSourceNode | null = null;
  const voiceBuffer = (key: string) => {
    if (!ctx) return Promise.resolve(null);
    const context = ctx;
    let buffer = voices.get(key);
    if (!buffer) {
      buffer = fetch(`/voice/${key}.mp3`).then(res => res.ok ? res.arrayBuffer() : null)
        .then(data => data ? context.decodeAudioData(data) : null).catch(() => null);
      voices.set(key, buffer);
    }
    return buffer;
  };

  function voice(shape: (at: number, out: GainNode, ctx: AudioContext) => void) {
    if (muted || !ctx || ctx.state !== 'running') return;
    const out = ctx.createGain();
    out.connect(ctx.destination);
    shape(ctx.currentTime, out, ctx);
  }
  function sweep(ctx: AudioContext, out: AudioNode, type: OscillatorType, from: number, to: number, at: number, length: number, peak: number, attack = .02) {
    const osc = ctx.createOscillator(), gain = ctx.createGain();
    osc.type = type;
    osc.frequency.setValueAtTime(from, at);
    osc.frequency.exponentialRampToValueAtTime(to, at + length);
    gain.gain.setValueAtTime(.0001, at);
    gain.gain.exponentialRampToValueAtTime(peak, at + attack);
    gain.gain.exponentialRampToValueAtTime(.0001, at + length);
    osc.connect(gain).connect(out);
    osc.start(at);
    osc.stop(at + length + .05);
  }
  function hiss(ctx: AudioContext, out: AudioNode, from: number, to: number, at: number, length: number, peak: number) {
    if (!noise) {
      noise = ctx.createBuffer(1, ctx.sampleRate * 2, ctx.sampleRate);
      const data = noise.getChannelData(0);
      for (let i = 0; i < data.length; i++) data[i] = Math.random() * 2 - 1;
    }
    const source = ctx.createBufferSource(), filter = ctx.createBiquadFilter(), gain = ctx.createGain();
    source.buffer = noise;
    filter.type = 'lowpass';
    filter.frequency.setValueAtTime(from, at);
    filter.frequency.exponentialRampToValueAtTime(to, at + length);
    gain.gain.setValueAtTime(peak, at);
    gain.gain.exponentialRampToValueAtTime(.0001, at + length);
    source.connect(filter).connect(gain).connect(out);
    source.start(at);
    source.stop(at + length + .05);
  }

  return {
    unlock() {
      try {
        ctx ??= new AudioContext();
        if (ctx.state === 'suspended') void ctx.resume();
        if (!voices.size) ['void', 'shrine', 'garden', 'perfection', 'love'].forEach(voiceBuffer);
      } catch { /* no audio on this device */ }
    },
    toggle() {
      muted = !muted;
      if (muted) { speaking?.stop(); speaking = null; }
      return muted;
    },
    /** The character speaks the domain's chant. A new chant cuts off the one before. */
    chant(key: string) {
      speaking?.stop();
      speaking = null;
      void voiceBuffer(key).then(buffer => {
        if (!buffer || muted || !ctx || ctx.state !== 'running') return;
        const source = ctx.createBufferSource(), gain = ctx.createGain();
        source.buffer = buffer;
        gain.gain.value = 1.1;
        source.connect(gain).connect(ctx.destination);
        source.start();
        speaking = source;
        source.onended = () => { if (speaking === source) speaking = null; };
      });
    },
    /** Silence a chant that is still speaking (the domain was let go). */
    hush() { speaking?.stop(); speaking = null; },
    /** The title is being written: a low tone climbs. */
    charge(seconds: number) {
      voice((at, out, ctx) => {
        sweep(ctx, out, 'sine', 48, 170, at, seconds, .16, seconds * .9);
        sweep(ctx, out, 'triangle', 96, 340, at, seconds, .05, seconds * .9);
      });
    },
    /** The shell leaves the hand: a deep drop under a wash of air. */
    burst() {
      voice((at, out, ctx) => {
        sweep(ctx, out, 'sine', 120, 27, at, 1.6, .85);
        sweep(ctx, out, 'sine', 62, 31, at, 2.2, .40, .05);
        hiss(ctx, out, 3200, 90, at, 1.3, .30);
      });
    },
    /** The domain lets go. */
    release() {
      voice((at, out, ctx) => {
        hiss(ctx, out, 900, 3600, at, .45, .10);
        sweep(ctx, out, 'sine', 70, 140, at, .4, .10);
      });
    },
  };
}

export type Sound = ReturnType<typeof createSound>;
