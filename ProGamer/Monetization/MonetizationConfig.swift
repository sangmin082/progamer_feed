import Foundation

/// 광고 설정.
///
/// 지금 값은 **Google이 공개한 테스트 ID**라서 "Test Ad"만 나오고 수익이 없다.
/// AdMob 콘솔에 이 앱(com.progamerfeed.game)을 등록한 뒤 아래 광고 단위 ID 세 개와
/// `ProGamer/Info.plist`의 `GADApplicationIdentifier`(앱 ID)를 실제 값으로 바꿀 것.
/// 실제 광고를 직접 누르면 계정이 정지될 수 있으니 본인 기기는 AdMob에서 테스트 기기로 등록한다.
enum MonetizationConfig {
    /// 보상형: "광고 보고 10분간 골드 2배", "방치 보상 2배"
    static let rewardedAdUnitID = "ca-app-pub-3940256099942544/1712485313"
    /// 전면: 경기가 끝난 뒤, 몇 경기에 한 번
    static let interstitialAdUnitID = "ca-app-pub-3940256099942544/4411468910"
    /// 배너: 메인 화면 맨 아래
    static let bannerAdUnitID = "ca-app-pub-3940256099942544/2934735716"

    /// 전면 광고 빈도: 이만큼 경기를 치른 뒤에만
    static let matchesPerInterstitial = 6
    /// 전면 광고 최소 간격 (초). 보상형 광고를 본 직후에도 이만큼은 띄우지 않는다.
    static let minSecondsBetweenAds: TimeInterval = 180
}
