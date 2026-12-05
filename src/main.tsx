import { useEffect, useMemo, useRef } from 'react';
import { createRoot } from 'react-dom/client';
import { Canvas, useFrame } from '@react-three/fiber';
import 'pretendard/dist/web/variable/pretendardvariable-dynamic-subset.css';
import '@fontsource/yuji-syuku/japanese-400.css';
import Swarm, { type CameraView } from './Swarm';
import { createSound, type Sound } from './sound';
import { ATTRACT_MS, CAST_MS, DOMAIN_COUNT, HOLD_MS, TITLE, coverPoint, domainController, preview, previewDomain, wander, type FieldInput } from './input';
import { TITLE_FONT, TITLE_TEXT } from './domains/title';
import { DOMAINS } from './domains';
import type { HandPose } from './hand';
import './style.css';

// A hand seen from the back: thumb at the side, then index to little finger. Raised fingers are drawn tall.
function SignIcon({fingers}: {fingers: readonly boolean[]}) {
  return <svg className="sign" viewBox="0 0 22 22" aria-hidden="true">
    <path d="M5.2 13.6 3 11.4" opacity=".45"/>
    {fingers.map((up, i) => <path key={i} d={`M${7 + i * 3.4} ${up ? 3.2 + (i === 1 ? 0 : i === 3 ? 2.2 : .9) : 9.6}V13`} opacity={up ? 1 : .45}/>)}
    <path d="M5.6 13.4h12.6v2.2a4 4 0 0 1-4 4h-4.4a4.2 4.2 0 0 1-4.2-4.2z" opacity=".45"/>
  </svg>;
}

// ?cast=2 opens that domain as soon as the page is up (used by tools/shot.mjs).
const autoCast = Number(new URLSearchParams(location.search).get('cast'));

type Stage = {
  camera: React.RefObject<CameraView>;
  sound: Sound;
  /** A figure began: 0 released, 1 the title, 2 and up a domain. `live` is false for the idle preview. */
  onFigure: (figure: number, live: boolean, domain: number) => void;
  onCamera: (on: boolean) => void;
  toggleView: () => void;
  toggleSound: () => void;
};

function Field({camera, sound, onFigure, onCamera, toggleView, toggleSound}: Stage) {
  const input = useRef<FieldInput>(preview(0));
  const hand = useRef<HandPose | null>(null);
  const pointer = useRef({ x: 0.5, y: 0.5, used: -Infinity, down: false, dragging: false, releasedOpen: false, pressedAt: 0, cast: false });
  const control = useMemo(() => domainController(), []);
  const tracking = useRef<null | 'starting' | (() => void)>(null);
  const shown = useRef(0);
  // When someone last used it, and when the demonstration last began (seconds on the render clock).
  const idle = useRef({ lastLive: -Infinity, began: -1 });

  useEffect(() => {
    let disposed = false;
    const p = pointer.current;
    if (autoCast) control.cast(autoCast, performance.now());
    async function enableCamera() {
      if (tracking.current || !navigator.mediaDevices?.getUserMedia) return;
      tracking.current = 'starting';
      try {
        const { startHandTracking } = await import('./hand');
        if (disposed) return;
        const { video, stop } = await startHandTracking(pose => {
          hand.current = pose;
          control.hand(pose, performance.now());
        });
        if (disposed) return stop();
        tracking.current = stop;
        camera.current.video = video;
        onCamera(true);
      } catch {
        tracking.current = null;
      }
    }
    function locate(e: PointerEvent) {
      p.x = e.clientX / window.innerWidth;
      p.y = e.clientY / window.innerHeight;
      p.used = performance.now();
    }
    let startX = 0, startY = 0;
    function down(e: PointerEvent) {
      if (!e.isPrimary || e.button !== 0 || (e.target as Element).closest?.('button')) return;
      locate(e);
      startX = e.clientX;
      startY = e.clientY;
      p.down = true;
      p.dragging = p.releasedOpen = p.cast = false;
      p.pressedAt = performance.now();
      sound.unlock();
      void enableCamera();
    }
    function move(e: PointerEvent) {
      if (!e.isPrimary) return;
      locate(e);
      if (p.down && Math.hypot(e.clientX - startX, e.clientY - startY) > 10) p.dragging = true;
      p.releasedOpen = false;
    }
    function up(e: PointerEvent) {
      if (!e.isPrimary || !p.down) return;
      locate(e);
      const tapped = !p.dragging && !p.cast;
      // A tap lets an open domain go; otherwise it opens the ring.
      if (tapped && control.isOpen(performance.now())) control.release();
      else p.releasedOpen = tapped;
      p.down = p.dragging = false;
    }
    function reset() {
      p.down = p.dragging = false;
      p.used = -Infinity;
    }
    function key(e: KeyboardEvent) {
      if (e.metaKey || e.ctrlKey || e.altKey) return;
      const k = e.key.toLowerCase();
      sound.unlock();
      if (k === 'c') void enableCamera();
      if (k === 'v') toggleView();
      if (k === 'm') toggleSound();
      if (k === 'escape') control.release();
      if (/^[1-9]$/.test(k) && Number(k) <= DOMAIN_COUNT) control.cast(Number(k), performance.now());
    }
    function stopCamera() {
      disposed = true;
      if (typeof tracking.current === 'function') tracking.current();
      tracking.current = null;
      hand.current = null;
      camera.current.video = null;
      onCamera(false);
    }
    window.addEventListener('pointerdown', down);
    window.addEventListener('pointermove', move);
    window.addEventListener('pointerup', up);
    window.addEventListener('pointercancel', reset);
    window.addEventListener('blur', reset);
    window.addEventListener('keydown', key);
    window.addEventListener('pagehide', stopCamera);
    const restore = () => { disposed = false; };
    window.addEventListener('pageshow', restore);
    // Re-enter hands-free on browsers where the user already allowed the camera.
    navigator.permissions?.query({name: 'camera' as PermissionName}).then(permission => {
      if (!disposed && permission.state === 'granted') void enableCamera();
    }).catch(() => {});
    return () => {
      stopCamera();
      window.removeEventListener('pointerdown', down);
      window.removeEventListener('pointermove', move);
      window.removeEventListener('pointerup', up);
      window.removeEventListener('pointercancel', reset);
      window.removeEventListener('blur', reset);
      window.removeEventListener('keydown', key);
      window.removeEventListener('pagehide', stopCamera);
      window.removeEventListener('pageshow', restore);
    };
  }, []);

  useFrame(({clock, size}) => {
    const now = performance.now(), p = pointer.current, pose = hand.current;
    // Without a camera, a long press casts the next domain.
    if (p.down && !p.dragging && !p.cast && now - p.pressedAt >= HOLD_MS) {
      p.cast = true;
      control.cast(control.domain % DOMAIN_COUNT + 1, now);
    }
    const touching = p.down || now - p.used < 6500;
    let figure = control.figure(now), live = true, domain = control.domain;
    if (pose) {
      const view = camera.current, video = view.video;
      // With the camera on screen, the grains must sit on the fingers as they appear in the picture.
      const place = view.show && video?.videoWidth
        ? (point: {x: number; y: number}) => coverPoint(point.x, point.y, size.width / size.height, video.videoWidth / video.videoHeight)
        : (point: {x: number; y: number}) => point;
      Object.assign(input.current, pose, place(pose), {tips: pose.tips.map(place), strength: 1, figure});
    } else if (touching || control.domain) {
      const gesture = !touching || !p.releasedOpen ? 'stream' : 'open';
      Object.assign(input.current, {x: touching ? p.x : .5, y: touching ? p.y : .5, gesture, openness: gesture === 'open' ? 1 : .45, strength: 1, tips: undefined, figure});
    } else if (now - idle.current.lastLive < ATTRACT_MS) {
      // Someone was just here: keep the stream wandering, but cast nothing on our own.
      Object.assign(input.current, wander(clock.elapsedTime));
      idle.current.began = -1;
      figure = 0;
    } else {
      if (idle.current.began < 0) idle.current.began = clock.elapsedTime;
      Object.assign(input.current, preview(clock.elapsedTime - idle.current.began));
      figure = input.current.figure;
      domain = previewDomain(clock.elapsedTime - idle.current.began);
      live = false;
    }
    if (pose || touching || control.domain) idle.current.lastLive = now;
    if (figure !== shown.current) {
      shown.current = figure;
      onFigure(figure, live, domain);
    }
  }, -2);
  return <Swarm input={input} camera={camera}/>;
}

function App() {
  const camera = useRef<CameraView>({video: null, show: true});
  const sound = useMemo(() => createSound(), []);
  const caption = useRef<HTMLParagraphElement>(null);
  const portrait = useRef<HTMLDivElement>(null);
  const viewButton = useRef<HTMLButtonElement>(null);
  const soundButton = useRef<HTMLButtonElement>(null);
  const stage = useMemo<Stage>(() => ({
    camera, sound,
    onFigure(figure, live, cast) {
      const el = caption.current;
      if (el) {
        const domain = DOMAINS[figure - TITLE - 1];
        if (domain) {
          el.querySelector('.hanja')!.textContent = domain.hanja;
        }
        el.dataset.open = String(!!domain);
      }
      document.documentElement.dataset.domain = String(Math.max(0, figure - TITLE));
      // While 領域展開 is written, the caster shows faintly behind it.
      const caster = portrait.current;
      if (caster) {
        const shown = figure === TITLE && DOMAINS[cast - 1];
        if (shown) caster.querySelectorAll('img').forEach(img => { img.dataset.on = String(img.dataset.key === shown.key); });
        caster.dataset.on = String(!!shown);
      }
      if (!live) return;
      // Only the spoken chant: the synthesised transition effects were taken out on 2026-11-22.
      if (figure === TITLE) {
        const chanted = DOMAINS[cast - 1];
        if (chanted) sound.chant(chanted.key);
      } else if (figure === 0) sound.hush();
    },
    onCamera(on) {
      if (viewButton.current) viewButton.current.hidden = !on;
    },
    toggleView() {
      camera.current.show = !camera.current.show;
      viewButton.current?.setAttribute('aria-pressed', String(camera.current.show));
    },
    toggleSound() {
      soundButton.current?.setAttribute('aria-pressed', String(!sound.toggle()));
    },
  }), [sound]);

  // The corner controls and the guide wake on movement and rest again.
  const chrome = useRef<HTMLDivElement>(null);
  useEffect(() => {
    let timer = 0;
    const wake = () => {
      chrome.current?.setAttribute('data-awake', '');
      clearTimeout(timer);
      timer = window.setTimeout(() => chrome.current?.removeAttribute('data-awake'), 5000);
    };
    wake();
    window.addEventListener('pointermove', wake);
    window.addEventListener('pointerdown', wake);
    window.addEventListener('keydown', wake);
    return () => {
      clearTimeout(timer);
      window.removeEventListener('pointermove', wake);
      window.removeEventListener('pointerdown', wake);
      window.removeEventListener('keydown', wake);
    };
  }, []);

  return <main aria-label="영역 입자 공간">
    <p className="sr-only" id="instructions">화면을 누르고 카메라를 허용하면 손으로 움직입니다. 검지를 움직이면 입자가 손끝을 따라오고, 손바닥을 펼치면 고리로 모입니다. 손 모양을 반 초 유지하면 영역이 펼쳐집니다. 검지와 중지를 세우면 무량공처, 검지와 새끼손가락을 세우면 복마어주자, 새끼손가락만 세우면 감합암예정, 검지와 중지와 약지를 세우면 자폐원돈과, 검지만 접고 나머지 세 손가락을 세우면 진안상애입니다. 주먹을 쥐면 영역이 풀립니다. 영역 안에서 손을 움직이면 시점이 따라 움직입니다. 카메라 없이는 숫자키 1부터 5로 펼치고 Escape로 풉니다. 화면을 길게 눌러도 펼쳐집니다.</p>
    <Canvas dpr={[1, 1.75]} gl={{alpha: false, antialias: false, powerPreference: 'high-performance'}} aria-label="손 모양으로 펼치는 영역" aria-describedby="instructions" tabIndex={0} fallback={<span>WebGL 2를 지원하는 브라우저에서 열어 주세요.</span>}>
      <Field {...stage}/>
    </Canvas>
    <div className="portrait" ref={portrait} data-on="false" aria-hidden="true">
      {DOMAINS.map(domain => <img key={domain.key} data-key={domain.key} data-on="false" src={`/portraits/${domain.key}.jpg`} alt="" decoding="async" style={{objectPosition: `${domain.face * 100}% 50%`}}/>)}
    </div>
    <p className="caption" ref={caption} data-open="false" aria-live="polite"><span className="hanja"/></p>
    <div className="chrome" ref={chrome}>
      <ul className="guide" aria-hidden="true">
        {DOMAINS.map((domain, i) => <li key={domain.name}><SignIcon fingers={domain.fingers}/><kbd>{i + 1}</kbd>{domain.hanja}</li>)}
        <li><SignIcon fingers={[false, false, false, false]}/><kbd>Esc</kbd>解除</li>
      </ul>
      <div className="controls">
        <button type="button" ref={viewButton} hidden aria-pressed="true" aria-label="カメラ映像" title="カメラ映像 (V)" onClick={stage.toggleView}>
          <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M4 7.5h10.5v9H4zM14.5 10.5l5.5-3v9l-5.5-3z"/></svg>
        </button>
        <button type="button" ref={soundButton} aria-pressed="true" aria-label="音声" title="音声 (M)" onClick={() => { sound.unlock(); stage.toggleSound(); }}>
          <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M4 9.5h3.5L12 6v12l-4.5-3.5H4zM15.5 9a4.2 4.2 0 0 1 0 6M18 6.5a7.6 7.6 0 0 1 0 11"/></svg>
        </button>
      </div>
    </div>
  </main>;
}

// The title is drawn into a canvas once, so its brush font has to be there first.
const ready = document.fonts?.load ? document.fonts.load(`400 300px ${TITLE_FONT}`, TITLE_TEXT) : Promise.resolve();
Promise.race([ready, new Promise(resolve => setTimeout(resolve, 3000))])
  .catch(() => {})
  .then(() => createRoot(document.getElementById('root')!).render(<App/>));
