import GoogleMobileAds
import SwiftUI

/// 광고(AdMob). 배너는 홈과 결과 화면 아래에, 전면 광고는 몇 판마다 한 번 결과 화면을 떠날 때,
/// 보상형 광고는 힌트를 볼 때 나온다. 그 밖에 문제를 푸는 동안에는 광고를 띄우지 않는다.
/// '광고 제거'를 샀으면 아무 광고도 없고 힌트는 그냥 준다.
@MainActor
final class AdManager: NSObject, ObservableObject {
    static let shared = AdManager()

    // 광고 단위 (앱 ID는 Info.plist의 GADApplicationIdentifier).
    // 개발용(Debug) 빌드에서는 실제 광고를 실수로 누르지 않도록 구글의 테스트용 단위를 쓴다
    #if DEBUG
    static let bannerUnitID = "ca-app-pub-3940256099942544/2435281174"
    static let interstitialUnitID = "ca-app-pub-3940256099942544/4411468910"
    static let rewardedUnitID = "ca-app-pub-3940256099942544/1712485313"
    #else
    static let bannerUnitID = "ca-app-pub-1063542820867439/1158794027"
    static let interstitialUnitID = "ca-app-pub-1063542820867439/7941045985"
    static let rewardedUnitID = "ca-app-pub-1063542820867439/7532630689"
    #endif
    /// 이만큼 판이 끝날 때마다 전면 광고를 한 번 보여 준다
    static let gamesPerInterstitial = 3

    /// UI 테스트에서는 광고를 끈다
    private let isUITest = ProcessInfo.processInfo.arguments.contains("-uiTest")
    private var started = false
    private var interstitial: InterstitialAd?
    private var isLoading = false
    private var finishedGames = 0
    private var afterInterstitial: (() -> Void)?
    private var rewarded: RewardedAd?
    private var isLoadingRewarded = false
    private var earnedReward = false
    private var afterRewarded: ((Bool) -> Void)?

    var isEnabled: Bool { !isUITest && !Store.shared.adsRemoved }

    /// 앱을 켤 때 한 번
    func start() {
        guard isEnabled, !started else { return }
        started = true
        MobileAds.shared.start(completionHandler: nil)
        loadInterstitial()
        loadRewarded()
    }

    /// 한 판이 끝났다
    func gameFinished() {
        finishedGames += 1
    }

    /// 때가 됐고 광고가 준비돼 있으면 전면 광고를 보여 준 뒤, 아니면 바로 next를 부른다
    func showInterstitialIfDue(then next: @escaping () -> Void) {
        guard isEnabled, finishedGames >= AdManager.gamesPerInterstitial,
              let interstitial, let root = AdManager.topViewController()
        else {
            next()
            return
        }
        finishedGames = 0
        afterInterstitial = next
        interstitial.fullScreenContentDelegate = self
        interstitial.present(from: root)
    }

    /// 보상형 광고를 보여 주고, 닫히면 끝까지 봤는지를 알려 준다.
    /// 광고가 없는 상황(광고 제거 구매, 아직 못 불러옴)에서는 기다리게 하지 않고 바로 보상을 준다.
    func showRewarded(then done: @escaping (_ earned: Bool) -> Void) {
        guard isEnabled, let rewarded, let root = AdManager.topViewController() else {
            loadRewarded()
            done(true)
            return
        }
        earnedReward = false
        afterRewarded = done
        rewarded.fullScreenContentDelegate = self
        rewarded.present(from: root) { [weak self] in
            Task { @MainActor in self?.earnedReward = true }
        }
    }

    private func loadRewarded() {
        guard isEnabled, rewarded == nil, !isLoadingRewarded else { return }
        isLoadingRewarded = true
        RewardedAd.load(with: AdManager.rewardedUnitID, request: Request()) { [weak self] ad, _ in
            Task { @MainActor in
                self?.isLoadingRewarded = false
                self?.rewarded = ad
            }
        }
    }

    private func loadInterstitial() {
        guard isEnabled, interstitial == nil, !isLoading else { return }
        isLoading = true
        InterstitialAd.load(with: AdManager.interstitialUnitID, request: Request()) { [weak self] ad, _ in
            Task { @MainActor in
                self?.isLoading = false
                self?.interstitial = ad
            }
        }
    }

    /// 전면 광고든 보상형 광고든 닫혔다(또는 띄우지 못했다)
    private func fullScreenAdClosed(failed: Bool) {
        if let done = afterRewarded {
            afterRewarded = nil
            rewarded = nil
            // 띄우지 못한 것은 사용자의 탓이 아니니 보상을 준다
            done(earnedReward || failed)
            loadRewarded()
        } else {
            interstitial = nil
            let next = afterInterstitial
            afterInterstitial = nil
            next?()
            loadInterstitial()
        }
    }

    /// 지금 화면 맨 위의 뷰 컨트롤러
    static func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        var top = scenes.compactMap { $0.keyWindow }.first?.rootViewController
        while let presented = top?.presentedViewController { top = presented }
        return top
    }
}

extension AdManager: FullScreenContentDelegate {
    nonisolated func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        Task { @MainActor in self.fullScreenAdClosed(failed: false) }
    }

    nonisolated func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        Task { @MainActor in self.fullScreenAdClosed(failed: true) }
    }
}

/// 화면 아래의 배너 자리. 광고 제거를 샀거나 UI 테스트 중이면 자리를 차지하지 않는다.
struct BannerSlot: View {
    @ObservedObject private var store = Store.shared

    var body: some View {
        if AdManager.shared.isEnabled, !store.adsRemoved {
            BannerAd()
                .frame(width: 320, height: 50)
                .frame(maxWidth: .infinity)
        }
    }
}

private struct BannerAd: UIViewRepresentable {
    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView(adSize: AdSizeBanner)
        banner.adUnitID = AdManager.bannerUnitID
        banner.rootViewController = AdManager.topViewController()
        banner.load(Request())
        return banner
    }

    func updateUIView(_ banner: BannerView, context: Context) {}
}
