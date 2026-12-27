# App Store 제출 정보

App Store Connect에 들어가는 값. 글자 수 제한은 괄호 안.

대부분은 손으로 넣지 않는다. Actions › **App Store Connect** 워크플로(`scripts/asc_release.py`)를
`apply`로 돌리면 이 문서의 부제·설명·키워드·프로모션 문구·URL·심사 메모, 카테고리, 연령 등급, 무료 가격,
판매 국가, 빌드 연결을 맞춘다. `inspect`는 지금 상태만 보여 주고, `submit`은 심사에 제출한다.
스크린샷은 Actions › **Store screenshots**에 버전을 적어 돌리면 새로 찍어 올린다.
API로 할 수 없는 **앱 개인정보 보호**만 사람이 한다.

## 앱 정보

| 항목 | 값 |
|---|---|
| 이름 (30) | 프로게이머 키우기 |
| 부제 (30) | PC방에서 월드 챔피언까지 |
| 번들 ID | com.progamerfeed.game |
| 기본 언어 | 한국어 |
| 카테고리 | 게임 › 시뮬레이션, 캐주얼 |
| 콘텐츠 권한 | 서드파티 콘텐츠를 포함하지 않음 |
| 저작권 | 2026 Lipsy Studio |

### 연령 등급

- **광고**: 예 (AdMob)
- **만화 또는 판타지 폭력**: 드물게/경미함 (격투·사격 경기 중계가 만화풍으로 나옴)
- **총기 또는 기타 무기**: 드물게/경미함 (FPS 중계 화면)
- 나머지는 모두 "없음" / "아니요". 도박·랜덤 뽑기·채팅·웹 접속 없음.

## URL

| 항목 | 값 |
|---|---|
| 지원 URL | https://sangmin082.github.io/progamer_feed/ |
| 마케팅 URL (선택) | https://sangmin082.github.io/progamer_feed/ |
| 개인정보 처리방침 URL | https://sangmin082.github.io/progamer_feed/privacy.html |

`docs/`의 HTML을 고쳐 main에 올리면 **Pages** 워크플로가 gh-pages 브랜치로 복사해 위 주소에 반영한다.

## 가격 및 사용 가능 여부

- **무료**, 판매 국가 전체. 인앱 결제 없음.

## 앱 개인정보 보호 (사람이 입력)

앱 자체는 아무것도 수집하지 않고, 수집 주체는 Google 광고 SDK다. Google이 안내하는 표준 신고 항목:

| 데이터 유형 | 용도 | 사용자와 연결 | 추적에 사용 |
|---|---|---|---|
| 식별자 › 기기 ID | 서드파티 광고, 분석 | 예 | 예 |
| 사용 데이터 › 광고 데이터 | 서드파티 광고, 분석 | 예 | 예 |
| 사용 데이터 › 제품 상호 작용 | 서드파티 광고, 분석 | 예 | 아니요 |
| 진단 › 성능 데이터, 충돌 데이터 | 분석 | 아니요 | 아니요 |
| 위치 › 대략적인 위치 | 서드파티 광고 | 예 | 아니요 |

기억 포커에 신고한 것과 같은 내용이다.

## 광고

| 무엇 | 값 | 어디 |
|---|---|---|
| AdMob 앱 ID | ca-app-pub-1063542820867439~7826387537 | `ProGamer/Info.plist`의 `GADApplicationIdentifier` |
| 배너 | ca-app-pub-1063542820867439/3953078362 | `ProGamer/Monetization/MonetizationConfig.swift` |
| 전면 | ca-app-pub-1063542820867439/9013833357 | 같은 파일 |
| 보상형 | ca-app-pub-1063542820867439/2161805340 | 같은 파일 |

- **본인 광고를 누르지 말 것.** TestFlight 빌드에도 실제 광고가 나온다.
- **app-ads.txt**: AdMob은 마케팅 URL의 도메인 루트(`https://sangmin082.github.io/app-ads.txt`)에서 파일을 찾는다.
  다른 앱과 같은 한 줄이면 된다: `google.com, pub-1063542820867439, DIRECT, f08c47fec0942fa0`

## 버전 1.0.0

### 프로모션 텍스트 (170)

```
동네 PC방 대회에서 월드 챔피언십까지! 탭해서 연습하고, 훈련과 장비로 전투력을 올려 리그를 올라가세요. 경기는 종목별 중계 화면으로 펼쳐집니다.
```

### 설명 (4000)

```
무명의 동네 고수를 세계 챔피언으로 키우는 방치형 성장 게임.

탭해서 연습하고 골드를 모으세요. 훈련으로 능력치를 올리고, 장비를 맞추고, 대회에 도전합니다. 앱을 꺼 둔 동안에도 선수는 연습하고 수입이 쌓입니다.

■ 네 가지 종목
5대5 팀 전략, 1대1 실시간 전략, 택티컬 FPS, 대전 격투. 종목마다 중요한 능력치와 수입 방식이 다릅니다. 팀 전략은 연봉이, 실시간 전략은 상금이, FPS는 연습 수입이, 격투는 팬이 더 많이 늘어납니다.

■ 눈으로 보는 경기
경기가 시작되면 종목에 맞는 중계 화면이 펼쳐집니다. 정글과 강이 있는 지도에서 벌어지는 한타, 기지와 부대가 맞붙는 전면전, 1인칭 총격전, 체력 바를 깎아 내는 격투 한 판까지. 직접 그린 그림으로 매 세트가 재생됩니다.

■ PC방에서 월드 챔피언십까지
PC방 대회, 아마추어 리그, 연습생 선발전, 2부 리그, 1부 리그, 플레이오프, 국제 대회, 월드 챔피언십. 여덟 개의 리그를 차례로 올라갑니다. 리그가 오르면 선수의 방도 바뀝니다.

■ 훈련과 장비
피지컬, 전략, 멘탈, 팀워크, 집중력. 다섯 가지 능력치를 훈련으로 올리고 마우스, 의자, 헤드셋, 모니터 같은 장비로 더 끌어올리세요. 연습 강도와 자동 연습을 올리면 골드가 더 빨리 모입니다.

■ 승급마다 고르는 특성
리그를 올라갈 때마다 세 장의 특성 중 하나를 고릅니다. 같은 종목이라도 고르는 특성에 따라 다른 선수가 됩니다.

■ 은퇴와 마스터리
충분히 키웠다면 은퇴하고 새 선수로 다시 시작하세요. 쌓인 명성과 종목 마스터리는 영구히 남아 다음 선수를 더 빠르게 키워 줍니다. 네 종목을 모두 경험하면 올라운더 보너스가 붙습니다.

■ 방송과 스폰서
개인 방송과 스폰서 계약으로 가만히 있어도 골드가 들어옵니다. 팬이 늘수록 수입도 커집니다.

■ 꾸미기
남자·여자 선수를 언제든 바꿀 수 있고, 옷과 머리 색, 헤드셋, 의자, 액세서리를 골드로 사서 꾸밉니다. 산 아이템은 은퇴해도 남습니다.

회원 가입과 결제가 없습니다. 인터넷 없이도 플레이할 수 있고, 광고를 보면 골드 수입 2배 같은 보너스를 받을 수 있습니다.
```

### 키워드 (100)

```
프로게이머,키우기,방치형,육성,e스포츠,게이머,클리커,탭,시뮬레이션,성장,매니저,대회,리그,챔피언,아이들,타이쿤
```

### 앱 심사 정보 › 메모

```
No account, login or demo credentials are needed. A screen recording from a physical iPhone is attached to our reply in App Store Connect.

1. Purpose and audience
"프로게이머 키우기" (Raise a Pro Gamer) is a single-player, offline idle/clicker game. The player raises a fictional esports player from a local PC-cafe tournament to the world championship. It is a casual entertainment game for general audiences who enjoy idle growth games. It is not a business, enterprise or utility app.

2. How to use the main features
- Launch the app, optionally type a nickname, choose male/female and one of four fictional game genres, then tap "선수 생활 시작" (Start career).
- Tap the room picture in the middle to practice and earn gold. Gold also accumulates automatically, including while the app is closed.
- Tabs under the match panel: "훈련" (training: raise five stats), "장비" (gear), "수입" (income upgrades), "꾸미기" (cosmetics bought with in-game gold), "커리어" (career record and retirement).
- Tap "도전!" (Challenge) to play a match. The match is simulated from the player's power and shown as a short animated broadcast. Winning league finals promotes the player and offers a choice of one of three traits.
- After reaching a later league the player can retire in the "커리어" tab and start a new player with permanent bonuses.

3. External services
- Google AdMob (Google Mobile Ads SDK) for banner, interstitial and rewarded ads. This is the only third-party service.
- Apple App Tracking Transparency prompt is shown on first launch for ad personalization. The game works the same if tracking is declined.
- No backend server, no analytics SDK, no authentication service, no payment processor, no AI service. All game data is stored only on the device.

4. Regional differences
None. The app works the same in every region. The interface is in Korean only.

5. Regulated industry / third-party material
Not applicable. All artwork, maps, characters and names were drawn and written by us. The app does not use the names, logos, characters or images of any real game, team, player or tournament.

6. In-App Purchase
None. The app has no In-App Purchase and nothing can be bought with real money. Every item is bought with in-game gold earned by playing. Rewarded ads are optional and give in-game bonuses only (double gold income for a limited time, or doubling the offline reward).

7. Accounts and user-generated content
The app has no account registration, login or account deletion, and no user-generated content, chat or sharing. The nickname is stored only on the device and is never transmitted.
```

## 출시 순서

1. Actions › **TestFlight**로 빌드를 올린다.
2. Actions › **App Store Connect** › `apply` (버전 1.0.0).
3. Actions › **Store screenshots** › 버전 1.0.0을 적어 실행.
4. App Store Connect › 앱 개인정보 보호를 위 표대로 입력하고 게시.
5. Actions › **App Store Connect** › `submit`.
