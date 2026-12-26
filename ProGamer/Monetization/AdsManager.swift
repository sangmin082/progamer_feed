import Foundation
import Observation
import SwiftUI
import UIKit
#if canImport(AppTrackingTransparency)
import AppTrackingTransparency
#endif
#if canImport(GoogleMobileAds)
import GoogleMobileAds
#endif

/// 광고 관리 (AdMob).
/// - 보상형: 사용자가 직접 고를 때만 (골드 2배 부스트, 방치 보상 2배).
/// - 배너: 메인 화면 맨 아래.
/// - 전면: 경기 결과가 나온 뒤에만, 여러 경기에 한 번. 경기·팝업·특성 선택 도중이나
///   골드 2배 부스트가 켜져 있는 동안에는 띄우지 않는다.
@Observable
@MainActor
final class AdsManager: NSObject {
    /// UI 테스트·스크린샷에서는 광고 SDK와 추적 허용 팝업을 쓰지 않고, 보상은 광고 없이 바로 준다.
    let isTesting: Bool

    /// 광고 SDK가 시작되었는지 (배너를 올려도 되는 시점)
    private(set) var isStarted = false
    /// 보상형 광고를 바로 보여 줄 수 있는지
    private(set) var rewardedReady: Bool

    @ObservationIgnored private var rewardedCompletion: ((Bool) -> Void)?
    @ObservationIgnored private var rewardEarned = false
    @ObservationIgnored private var retryScheduled = false
    @ObservationIgnored private var interstitialRetryScheduled = false
    @ObservationIgnored private var matchesSinceLastAd = 0
    /// 마지막으로 전체 화면 광고(전면·보상형)를 본 시각. 앱을 켠 직후에도 바로 띄우지 않는다.
    @ObservationIgnored private var lastAdShownAt = Date()

    #if canImport(GoogleMobileAds)
    @ObservationIgnored private var rewarded: RewardedAd?
    @ObservationIgnored private var interstitial: InterstitialAd?
    #endif

    override init() {
        let defaults = UserDefaults.standard
        isTesting = defaults.bool(forKey: "uiTestFresh") || defaults.object(forKey: "uiTestStage") != nil
        rewardedReady = isTesting
        super.init()
    }

    var showsBanner: Bool { !isTesting && isStarted }

    /// 앱이 화면에 올라온 뒤 1회 — 추적 허용(ATT)을 묻고 광고 SDK를 시작한다.
    func startAfterTrackingPrompt() {
        guard !isTesting, !isStarted else { return }
        #if canImport(AppTrackingTransparency)
        ATTrackingManager.requestTrackingAuthorization { [weak self] _ in
            // 허용/거부와 무관하게 SDK는 시작한다 (거부하면 맞춤형이 아닌 광고)
            Task { @MainActor in self?.startSDK() }
        }
        #else
        startSDK()
        #endif
    }

    private func startSDK() {
        guard !isStarted else { return }
        #if canImport(GoogleMobileAds)
        MobileAds.shared.start(completionHandler: nil)
        isStarted = true
        loadRewarded()
        loadInterstitial()
        #endif
    }

    // MARK: 전면

    /// 경기가 끝날 때마다 호출 (빈도 계산용)
    func matchDidEnd() {
        matchesSinceLastAd += 1
    }

    /// 경기 결과를 본 뒤 호출 — 빈도 조건을 만족하면 전면 광고를 띄운다.
    func maybeShowInterstitial() {
        guard !isTesting, isStarted else { return }
        guard matchesSinceLastAd >= MonetizationConfig.matchesPerInterstitial else { return }
        guard Date().timeIntervalSince(lastAdShownAt) >= MonetizationConfig.minSecondsBetweenAds else { return }
        #if canImport(GoogleMobileAds)
        guard let ad = interstitial, let viewController = Self.topViewController() else {
            loadInterstitial()
            return
        }
        matchesSinceLastAd = 0
        lastAdShownAt = Date()
        interstitial = nil
        ad.present(from: viewController)
        #endif
    }

    // MARK: 보상형

    /// 보상형 광고 표시 — 끝까지 봐서 보상을 얻으면 completion(true), 중간에 닫거나 실패하면 false
    func showRewarded(completion: @escaping (Bool) -> Void) {
        if isTesting {
            completion(true)
            return
        }
        #if canImport(GoogleMobileAds)
        guard let ad = rewarded, let viewController = Self.topViewController() else {
            completion(false)
            loadRewarded()
            return
        }
        rewarded = nil
        rewardedReady = false
        rewardedCompletion = completion
        rewardEarned = false
        // 보상형을 본 직후에는 전면을 띄우지 않는다
        lastAdShownAt = Date()
        matchesSinceLastAd = 0
        ad.present(from: viewController) { [weak self] in
            Task { @MainActor in self?.rewardEarned = true }
        }
        #else
        completion(false)
        #endif
    }

    #if canImport(GoogleMobileAds)
    private func loadRewarded() {
        guard rewarded == nil else { return }
        RewardedAd.load(with: MonetizationConfig.rewardedAdUnitID, request: Request()) { [weak self] ad, _ in
            Task { @MainActor in
                guard let self else { return }
                if let ad {
                    ad.fullScreenContentDelegate = self
                    self.rewarded = ad
                    self.rewardedReady = true
                } else {
                    // 로드 실패(광고 재고 없음 등) — 잠시 후 재시도
                    self.scheduleRetry()
                }
            }
        }
    }

    private func loadInterstitial() {
        guard interstitial == nil else { return }
        InterstitialAd.load(with: MonetizationConfig.interstitialAdUnitID, request: Request()) { [weak self] ad, _ in
            Task { @MainActor in
                guard let self else { return }
                if let ad {
                    ad.fullScreenContentDelegate = self
                    self.interstitial = ad
                } else {
                    guard !self.interstitialRetryScheduled else { return }
                    self.interstitialRetryScheduled = true
                    Task { [weak self] in
                        try? await Task.sleep(for: .seconds(30))
                        guard let self else { return }
                        self.interstitialRetryScheduled = false
                        self.loadInterstitial()
                    }
                }
            }
        }
    }

    private func scheduleRetry() {
        guard !retryScheduled else { return }
        retryScheduled = true
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(30))
            guard let self else { return }
            self.retryScheduled = false
            self.loadRewarded()
        }
    }

    private func finishRewarded(earned: Bool) {
        let completion = rewardedCompletion
        rewardedCompletion = nil
        completion?(earned)
        loadRewarded()
    }
    #endif

    static func topViewController() -> UIViewController? {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
        guard let root = scene?.keyWindow?.rootViewController else { return nil }
        var top = root
        while let presented = top.presentedViewController {
            top = presented
        }
        return top
    }
}

#if canImport(GoogleMobileAds)
extension AdsManager: FullScreenContentDelegate {
    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        if ad is RewardedAd {
            finishRewarded(earned: rewardEarned)
        } else {
            loadInterstitial() // 다음 광고 미리 로드
        }
    }

    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        if ad is RewardedAd {
            finishRewarded(earned: false)
        } else {
            loadInterstitial()
        }
    }
}

/// 320×50 배너
struct BannerAdView: UIViewRepresentable {
    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView(adSize: AdSizeBanner)
        banner.adUnitID = MonetizationConfig.bannerAdUnitID
        banner.rootViewController = AdsManager.topViewController()
        banner.load(Request())
        return banner
    }

    func updateUIView(_ uiView: BannerView, context: Context) {}
}
#endif

/// 메인 화면 맨 아래의 배너 자리. 광고를 쓸 수 없으면 아무것도 차지하지 않는다.
struct BannerSlot: View {
    @Environment(AdsManager.self) private var ads

    var body: some View {
        #if canImport(GoogleMobileAds)
        if ads.showsBanner {
            BannerAdView()
                .frame(width: 320, height: 50)
                .frame(maxWidth: .infinity)
                .padding(.top, 2)
        }
        #endif
    }
}
