# 빌드와 배포 (맥 없이 GitHub Actions로)

## 구성

| 워크플로 | 언제 | 하는 일 |
|---|---|---|
| `iOS` | main·claude/** 푸시와 PR | 엔진 테스트, 서명 없는 앱 빌드 (시크릿 필요 없음) |
| `TestFlight` | Actions 탭에서 Run workflow, 또는 `v*` 태그 푸시 | 번들 ID 등록, 빌드 번호 결정, match 서명, 빌드, 업로드 |

서명은 다른 앱들과 같은 **fastlane match** 저장소(`sangmin082/ios-certificates`)를 씁니다.
- 기존 배포 인증서를 재사용합니다.
- 이 앱(`com.countcube.game`)의 App Store 프로파일은 첫 실행 때 match가 만들어 저장소에 추가합니다.

## 필요한 시크릿 (이 저장소)

| 이름 | 값 |
|---|---|
| `ASC_KEY_ID` | App Store Connect API 키 ID |
| `ASC_ISSUER_ID` | 발급자 ID |
| `ASC_KEY_P8` | `.p8` 파일 내용 전체 (`-----BEGIN PRIVATE KEY-----`부터) |
| `MATCH_PASSWORD` | match 암호 |
| `MATCH_GIT_BASIC_AUTHORIZATION` | `사용자명:토큰`을 base64로 인코딩한 값(`printf 'sangmin082:토큰' \| base64 -w0`). 토큰은 `ios-certificates`에 쓰기 권한 필요. 줄바꿈 섞인 값·원문·토큰 단독도 Fastfile이 정리해서 받음 |

다른 앱 저장소에 넣은 값과 같습니다.

## 앱마다 하는 일

1. Actions 탭 → **TestFlight → Run workflow**를 누릅니다.
2. 처음 실행하면 번들 ID를 자동으로 등록한 뒤 "App Store Connect에 앱을 만들어 주세요"라며 멈춥니다.
   - 애플이 API로 앱 생성을 막아 두어서, 이 단계만 사람이 해야 합니다.
   - 실행 요약(Summary)에 이름, 번들 ID, SKU가 표로 나오므로 그대로 입력하면 됩니다.
3. 다시 **Run workflow**를 누르면 업로드됩니다.
4. TestFlight 앱에서 설치합니다.

빌드 번호는 TestFlight에 있는 가장 큰 번호 + 1로 자동으로 정해집니다.

## App Store 심사 제출

Actions 탭 → **App Store release → Run workflow**.

- 스토어 문구(한국어·영어), 스크린샷, 카테고리, 연령 등급, 무료 가격과 판매 지역, 빌드 연결, 심사 메모, 인앱결제 심사용 스크린샷을 채웁니다. 여러 번 실행해도 됩니다.
- `submit`을 켜면 심사 제출까지 합니다.
- 문구는 `scripts/release.py`, 스크린샷 장면은 `CountCubeUITests/StoreShotTests.swift`에 있습니다.

애플이 API를 주지 않아 웹에서 해야 하는 것:

1. **앱이 수집하는 개인정보**(App Privacy) 답변과 게시
2. **첫 인앱결제를 버전에 붙이기**: 버전 페이지의 "앱 내 구입 및 구독"에서 `광고 제거`를 고릅니다. 첫 비소모성 상품은 앱 버전과 함께 내야 합니다.
