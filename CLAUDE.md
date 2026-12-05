# 영역 (yeongyeok)

눈결(`../nungyeol`)의 입자 엔진으로 만든 주술회전 영역전개 팬 작업. 손 모양을 인식해 영역을 펼친다.

## 기술 스택

`~/.claude/stack.md`와 다른 점: 눈결을 포크한 WebGL 실험이라 Vite SPA + React Three Fiber, 테스트는 `node:test`를 그대로 쓴다. TanStack Start, Vitest, Tailwind는 쓰지 않는다. 패키지 매니저만 pnpm으로 맞췄다.

## 구조

- `src/input.ts`: 영역 상태 기계(`domainController`)와 대기 화면 시연(`preview`). figure 0은 없음, 1은 제목, 2부터가 영역.
- `src/hand.ts`: 손 추적과 손 모양 판정(`SIGNS`). 엄지는 판정에 쓰지 않는다.
- `src/domains/`: 영역 하나가 파일 네 개(`<key>.ts`, `.field.glsl`, `.look.glsl`, `.sky.glsl`). 규약은 `src/domains/README.md`, 목록은 `index.ts`.
- `src/field.glsl`, `src/energy.vert.glsl`, `src/backdrop.frag.glsl`: 엔진 셰이더. `// #domains` 자리에 영역 조각이 붙는다(`src/shaders.ts`).
- `src/Swarm.tsx`: 시뮬레이션과 그리기, 손을 따라 움직이는 시점(`uCamera`), 영역 좌표를 처음 쓸 때 생성.
- `tools/shot.mjs`: 창을 띄우지 않고 캡처. 영역을 고치면 이걸로 찍어서 직접 본다.

영역을 더하려면 `domains`에 파일 네 개를 만들고 `index.ts`의 `DOMAINS`, `hand.ts`의 `SIGNS`, `input.ts`의 `DOMAIN_COUNT`, 세 엔진 셰이더의 분기를 같이 고친다.

## 규칙

- 원작의 그림, 영상, 음원, 성우 음성은 넣지 않는다. 참고 이미지는 구도와 느낌만 보고 코드로 그리며, 효과음은 합성한다. 예외: `public/portraits/<key>.jpg`는 영역 주인의 애니 장면 캡처로, 사용자 요청(2026-12-05)에 따라 「領域展開」 제목이 써지는 동안만 흐리게(`.portrait`, screen 0.42) 깐다. 얼굴 가로 위치는 `DOMAINS`의 `face`.
- 영역전개 외침 `public/voice/<key>.mp3`: void, shrine, garden, perfection은 차현 님 성대모사 쇼츠(zfnHbTu0_x8)에서 사용자가 허락받아 잘라 쓴 것(2026-11-22), love(유타)만 `tools/chants.mjs`(ElevenLabs eleven_v3, 쓰는 만큼 요금)로 만든 것이다. 원작 애니 클립의 성우 음성은 쓰지 않는다. 쇼츠 음성은 Demucs(htdemucs_ft, `--two-stems vocals`)로 배경음을 걷어 내고 `afftdn`, `agate`로 남은 잡음을 줄인 뒤 잘랐다(void 0.9~4.95초, shrine 11.2~14.6, garden 21.25~24.75, 「布瑠部由良由良」는 사용자 요청으로 뺌, perfection 24.75~29.05). 키는 `../lazy-publish/lazypublish/.env`의 `ELEVENLABS_API_KEY`를 환경변수로만 넘긴다. 영역 이름은 가나로 써야 바르게 읽고, 고른 뒤 Whisper로 받아써서 발음을 확인한다.
- GLSL 전역 이름은 영역 키로 시작하고, 예약어(`flat`, `sample`, `input`, `output`, `filter`)를 이름으로 쓰지 않는다.
- `src` 안의 TypeScript 가운데 테스트가 불러오는 파일(`domains/*.ts`, `seeds.ts`, `input.ts`, `hand.ts`)은 상대 경로에 `.ts`를 붙인다. Node가 확장자 없이는 못 찾는다.
- 확인: `pnpm test`, `pnpm build`, `node tools/shot.mjs --cast <번호> --at 6.5 --out <파일>`로 찍어서 본다. 시점 차이는 `--cam -0.6,0`과 `--cam 0.6,0.15`, 휴대폰은 `--size 420x860`, 카메라 배경은 `--query mockcam`.
