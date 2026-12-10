import GoogleMobileAds
import SwiftUI

/// 광고(AdMob). 배너는 홈과 결과 화면 아래에, 전면 광고는 몇 판마다 한 번 결과 화면을 떠날 때 나온다.
/// 문제를 푸는 동안에는 어떤 광고도 띄우지 않는다. '광고 제거'를 샀으면 아무것도 하지 않는다.
@MainActor
final class AdManager: NSObject, ObservableObject {
    static let shared = AdManager()

    // 구글의 테스트용 광고 단위. 실제 ID로 바꿀 때 Info.plist의 GADApplicationIdentifier도 함께 바꾼다
    static let bannerUnitID = "ca-app-pub-3940256099942544/2435281174"
    static let interstitialUnitID = "ca-app-pub-3940256099942544/4411468910"
    /// 이만큼 판이 끝날 때마다 전면 광고를 한 번 보여 준다
    static let gamesPerInterstitial = 3

    /// UI 테스트에서는 광고를 끈다
    private let isUITest = ProcessInfo.processInfo.arguments.contains("-uiTest")
    private var started = false
    private var interstitial: InterstitialAd?
    private var isLoading = false
    private var finishedGames = 0
    private var afterInterstitial: (() -> Void)?

    var isEnabled: Bool { !isUITest && !Store.shared.adsRemoved }

    /// 앱을 켤 때 한 번
    func start() {
        guard isEnabled, !started else { return }
        started = true
        MobileAds.shared.start(completionHandler: nil)
        loadInterstitial()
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

    private func interstitialClosed() {
        interstitial = nil
        let next = afterInterstitial
        afterInterstitial = nil
        next?()
        loadInterstitial()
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
        Task { @MainActor in self.interstitialClosed() }
    }

    nonisolated func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        Task { @MainActor in self.interstitialClosed() }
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
