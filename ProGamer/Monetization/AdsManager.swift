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
/// 경기나 연습을 끊고 끼어드는 전면 광고는 쓰지 않는다.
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

    #if canImport(GoogleMobileAds)
    @ObservationIgnored private var rewarded: RewardedAd?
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
        #endif
    }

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
        finishRewarded(earned: rewardEarned)
    }

    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        finishRewarded(earned: false)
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
