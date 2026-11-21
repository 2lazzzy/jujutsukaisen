// Make the domain chants with ElevenLabs (eleven_v3). The key is read from the environment, never stored here.
//   ELEVENLABS_API_KEY=... node tools/chants.mjs [key ...] [--takes 2] [--out public/voice]
// Writes <out>/<key>-<n>.mp3 for each take; copy the chosen take to public/voice/<key>.mp3.
// Names are written in kana: the model misreads the domains' rare kanji.
import { mkdir, writeFile } from 'node:fs/promises';

export const CHANTS = {
  void: { voice: 'DOL4zlUH4vnnX1hByxsw', text: '[calm, confident] 領域展開。[pause] むりょうくうしょ。' },
  shrine: { voice: '2UGDsJpBJAiAlF0jQQ7x', text: '[menacing, low] 領域展開。[pause] ふくまみづし。' },
  garden: { voice: 'ss9cJxDAEMXP4wfQ3GPr', text: '[intense] ふるべ、ゆらゆら。[pause] 領域展開。[pause] かんごうあんえいてい。' },
  perfection: { voice: 'EbuvaInXUGWtpYRUnKLQ', text: '[playful, unhinged] 領域展開。[pause] じへいえんどんか。' },
  love: { voice: '4sirbXwrtRlmPV80MJkQ', text: '[quiet, determined] 領域展開。[pause] しんがんそうあい。' },
};

const key = process.env.ELEVENLABS_API_KEY;
if (!key) throw new Error('ELEVENLABS_API_KEY is not set');
const argv = process.argv.slice(2);
const flag = (name, fallback) => { const i = argv.indexOf(`--${name}`); return i < 0 ? fallback : argv[i + 1]; };
const takes = Number(flag('takes', 2));
const out = flag('out', 'public/voice');
const keys = argv.filter((a, i) => !a.startsWith('--') && !argv[i - 1]?.startsWith('--'));
await mkdir(out, { recursive: true });
for (const name of keys.length ? keys : Object.keys(CHANTS)) {
  const { voice, text } = CHANTS[name];
  for (let n = 1; n <= takes; n++) {
    const res = await fetch(`https://api.elevenlabs.io/v1/text-to-speech/${voice}?output_format=mp3_44100_128`, {
      method: 'POST',
      headers: { 'xi-api-key': key, 'content-type': 'application/json' },
      body: JSON.stringify({ text, model_id: 'eleven_v3', language_code: 'ja', voice_settings: { stability: 0.5 } }),
    });
    if (!res.ok) throw new Error(`${name} ${res.status}: ${await res.text()}`);
    const file = `${out}/${name}-${n}.mp3`;
    await writeFile(file, Buffer.from(await res.arrayBuffer()));
    console.log(`saved ${file}`);
  }
}
