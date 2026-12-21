# 큐브 세기 — iOS

쌓여 있는 큐브가 모두 몇 개인지, 누구보다 먼저 맞히는 게임. SwiftUI로 만든 네이티브 iOS 게임.

- Bundle ID: `com.countcube.game`
- 한국어/영어 · 광고(AdMob)와 '광고 제거' 인앱결제 · 함께 하기는 릴레이 서버 사용

## 게임 규칙

- 문제가 공개되면 큐브의 개수를 세어 숫자판(단말기)으로 입력한다. 정답 여부는 바로 알려 준다.
- **큐브 나라 탐험**: 지도를 따라 아래에서 위로 올라가는 200개 스테이지. 지역 열 곳(초원 마을 → 모래 사막 → 버섯 숲 →
  호숫가 → 얼음 산 → 수정 동굴 → 용암 화산 → 구름 섬 → 별빛 신전 → 큐브 성)을 스무 스테이지씩 지난다.
  처음엔 2×2에 큐브 서너 개라 보자마자 풀리고, 큐브 수가 한 판에 많아야 두 개씩, 아주 천천히 늘어 마지막엔 6×6에 75개쯤이 된다.
  스테이지를 깨면 다음 스테이지가 열린다. 별 셋은 틀리지 않고 힌트 없이 기준 시간(2.5초 + 큐브당 0.4초) 안,
  별 둘은 한 번까지 틀리고 기준의 두 배 안, 나머지는 별 하나. 문제는 스테이지마다 정해져 있어 누구나 같다.
- **혼자 하기**: 맞힐 때까지 걸린 시간을 잰다. 난이도별 최고 기록이 남는다.
- **함께 하기**: 방코드로 만난 두 사람에게 같은 문제가 동시에 공개되고, **먼저 맞힌 사람이 이긴다.**
- 틀려도 바로 다시 답을 낼 수 있다(오답 잠금 없음).

이 앱에서 정한 것:

- 큐브는 바닥이나 다른 큐브 위에만 놓인다(떠 있는 큐브·속이 빈 곳 없음).
- 모든 칸의 윗면이 30% 넘게 보이는 문제만 낸다. 그래서 그림만 보고 답이 하나로 정해진다.
- 난이도: 쉬움 3×3(8~16개) · 보통 4×4(20~34개) · 어려움 5×5(38~64개)
- 난이도는 혼자 하기와 함께 하기에서 따로 고른다. 함께 하기는 방장(방을 만든 사람)의 난이도를 따른다.
- 게임이 끝나면 칸마다 높이를 적은 풀이를 보여 준다.

## 앱 구성

```
CountCube/
  App/      CountCubeApp.swift
  Engine/   Puzzle.swift(큐브 더미·가려짐 판정·문제 만들기) Match.swift(규칙 상수·대결 승패·받은 문제 검증)
            Stage.swift(탐험 스테이지·지역·별·진행)
  Online/   RoomClient(WebSocket 클라이언트) OnlineConfig(서버 주소·게임 이름)
  Views/    HomeView / TutorialView / GameScreen + GameModel / OnlineScreen / CubeStackView(등각 투영 그림)
            / StageMapView(탐험 지도) / StageStore(탐험 진행 저장, 지역 빛깔)
            / Keypad / Theme / Haptics / Stats / AdManager(광고) / Store(광고 제거 결제)
Tests/CountCubeCoreTests/   엔진 단위 테스트 (Package.swift)
CountCubeUITests/           시뮬레이터에서 눌러 보는 테스트 + 스크린샷
scripts/                    strings.py(번역표 → xcstrings) icon.py(아이콘) asc.py(App Store Connect) tester.py(내부 테스터) iap.py(인앱결제)
```

- **튜토리얼**: 가려진 큐브 → 칸마다 높이 읽기 → 직접 세어 보기 → 게임 방법, 네 장. 처음 켜면 자동으로 뜬다

### 함께 하기 서버

리버스 체스의 릴레이 서버(`sangmin082/reverse_chess`의 `server/`, Render 배포
`wss://reverse-chess-server.onrender.com`)를 함께 쓴다. 서버는 내용을 해석하지 않고 전달만 하며,
**한 방에 두 명**만 들어간다(세 명 이상이 하려면 서버를 고쳐야 한다).

오가는 메시지(모두 `move`에 담는다):

1. 방장 → `{"start":{"level":"easy","size":3,"heights":[…],"lock":false}}` 문제.
   (`lock`은 예전 버전과 맞추려고 남긴 값으로 늘 false)
   받은 쪽은 그림만으로 답이 정해지는 문제인지 확인하고 바로 공개한다(방장은 보내는 즉시 공개)
2. 오답을 내면 → `{"wrong":지금까지의 오답 수}`
3. 정답을 맞히면 → `{"done":걸린 시간(초)}`. 받은 쪽은 그 판이 끝난다.
   거의 동시에 맞혀 서로의 `done`이 엇갈리면 걸린 시간이 짧은 쪽이, 똑같으면 방장이 이긴다
4. 한 판 더 → `{"rematch":true}`. 둘 다 보내면 방장이 새 문제를 낸다

시간은 각자 자기 화면에 문제가 공개된 때부터 재므로 전송 지연이 승패를 바꾸지 않는다.

### 광고와 광고 제거

- 광고는 AdMob(`Views/AdManager.swift`). 배너는 홈과 결과 화면 아래, 전면 광고는 세 판이 끝날 때마다 한 번
  결과 화면을 떠날 때(혼자 하기의 '한 판 더', '홈으로') 나온다. 그 밖에 문제를 푸는 동안에는 광고가 없다.
- **힌트**(혼자 하기, 한 판에 한 번): 보상형 광고를 끝까지 보면 뒤쪽 절반 칸의 높이를 적어 준다. 광고를 보는 동안
  시계는 멈춘다. 힌트를 쓴 판은 최고 기록에 넣지 않는다. 광고 제거를 샀거나 광고를 못 불러왔으면 그냥 준다.
- AdMob 앱 ID는 `Info.plist`의 `GADApplicationIdentifier`, 광고 단위(배너·전면·보상형)는 `AdManager`에 있다.
  Debug 빌드는 구글의 테스트용 단위를, Release(TestFlight·App Store) 빌드는 실제 단위를 쓴다.
  **TestFlight 빌드에는 실제 광고가 나오므로 직접 누르지 않는다**(무효 클릭으로 계정이 정지될 수 있다).
  AdMob의 '테스트 기기'에 내 기기를 등록해 두면 안전하다.
- '광고 제거'는 StoreKit 2의 비소모성 상품 `com.countcube.game.removeads`(`Views/Store.swift`).
  사면 배너와 전면 광고가 모두 사라지고, '구매 복원'으로 다른 기기에서도 되살릴 수 있다.
- App Store Connect의 상품은 Actions 탭의 **In-app purchase** 워크플로(`scripts/iap.py`)로 만든다(가격은 한국 기준).
  심사용 스크린샷은 심사에 낼 때 App Store Connect에서 직접 넣는다.
- UI 테스트(`-uiTest`)에서는 광고를 끈다.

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
- `.github/workflows/testers.yml` — TestFlight 내부 테스터 그룹을 만들고 계정 소유자를 넣음

시크릿과 첫 배포 절차는 [docs/RELEASE.md](./docs/RELEASE.md) 참고.
