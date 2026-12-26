import Foundation

/// 광고 설정.
///
/// 광고 ID는 AdMob에 등록한 이 앱(com.progamerfeed.game)의 실제 값이다 (앱 ID는 `ProGamer/Info.plist`의
/// `GADApplicationIdentifier`). 실제 광고를 직접 누르면 계정이 정지될 수 있으니, 개발·테스트할 때는
/// AdMob 콘솔에서 본인 기기를 테스트 기기로 등록하거나 아래 값을 Google 테스트 ID로 잠시 바꿀 것:
///   보상형 ca-app-pub-3940256099942544/1712485313 · 전면 …/4411468910 · 배너 …/2934735716
enum MonetizationConfig {
    /// 보상형: "광고 보고 10분간 골드 2배", "방치 보상 2배"
    static let rewardedAdUnitID = "ca-app-pub-1063542820867439/2161805340"
    /// 전면: 경기가 끝난 뒤, 몇 경기에 한 번
    static let interstitialAdUnitID = "ca-app-pub-1063542820867439/9013833357"
    /// 배너: 메인 화면 맨 아래
    static let bannerAdUnitID = "ca-app-pub-1063542820867439/3953078362"

    /// 전면 광고 빈도: 이만큼 경기를 치른 뒤에만
    static let matchesPerInterstitial = 6
    /// 전면 광고 최소 간격 (초). 보상형 광고를 본 직후에도 이만큼은 띄우지 않는다.
    static let minSecondsBetweenAds: TimeInterval = 180
}
