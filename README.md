# 큐브 세기 — iOS

쌓여 있는 큐브가 모두 몇 개인지, 누구보다 먼저 맞히는 게임. SwiftUI로 만든 네이티브 iOS 게임.

- Bundle ID: `com.countcube.game`
- 데이터 수집 없음 · 네트워크 사용 없음 · 한국어/영어

## 게임 규칙

- 문제가 공개되면 큐브의 개수를 세어 숫자판(단말기)으로 입력한다.
- 정답 여부는 바로 알려 준다. **오답이면 20초 동안 답을 낼 수 없다.**
- 20명이 같은 문제를 동시에 풀고, **먼저 맞힌 순서대로 순위**가 정해진다.
- **15명이 정답을 맞히면 게임이 끝난다.** 그때까지 못 맞히면 순위 밖.

규칙에 적혀 있지 않아 이 앱에서 정한 것:

- 함께 푸는 사람은 나를 뺀 19명의 가상 플레이어다. 큐브가 많을수록 오래 걸리고, 넷에 한 번꼴로 오답을 내 20초를 잃는다.
- 큐브는 바닥이나 다른 큐브 위에만 놓인다(떠 있는 큐브·속이 빈 곳 없음).
- 모든 칸의 윗면이 30% 넘게 보이는 문제만 낸다. 그래서 그림만 보고 답이 하나로 정해진다.
- 난이도: 쉬움 3×3(8~16개) · 보통 4×4(20~34개) · 어려움 5×5(38~64개)
- 게임이 끝나면 칸마다 높이를 적은 풀이를 보여 준다.

## 앱 구성

```
CountCube/
  App/      CountCubeApp.swift
  Engine/   Puzzle.swift(큐브 더미·가려짐 판정·문제 만들기) Race.swift(경쟁자·순위·종료 조건)
  Views/    HomeView / GameScreen + GameModel / CubeStackView(등각 투영 그림) / RulesView / Theme / Haptics / Stats
Tests/CountCubeCoreTests/   엔진 단위 테스트 (Package.swift)
CountCubeUITests/           시뮬레이터에서 눌러 보는 테스트 + 스크린샷
scripts/                    strings.py(번역표 → xcstrings) icon.py(아이콘) asc.py(App Store Connect)
```

- **순위전**: 카운트다운 뒤 문제 공개. 화면 위에 정답자 수(○/15)와 딜러의 안내가 나온다. 난이도별 기록(판 수·최고 순위·1위 횟수)
- **연습**: 경쟁자 없이 시간만 잰다. 난이도별 최고 기록

### 문구 고치기

화면 문구는 코드에 한국어로 쓰고, 영어는 `scripts/strings.py`의 표에 둔다.
문구를 바꾸면 `python3 scripts/strings.py`로 xcstrings를 다시 쓴다 (`--check`로 빠진 문구 확인).

## 빌드

로컬(Mac): `CountCube.xcodeproj`를 Xcode 26+로 열고 실행.
엔진 테스트는 Mac 없이도 가능: `swift test` (리눅스 Swift 툴체인 OK).

CI (GitHub Actions):

- `.github/workflows/ios.yml` — push/PR 시 엔진 테스트 + 서명 없이 컴파일 검증
- `.github/workflows/ui-tests.yml` — 시뮬레이터에서 주요 흐름을 눌러 보고 스크린샷을 아티팩트로 남김
- `.github/workflows/testflight.yml` — Actions 탭 Run workflow 또는 `v*` 태그 푸시 시 TestFlight 업로드

시크릿과 첫 배포 절차는 [docs/RELEASE.md](./docs/RELEASE.md) 참고.
