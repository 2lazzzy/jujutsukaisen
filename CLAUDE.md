# 영역 (yeongyeok)

눈결(`../nungyeol`)의 입자 엔진으로 만든 주술회전 영역전개 팬 작업. 손 모양을 인식해 영역을 펼친다.

## 기술 스택

`~/.claude/stack.md`와 다른 점: 눈결을 포크한 WebGL 실험이라 Vite SPA + React Three Fiber, 테스트는 `node:test`를 그대로 쓴다. TanStack Start, Vitest, Tailwind는 쓰지 않는다. 패키지 매니저만 pnpm으로 맞췄다.

## 구조

- `src/input.ts`: 영역 상태 기계(`domainController`)와 대기 화면 시연(`preview`). figure 0은 없음, 1은 제목, 2~4가 영역.
- `src/hand.ts`: 손 추적과 손 모양(sign 1~3) 판정. 엄지는 판정에 쓰지 않는다.
- `src/domains/*.ts`: 영역마다 입자 목표 좌표 생성. 재질 번호(w)의 뜻은 파일 머리 주석에 있다.
- `src/field.glsl`: 입자 이동. 영역별 움직임은 재질 번호로 갈린다.
- `src/energy.vert.glsl`: 재질 번호별 색과 밝기(`pigment`).
- `src/backdrop.frag.glsl`: 배경, 퍼지는 구, 카메라 화면.

영역을 더하려면 `domains`에 좌표 생성기를 만들고 `Swarm.tsx`의 figures, 세 셰이더의 분기, `main.tsx`의 `DOMAINS`, `input.ts`의 `DOMAIN_COUNT`를 같이 고친다.

## 규칙

- 원작의 그림, 영상, 음원 파일은 넣지 않는다. 그림은 코드로 그리고 소리는 합성한다.
- GLSL 변수 이름에 예약어(`flat`, `sample`, `input`, `output`, `filter`)를 쓰지 않는다.
- 확인: `pnpm test`, `pnpm build`, 그리고 브라우저에서 숫자키 1, 2, 3으로 영역을 펼쳐 본다. 카메라 없는 환경에서는 `?mockcam`으로 카메라 배경을 확인한다.
