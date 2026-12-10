import StoreKit

/// '광고 제거' 인앱결제 (한 번 사면 계속 유지되는 비소모성 상품)
@MainActor
final class Store: ObservableObject {
    static let shared = Store()
    static let removeAdsID = "com.countcube.game.removeads"
    private static let cacheKey = "adsRemoved"

    /// 광고 제거를 샀는가. 앱을 켤 때는 지난번 값을 먼저 쓰고 곧 영수증으로 다시 확인한다
    @Published private(set) var adsRemoved = UserDefaults.standard.bool(forKey: Store.cacheKey)
    @Published private(set) var product: Product?
    @Published private(set) var isBusy = false
    /// 결제나 복원이 실패해 알려야 한다
    @Published var showsFailure = false

    private var updates: Task<Void, Never>?

    private init() {
        // 다른 기기에서 샀거나 환불된 경우처럼 앱 밖에서 바뀌는 것을 듣는다
        updates = Task { [weak self] in
            for await result in Transaction.updates {
                if case .verified(let transaction) = result { await transaction.finish() }
                await self?.refresh()
            }
        }
        Task {
            await refresh()
            await loadProduct()
        }
    }

    private func loadProduct() async {
        if product == nil {
            product = try? await Product.products(for: [Store.removeAdsID]).first
        }
    }

    /// 지금 가진 구매 내역으로 광고 제거 여부를 다시 정한다
    func refresh() async {
        var owned = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.productID == Store.removeAdsID, transaction.revocationDate == nil {
                owned = true
            }
        }
        adsRemoved = owned
        UserDefaults.standard.set(owned, forKey: Store.cacheKey)
    }

    func purchase() async {
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        await loadProduct()
        guard let product else {
            showsFailure = true
            return
        }
        do {
            switch try await product.purchase() {
            case .success(let result):
                if case .verified(let transaction) = result {
                    await transaction.finish()
                    await refresh()
                } else {
                    showsFailure = true
                }
            case .userCancelled, .pending:
                break
            @unknown default:
                break
            }
        } catch {
            showsFailure = true
        }
    }

    /// 전에 산 것을 되살린다 (기기를 바꿨거나 앱을 다시 깔았을 때)
    func restore() async {
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            try await AppStore.sync()
            await refresh()
        } catch {
            // 사용자가 로그인 창을 닫은 경우도 여기로 온다. 조용히 둔다
        }
    }
}
