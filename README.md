# 영역

손 모양을 반 초 유지하면 입자가 "領域展開"를 쓰고, 손끝에서 구가 퍼지며 화면 전체가 영역으로 바뀌는 웹캠 인터랙티브 아트입니다. [눈결](https://github.com/2lazzzy/nungyeol)의 입자 엔진을 바탕으로 만든 주술회전 팬 작업입니다.

- 사이트: https://jujutsukaisen.2lazzzy.com

| 손 모양 (엄지는 상관없음) | 키 | 영역 |
|---|---|---|
| 검지, 중지 | 1 | 무량공처 無量空処 |
| 검지, 새끼 | 2 | 복마어주자 伏魔御廚子 |
| 새끼 | 3 | 감합암예정 嵌合暗翳庭 |
| 검지, 중지, 약지 | 4 | 자폐원돈과 自閉円頓裹 |
| 중지, 약지, 새끼 | 5 | 진안상애 真贋相愛 |
| 주먹 | Esc | 해제 |

| 무량공처 | 복마어주자 | 감합암예정 |
|---|---|---|
| ![무량공처](docs/void.jpg) | ![복마어주자](docs/shrine.jpg) | ![감합암예정](docs/garden.jpg) |

| 자폐원돈과 | 진안상애 |
|---|---|
| ![자폐원돈과](docs/perfection.jpg) | ![진안상애](docs/love.jpg) |

- 검지를 움직이면 입자가 손끝을 따라오고, 손바닥을 펼치면 고리로 모입니다.
- 영역 안에서 손을 움직이면 시점이 따라 움직여 가까운 것과 먼 것이 어긋나 보입니다(2.5D).
- 영역 안에서 손가락을 움직이면 입자가 흩어졌다 돌아옵니다. 복마어주자에서는 참격이 손을 따라다닙니다.
- 카메라 없이도 숫자키나 길게 누르기로 펼칠 수 있습니다. `V`는 카메라 화면, `M`은 소리를 켜고 끕니다.

## 만든 방법

- 손 추적: MediaPipe Hand Landmarker (`public/hand_landmarker.task`, `src/hand.ts`)
- 입자 36만 개(휴대폰 16만 개): WebGL 2, GLSL 셰이더로 매 프레임 위치와 속도 계산 (`src/field.glsl`, `src/simulation.ts`)
- 영역 그림: 영역마다 좌표 생성기와 셰이더 조각 세 개 (`src/domains`, 규약은 `src/domains/README.md`)
- 2.5D: 손을 따라 움직이는 시점, 깊이에 따른 원근과 초점 흐림
- 화면: React, TypeScript, Three.js, React Three Fiber
- 소리: 화면 전환 효과음은 없고(코드는 `src/sound.ts`에 남아 있음), 영역전개 외침은 차현 님의 성대모사 쇼츠(youtube.com/shorts/zfnHbTu0_x8)에서 허락을 받고 잘라 쓴 음성이고, 쇼츠에 없는 진안상애만 ElevenLabs로 만든 음성 (`public/voice`, `tools/chants.mjs`)

## 실행

```bash
pnpm install
pnpm dev
```

http://127.0.0.1:8139 을 열고 화면을 눌러 카메라를 허용하세요. 영상은 브라우저 안에서만 처리되고 어디에도 보내지 않습니다.

```bash
pnpm test
pnpm build
npx wrangler deploy   # jujutsukaisen.2lazzzy.com (Cloudflare Workers)
```

## 저작권

코드는 MIT 라이선스입니다. 영역의 이름과 설정은 아쿠타미 게게의 만화 "주술회전"과 그 애니메이션의 것이고, 이 프로젝트는 공식과 관련이 없는 비영리 팬 작업입니다. `public/portraits/`의 인물 이미지 다섯 장은 애니메이션 장면 캡처이고 권리는 원작자와 제작위원회에 있습니다. 그 밖에 원작의 그림, 영상, 음원과 성우 음성은 들어 있지 않습니다. 외침 음성 넷은 차현 님(@차현입니다)의 성대모사이고 허락을 받아 썼습니다.
