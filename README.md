# 프로게이머 키우기

동네 PC방 대회에서 시작해 월드 챔피언십까지 올라가는 방치형 성장 게임 (SwiftUI, iOS 17+).

## 게임 방법

1. **종목 선택** — 5대5 팀 전략 / 1대1 실시간 전략 / 택티컬 FPS / 대전 격투. 모두 가상의 종목이고, 종목마다 중요한 능력치와 수입 보너스가 다릅니다.
2. **연습하기** — 선수 방을 탭할 때마다 골드를 법니다. `연습 강도`를 올리면 탭 한 번의 수입이 늘고, `자동 연습`을 사면 손을 떼도 초당 최대 4번 알아서 탭합니다. 팀에 들어가면 연봉이, 개인 방송을 켜면 방송 수입이 초당 자동으로 들어옵니다(앱을 꺼 둬도 최대 8시간).
3. **훈련·장비** — 골드로 피지컬·전략·멘탈·팀워크·집중력을 올립니다. 능력치 × 종목 비중이 전투력입니다.
4. **경기** — 전투력으로 상대와 2선승(결승은 3선승) 경기를 치릅니다. 이기면 상금과 팬을 얻고 다음 상대로 넘어갑니다. `자동`을 켜면 승률 40% 이상일 때 알아서 경기합니다.
5. **승급** — 리그마다 6경기. PC방 대회 → 아마추어 리그 → 연습생 선발전 → 2부 리그 → 1부 리그 → 플레이오프 → 국제 대회 → 월드 챔피언십.
6. **은퇴** — 아마추어 리그를 우승한 뒤부터 은퇴할 수 있습니다. 성적만큼 명성을 얻고, 새 선수는 명성만큼 수입과 전투력에 보너스를 받습니다.

## 구조

| 경로 | 내용 |
|---|---|
| `ProGamer/Engine` | 게임 규칙 전부 (UI·시계 무의존 순수 Swift). `Balance.swift`에 성장 곡선 수치가 모여 있습니다 |
| `ProGamer/Views`, `ProGamer/App` | SwiftUI 화면과 `GameModel`(시계, 저장, 경기 재생) |
| `ProGamer/Assets.xcassets/Art` | 직접 그린 캐릭터·방 배경·아이콘 (PNG). 원본은 `design/`의 SVG 코드이고 `node design/export.js ProGamer/Assets.xcassets/Art`로 다시 뽑습니다 |
| `ProGamer/Fonts` | Black Han Sans, Do Hyeon (SIL OFL 1.1, 라이선스 동봉) |
| `ProGamerUITests` | 시뮬레이터에서 주요 화면을 눌러 보며 스크린샷을 남기는 테스트 |
| `Tests/ProGamerCoreTests` | 엔진 테스트와, 봇이 직접 플레이해 성장 속도를 확인하는 시뮬레이션 |
| `.github/workflows` | `iOS`(테스트 + 서명 없는 빌드), `UI tests`(스크린샷), `TestFlight`(업로드) |

## 개발

```sh
swift test   # 엔진 테스트 — 맥 없이 리눅스에서도 실행됩니다
```

앱 빌드와 TestFlight 배포는 GitHub Actions로 합니다. [docs/RELEASE.md](docs/RELEASE.md) 참고.

## 광고 (AdMob)

- **보상형**: 수입 탭의 `골드 2배 부스트`(광고 한 편에 10분, 최대 30분까지 쌓임 — 연봉·방송·탭·상금 모두 2배)와
  다시 접속했을 때 방치 보상 팝업의 `광고 보고 2배 받기`. 둘 다 사용자가 직접 누를 때만 나온다.
- **배너**: 메인 화면 맨 아래 320×50.
- 경기나 연습을 끊는 전면 광고는 없다.
- 코드: `ProGamer/Monetization/`(`AdsManager.swift`, `MonetizationConfig.swift`), SDK는 Swift 패키지 `GoogleMobileAds`.
- **지금은 Google 테스트 ID**라 "Test Ad"만 나오고 수익이 없다. AdMob 콘솔에 앱을 등록한 뒤
  `MonetizationConfig.swift`의 광고 단위 ID 2개와 `ProGamer/Info.plist`의 `GADApplicationIdentifier`를 실제 값으로 바꾼다.
- 스토어에 낼 때는 App Store Connect의 **앱 개인정보 보호**에서 광고(기기 ID·광고 데이터) 항목을 직접 신고해야 한다.
- UI 테스트(`-uiTestFresh`, `-uiTestStage`)에서는 광고 SDK와 추적 허용 팝업을 쓰지 않고 보상을 바로 준다.
