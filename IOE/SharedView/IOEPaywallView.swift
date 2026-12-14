//
//  IOEPaywallView.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Custom landscape paywall (replaces RevenueCatUI's hosted PaywallView).
//  The parent ticks any grades. One grade is sold as that grade's own product, two to four as
//  the next unowned pack, all five as the all-grades product. With unused pack slots nothing
//  is sold: the ticks are claimed for free.
//

import SwiftUI
import RevenueCat

// MARK: - Store

/// Thin async wrapper around RevenueCat so the paywall view stays declarative
/// and previews can run without touching the SDK.
@MainActor
final class PaywallStore: ObservableObject {
    enum State: Equatable {
        case loading
        case ready
        case failed(String)
    }

    /// What a purchase, claim or restore attempt ended with. Error text is returned
    /// rather than published so the view can keep alert state in its own
    /// `@State`; publishing it from here made the alert's dismissal write back
    /// into this object mid view-update ("Publishing changes from within view
    /// updates is not allowed").
    enum Outcome: Equatable {
        case unlocked
        case cancelled
        case failed(String)
    }

    /// The grade whose locked screen opened the paywall; pre-ticked.
    let grade: Grade
    let isPreview: Bool

    @Published private(set) var state: State = .loading
    @Published private(set) var catalog = PriceCatalog()
    @Published private var ticked: [Grade]
    @Published private(set) var isPurchasing = false
    @Published private(set) var isRestoring = false
    /// What was just unlocked from this screen, for the thank-you screen.
    @Published private(set) var unlockedNow: [Grade] = []

    /// Set by `attach`. The view also observes it, so changes there redraw the paywall.
    private var entitlements: EntitlementStore?
    private let available: [Grade]
    private var singles: [Grade: Package] = [:]
    private var packPackages: [String: Package] = [:]
    private var allGradesPackage: Package?
    private var priceFormatter: NumberFormatter?

    init(grade: Grade, isPreview: Bool = false, available: [Grade] = GradeStore.availableGrades()) {
        self.grade = grade
        self.isPreview = isPreview
        self.available = available
        ticked = [grade]
        if isPreview {
            catalog = PriceCatalog(
                singles: Dictionary(uniqueKeysWithValues: Grade.allCases.map { ($0, Decimal(159_000)) }),
                packs: ["pack_2": 289_000, "pack_2_b": 289_000, "pack_3": 399_000, "pack_4": 499_000],
                allGrades: 599_000)
            let formatter = NumberFormatter()
            formatter.numberStyle = .currency
            formatter.locale = Locale(identifier: "vi_VN")
            priceFormatter = formatter
            state = .ready
        }
    }

    func attach(_ entitlements: EntitlementStore) {
        self.entitlements = entitlements
    }

    // MARK: Ticks

    /// Playable and still locked. Unreleased grades can't be bought.
    func canPick(_ candidate: Grade) -> Bool {
        available.contains(candidate) && entitlements?.isUnlocked(candidate) != true
    }

    func isOwned(_ candidate: Grade) -> Bool {
        entitlements?.isUnlocked(candidate) == true
    }

    var freeSlots: Int { entitlements?.packs.freeSlots ?? 0 }
    var isClaiming: Bool { freeSlots > 0 }

    /// The ticks that are still valid, in the order they were made.
    var picked: [Grade] {
        let valid = ticked.filter(canPick)
        return isClaiming ? Array(valid.suffix(freeSlots)) : valid
    }

    func toggle(_ candidate: Grade) {
        guard canPick(candidate) else { return }
        ticked = PaywallSelection.toggle(candidate, in: picked, limit: isClaiming ? freeSlots : nil)
    }

    func pickAll() {
        let all = picked + Grade.allCases.filter { canPick($0) && !picked.contains($0) }
        ticked = isClaiming ? Array(all.prefix(freeSlots)) : all
    }

    /// Several grades at once are confirmed first: a pack or a claim can't be changed later.
    var needsConfirmation: Bool { isClaiming || picked.count > 1 }

    // MARK: Prices

    private var ownedPacks: Set<String> { entitlements?.packs.ownedPackIDs ?? [] }

    private var item: PriceCatalog.Item? {
        PriceCatalog.item(for: picked, ownedPacks: ownedPacks)
    }

    private func package(for item: PriceCatalog.Item) -> Package? {
        switch item {
        case .single(let grade): singles[grade]
        case .pack(let id): packPackages[id]
        case .allGrades: allGradesPackage
        }
    }

    private var quote: PriceCatalog.Quote? {
        catalog.quote(for: picked, ownedPacks: ownedPacks)
    }

    /// Why the ticks can't be bought or claimed, or nil when they can.
    var problem: String? {
        if picked.isEmpty { return "Hãy chọn ít nhất 1 lớp." }
        if isClaiming { return nil }
        // Don't sell anything while paid-for picks are still on their way back.
        if entitlements?.packs.isRestoringPicks == true {
            return "Đang tải lớp đã mua. Hãy kiểm tra mạng rồi bấm \"Khôi phục giao dịch\"."
        }
        if state == .ready, quote == nil {
            return picked.count == 1
                ? "Gói \(picked[0].displayName) chưa sẵn sàng."
                : "Gói \(picked.count) lớp chưa sẵn sàng."
        }
        return nil
    }

    var priceText: String? {
        guard let item, let amount = catalog.price(of: item) else { return nil }
        return package(for: item)?.storeProduct.localizedPriceString ?? format(amount)
    }

    /// What the ticked grades would cost one by one; nil unless that is more than the price.
    var listPriceText: String? {
        quote?.list.map(format)
    }

    var perGradeText: String? {
        guard let quote, let each = quote.perGrade else { return nil }
        let text = "≈ \(format(each))/lớp"
        return quote.savingsPercent > 0 ? text + " · Tiết kiệm \(quote.savingsPercent)%" : text
    }

    /// The upsell line; nil when the next size isn't on sale.
    var nextStepText: String? {
        catalog.nextStep(after: picked, others: Grade.allCases.filter(canPick), ownedPacks: ownedPacks)
            .map { "Thêm 1 lớp nữa chỉ +\(format($0))" }
    }

    /// Amounts the app works out are formatted the way the store formats its own.
    private func format(_ amount: Decimal) -> String {
        priceFormatter?.string(from: amount as NSDecimalNumber)
            ?? amount.formatted(.currency(code: "VND"))
    }

    // MARK: Loading

    func loadOffering() async {
        guard !isPreview else { return }
        state = .loading
        do {
            let offerings = try await Purchases.shared.offerings()
            var singles: [Grade: Package] = [:]
            var bundleInGradeOffering: Package?
            for grade in Grade.allCases {
                // Grade 3 falls back to the current offering: that's where v2.2 sells from.
                let offering = offerings.offering(identifier: GradeAccess.offeringID(for: grade))
                    ?? (grade == .legacy ? offerings.current : nil)
                guard let offering else { continue }
                bundleInGradeOffering = bundleInGradeOffering
                    ?? offering.package(identifier: GradeAccess.allGradesPackageID)
                singles[grade] = ([offering.lifetime].compactMap { $0 } + offering.availablePackages).first {
                    !GradeAccess.isBundlePackage($0.identifier)
                        && GradePack.packID(ofProduct: $0.storeProduct.productIdentifier) == nil
                }
            }
            // By store product id, so the package identifiers in the dashboard don't matter.
            var packs: [String: Package] = [:]
            for package in offerings.offering(identifier: GradePack.offeringID)?.availablePackages ?? [] {
                if let id = GradePack.packID(ofProduct: package.storeProduct.productIdentifier) {
                    packs[id] = package
                }
            }
            let allGrades = offerings.offering(identifier: GradeAccess.bundlesOfferingID)?
                .package(identifier: GradeAccess.allGradesPackageID) ?? bundleInGradeOffering

            self.singles = singles
            packPackages = packs
            allGradesPackage = allGrades
            priceFormatter = (singles[grade] ?? singles.values.first)?.storeProduct.priceFormatter
            catalog = PriceCatalog(
                singles: singles.mapValues { $0.storeProduct.price },
                packs: packs.mapValues { $0.storeProduct.price },
                allGrades: allGrades?.storeProduct.price)

            let missing = GradePack.allIDs.filter { packs[$0] == nil }.map(GradePack.productID(for:))
                + Grade.allCases.filter { singles[$0] == nil }.map { "single \($0.displayName)" }
                + (allGrades == nil ? [GradeAccess.allGradesProductID] : [])
            if !missing.isEmpty { print("⚠️ [IAP] not on sale: \(missing.joined(separator: ", "))") }

            state = singles.isEmpty && packs.isEmpty && allGrades == nil
                ? .failed("Chưa tải được gói mua. Vui lòng thử lại sau.")
                : .ready
        } catch {
            state = .failed("Không kết nối được App Store. Hãy kiểm tra mạng và thử lại.")
        }
    }

    // MARK: Buying

    /// Spends already-paid slots on the ticks.
    func claim() -> Outcome {
        let chosen = picked
        guard let entitlements, !chosen.isEmpty else { return .cancelled }
        unlockedNow = chosen
        entitlements.packs.claim(chosen)
        return .unlocked
    }

    func purchase() async -> Outcome {
        let grades = picked
        guard !isPurchasing, let entitlements, let item, let package = package(for: item) else { return .cancelled }
        isPurchasing = true
        defer { isPurchasing = false }

        var isPack = false
        if case .pack(let id) = item {
            isPack = true
            entitlements.packs.setPending(packID: id, grades: grades)
        }
        // Only forget the picks when it's certain that no money moved.
        func forgetPicks() {
            if isPack { entitlements.packs.clearPending() }
        }

        do {
            let result = try await Purchases.shared.purchase(package: package)
            log("purchase", result.customerInfo, cancelled: result.userCancelled)
            if result.userCancelled {
                forgetPicks()
                return .cancelled
            }
            entitlements.update(from: result.customerInfo)
            await entitlements.refreshPacks()
            // Paid but nothing unlocked: never fail silently.
            return finishIfUnlocked(grades, otherwise:
                "Thanh toán đã xong nhưng chưa mở khóa được. Hãy bấm \"Khôi phục giao dịch\".")
        } catch let error as RevenueCat.ErrorCode {
            switch error {
            case .purchaseCancelledError:
                forgetPicks()
                return .cancelled
            case .productAlreadyPurchasedError:
                // The Apple ID already owns it: restore instead of charging again.
                return await recover(grades, otherwise:
                    "Apple ID đã có gói này nhưng chưa mở khóa được. Hãy bấm \"Khôi phục giao dịch\".")
            case .paymentPendingError:
                // Ask to Buy (child account in Family Sharing): nothing was bought yet. If the
                // parent approves later, `observeTransactions` unlocks the kept picks.
                return .failed("Đã gửi yêu cầu mua cho ba mẹ. Khi ba mẹ đồng ý, app sẽ tự mở khóa.")
            case .networkError, .offlineConnectionError:
                return .failed("Chưa kết nối được máy chủ. Hãy bật mạng rồi bấm \"Khôi phục giao dịch\".")
            case .invalidReceiptError:
                // RevenueCat couldn't find the purchase in what StoreKit sent (seen in
                // sandbox). Apple may already have taken the payment.
                return await recover(grades, otherwise:
                    "App Store chưa xác nhận được giao dịch. Ba mẹ đợi vài phút rồi bấm \"Khôi phục giao dịch\".")
            default:
                print("[IAP] purchase error: \(error)")
                forgetPicks()
                return .failed("Thanh toán chưa thành công: \(error.localizedDescription)")
            }
        } catch {
            print("[IAP] purchase error: \(error)")
            forgetPicks()
            return .failed("Thanh toán chưa thành công: \(error.localizedDescription)")
        }
    }

    /// Asks the App Store what is owned, for a purchase that ended without a clear answer.
    private func recover(_ grades: [Grade], otherwise message: String) async -> Outcome {
        await entitlements?.syncWithAppStore()
        return finishIfUnlocked(grades, otherwise: message)
    }

    private func finishIfUnlocked(_ grades: [Grade], otherwise message: String) -> Outcome {
        guard let entitlements, grades.allSatisfy(entitlements.isUnlocked) else { return .failed(message) }
        unlockedNow = grades
        return .unlocked
    }

    func restore() async -> Outcome {
        guard !isRestoring, let entitlements else { return .cancelled }
        isRestoring = true
        defer { isRestoring = false }
        do {
            let info = try await Purchases.shared.restorePurchases()
            log("restore", info)
            entitlements.update(from: info)
            await entitlements.refreshPacks()
            // Wait for the saved picks, so the answer below reflects them.
            await entitlements.packs.sync()
            if entitlements.isUnlocked(grade) {
                unlockedNow = [grade]
                return .unlocked
            }
            if entitlements.packs.freeSlots > 0 {
                return .failed("Đã khôi phục gói đã mua. Hãy chọn \(entitlements.packs.freeSlots) lớp để mở khóa.")
            }
            if entitlements.packs.isRestoringPicks {
                return .failed("Đã tìm thấy gói đã mua nhưng chưa tải được lớp đã chọn. Hãy kiểm tra mạng rồi thử lại.")
            }
            if !entitlements.unlockedGrades.isEmpty {
                // Restored, but for other grades: say so instead of "nothing found".
                let names = PaywallCopy.list(entitlements.unlockedGrades.sorted { $0.number < $1.number })
                return .failed("Đã khôi phục \(names). Gói đã mua chưa bao gồm \(grade.displayName).")
            }
            return .failed("Không tìm thấy giao dịch nào trước đây với tài khoản Apple này.")
        } catch {
            print("[IAP] restore error: \(error)")
            return .failed("Khôi phục chưa thành công: \(error.localizedDescription)")
        }
    }

    private func log(_ step: String, _ info: CustomerInfo, cancelled: Bool = false) {
        print("[IAP] \(step) \(grade.displayName): cancelled=\(cancelled) active=\(GradeAccess.activeEntitlements(info).map { "\($0.key)<-\($0.value)" }.sorted()) products=\(info.allPurchasedProductIdentifiers.sorted())")
    }
}

// MARK: - Paywall

struct IOEPaywallView: View {
    /// Called when the thank-you screen after a purchase or restore is closed, before dismissing.
    var onUnlocked: () -> Void = {}
    /// Offered on the thank-you screen ("Xem các lớp khác") while other grades are still
    /// locked; called instead of `onUnlocked`. `nil` hides the button.
    var onBrowseGrades: (() -> Void)?

    @StateObject private var store: PaywallStore
    @EnvironmentObject private var entitlements: EntitlementStore
    /// How many questions this grade's paywall advertises.
    private let copy: GradeManifest.Paywall
    /// Questions per test in this grade ("Mỗi đề 200 câu").
    private let questionsPerTest: Int
    @Environment(\.dismiss) private var dismiss

    @State private var appeared = false
    @State private var ctaPulse = false
    @State private var questionCount: Double = 0
    @State private var showCelebration = false
    /// The overlay says "already bought" instead of thanking for a purchase.
    @State private var alreadyOwned = false
    /// While the status check on open runs, an unlock it finds isn't a new purchase.
    @State private var isCheckingStatus = false
    @State private var confirming = false
    @State private var alertMessage: String?

    init(grade: Grade, store: PaywallStore? = nil,
         onBrowseGrades: (() -> Void)? = nil,
         onUnlocked: @escaping () -> Void = {}) {
        _store = StateObject(wrappedValue: store ?? PaywallStore(grade: grade))
        let manifest = try? ContentRepository.loadManifest(for: grade)
        copy = manifest?.paywall ?? .standard
        questionsPerTest = manifest?.testQuestionCount ?? AppConfig.numberOfQuestionsPerTest
        self.onBrowseGrades = onBrowseGrades
        self.onUnlocked = onUnlocked
    }

    var body: some View {
        GeometryReader { geo in
            let compact = geo.size.height < 420   // landscape iPhone
            // Only iPad can be portrait (iPhone is landscape-only).
            let portrait = geo.size.height > geo.size.width
            let hPadding: CGFloat = compact ? 4 : 24
            let spacing: CGFloat = compact ? 12 : 24
            // Clamped: the reader reports a zero size for a moment while the sheet is presented,
            // and a negative frame width is a runtime warning ("Invalid frame dimension").
            let contentWidth = max(min(geo.size.width, 1100) - hPadding * 2 - spacing, 0)
            // The story column can't shrink below its big number line (about 336pt). On a narrow
            // iPhone the price card gives up width, or its last grade cell leaves the screen.
            let offerWidth = max(min(contentWidth * 0.56, 640, compact ? contentWidth - 340 : 640), 0)
            ZStack {
                PaywallBackground()

                if portrait {
                    // Side by side, each column is too narrow on a portrait iPad and the big
                    // number overflows into the price card: stack them, story above the offer.
                    ScrollView {
                        VStack(spacing: spacing) {
                            storyColumn(compact: false)
                            offerColumn(compact: false)
                        }
                        .frame(maxWidth: 620)
                        .padding(.horizontal, hPadding)
                        .padding(.vertical, 30)
                        .frame(maxWidth: .infinity, minHeight: geo.size.height)
                    }
                } else {
                    // Left: what the child gets. Right: the price card alone, and the wider of
                    // the two, so the choice and the buy button are easy to read and hit.
                    HStack(alignment: .center, spacing: spacing) {
                        storyColumn(compact: compact)
                            .frame(maxWidth: .infinity)
                        offerColumn(compact: compact)
                            .frame(width: offerWidth)
                    }
                    .padding(.horizontal, hPadding)
                    .padding(.vertical, compact ? 8 : 30)
                    .frame(maxWidth: 1100)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }

                closeButton
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .padding(compact ? 10 : 20)

                if showCelebration {
                    ThankYouOverlay(
                        grade: store.grade,
                        unlockedNow: store.unlockedNow.isEmpty ? [store.grade] : store.unlockedNow,
                        unlockedGrades: entitlements.unlockedGrades,
                        alreadyOwned: alreadyOwned,
                        onContinue: { close(then: onUnlocked) },
                        onBrowseGrades: onBrowseGrades.map { browse in { close(then: browse) } }
                    )
                    .transition(.opacity)
                }
            }
        }
        .task { await loadOffering() }
        // Unlocks that don't come from this screen's buttons (the app-wide
        // customerInfoStream, an Ask to Buy approval) still close the paywall.
        .onChange(of: entitlements.isUnlocked(store.grade)) { unlocked in
            if unlocked, !isCheckingStatus, !store.isPurchasing, !store.isRestoring { unlock() }
        }
        .onAppear {
            withAnimation(.spring(response: 0.7, dampingFraction: 0.8)) { appeared = true }
            withAnimation(.easeOut(duration: 1.6).delay(0.3)) { questionCount = Double(copy.questionCount) }
            // No `withAnimation`: the repeating animation is scoped to the button's scale, so
            // it can't pick up the price and title changes that happen as grades are ticked.
            ctaPulse = true
        }
        .alert("Thông báo", isPresented: Binding(
            get: { alertMessage != nil },
            set: { if !$0 { alertMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(alertMessage ?? "")
        }
    }

    // MARK: Left column — the story

    private func storyColumn(compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: compact ? 8 : 16) {
//            VStack(alignment: .leading, spacing: 4) {
//                Text("Con học tiếng Anh rất chăm…")
//                    .font(.system(size: compact ? 19 : 26, weight: .semibold, design: .rounded))
//                    .foregroundStyle(.white.opacity(0.9))
//                    .padding(.leading, 48) // clear the close button
//                Text("nhưng vào phòng thi IOE lại gặp dạng đề lạ?")
//                    .font(.system(size: compact ? 25 : 36, weight: .heavy, design: .rounded))
//                    .foregroundStyle(.white)
//                    .fixedSize(horizontal: false, vertical: true)
//            }
//            .shadow(color: .black.opacity(0.25), radius: 4, y: 2)
//
//            HStack(spacing: 8) {
//                Image(systemName: "heart.fill")
//                    .foregroundStyle(Color(hex: "FF6B9A"))
//                Text("Không phải con kém. Chỉ là con chưa được luyện đủ.")
//                    .font(.system(size: compact ? 16 : 21, weight: .bold, design: .rounded))
//                    .foregroundStyle(Color(hex: "3B2A7A"))
//                    .fixedSize(horizontal: false, vertical: true)
//            }
//            .padding(.horizontal, 14)
//            .padding(.vertical, compact ? 7 : 11)
//            .background(Capsule().fill(.white))
//            .shadow(color: .black.opacity(0.15), radius: 6, y: 3)

            bigNumberCard(compact: compact)

//            speechBubble(compact: compact)

            featureRows(compact: compact)
        }
        // Keeps the big number card clear of the close button with the slim side padding.
        .padding(.top, compact ? 24 : 40)
        .opacity(appeared ? 1 : 0)
        .offset(x: appeared ? 0 : -40)
    }

    @ViewBuilder
    private func featureRows(compact: Bool) -> some View {
        FeatureRow(
            emoji: "🎲",
            title: "Mỗi đề \(questionsPerTest) câu, trộn ngẫu nhiên",
            detail: "Luyện cả trăm lần vẫn gặp đề mới, không thể học vẹt.",
            tint: Color(hex: "38BDF8"),
            compact: compact
        )
        FeatureRow(
            emoji: "💡",
            title: "Sai ở đâu, hiểu ngay ở đó",
            detail: "Xem đáp án ngay khi đang làm, không cần chờ hết \(questionsPerTest) câu.",
            tint: Color(hex: "FBBF24"),
            compact: compact
        )
        // No room for a third row under the big number on a landscape iPhone.
        if !compact {
            FeatureRow(
                emoji: "👨‍👩‍👧",
                title: "Giải thích chi tiết từng câu",
                detail: "Con tự hiểu, bố mẹ không cần ngồi giảng.",
                tint: Color(hex: "F472B6"),
                compact: compact
            )
        }
    }

    private func bigNumberCard(compact: Bool) -> some View {
        HStack(spacing: compact ? 10 : 16) {
            Text("🔥")
                .font(.system(size: compact ? 28 : 52))
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(copy.qualifier.uppercased())
                        .font(.system(size: compact ? 18 : 24, weight: .heavy, design: .rounded))
                        .transaction { $0.animation = nil } // only the number animates
                    CountingText(value: questionCount, target: Double(copy.questionCount))
                        .font(.system(size: compact ? 34 : 58, weight: .black, design: .rounded))
                    Text("CÂU HỎI")
                        .font(.system(size: compact ? 18 : 24, weight: .heavy, design: .rounded))
                        .transaction { $0.animation = nil } // only the number animates
                }
                .foregroundStyle(
                    LinearGradient(colors: [Color(hex: "FFE259"), Color(hex: "FFA751")],
                                   startPoint: .top, endPoint: .bottom)
                )
                .shadow(color: Color(hex: "C2410C").opacity(0.6), radius: 0, x: 0, y: 2)

                Text("Nghe, đọc, sắp xếp, nối từ, điền từ: con được luyện đủ mọi kỹ năng.")
                    .font(.system(size: compact ? 14 : 18, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)

                skillChips(compact: compact)
            }
        }
        .padding(compact ? 10 : 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.black.opacity(0.18))
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(.white.opacity(0.35), lineWidth: 1.5)
                )
        )
    }

    private func skillChips(compact: Bool) -> some View {
        let skills: [(String, String)] = [
            ("ear.fill", "Nghe"), ("book.fill", "Đọc"), ("arrow.left.arrow.right", "Sắp xếp"),
            ("link", "Nối từ"), ("pencil", "Điền từ")
        ]
        // The narrower story column may not fit all five chips; the sentence above already
        // names the skills, so the chips are dropped rather than clipped.
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 5) {
                ForEach(skills, id: \.1) { icon, name in
                    HStack(spacing: 3) {
                        // Icons don't fit next to the bigger text on a landscape iPhone.
                        if !compact { Image(systemName: icon) }
                        Text(name)
                    }
                    .lineLimit(1)
                    .fixedSize()
                    .font(.system(size: compact ? 12 : 15, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(hex: "3B2A7A"))
                    .padding(.horizontal, compact ? 7 : 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color(hex: "FFF3C4")))
                }
            }
            .padding(.top, 2)
            EmptyView()
        }
    }

    private func speechBubble(compact: Bool) -> some View {
        HStack(spacing: 10) {
            Text("🧒")
                .font(.system(size: compact ? 30 : 44))
            Text("“Dạng này con làm rồi!”")
                .font(.system(size: compact ? 18 : 24, weight: .heavy, design: .rounded))
                .foregroundStyle(Color(hex: "16A34A"))
                .padding(.horizontal, 14)
                .padding(.vertical, compact ? 7 : 10)
                .background(
                    SpeechBubbleShape()
                        .fill(.white)
                        .shadow(color: .black.opacity(0.15), radius: 5, y: 3)
                )
                .rotationEffect(.degrees(ctaPulse ? -1.5 : 1.5))
        }
    }

    // MARK: Right column — the offer

    private func offerColumn(compact: Bool) -> some View {
        priceCard(compact: compact)
            .opacity(appeared ? 1 : 0)
            .offset(x: appeared ? 0 : 40)
    }

    private func priceCard(compact: Bool) -> some View {
        VStack(spacing: compact ? 6 : 12) {
            HStack(spacing: 8) {
                Text(PaywallCopy.cardTitle(freeSlots: store.freeSlots))
                    .font(.system(size: compact ? 19 : 24, weight: .black, design: .rounded))
                    .foregroundStyle(Color(hex: "3B2A7A"))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 0)
                Button("Chọn tất cả") {
                    HapticManager.playSelection()
                    store.pickAll()
                }
                .font(.system(size: compact ? 14 : 17, weight: .bold, design: .rounded))
                .foregroundStyle(Color(hex: "6D5BD0"))
                .frame(minHeight: 30)
                .fixedSize()
            }

            gradeGrid(compact: compact)

            Text(PaywallCopy.scope(store.picked))
                .font(.system(size: compact ? 13 : 16, weight: .semibold, design: .rounded))
                .foregroundStyle(Color(hex: "3B2A7A").opacity(0.8))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)

            if !store.isClaiming {
                priceSummary(compact: compact)
            }

            ctaButton(compact: compact)
                // On the button, not the root: two alerts on one view conflict on iOS 16.
                .alert("Xác nhận lớp", isPresented: $confirming) {
                    Button("Chọn lại", role: .cancel) {}
                    Button("Đồng ý") { buyOrClaim() }
                } message: {
                    Text(PaywallCopy.confirmation(store.picked))
                }

            statusLine

            HStack(spacing: compact ? 10 : 14) {
                Button {
                    Task { handle(await store.restore()) }
                } label: {
                    if store.isRestoring {
                        ProgressView().controlSize(.small)
                    } else {
                        Text("Khôi phục giao dịch")
                    }
                }
                .frame(minHeight: compact ? 28 : 36)
                .contentShape(Rectangle())
                .disabled(store.isPurchasing || store.isRestoring)
                Link("Điều khoản", destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
                    .frame(minHeight: compact ? 28 : 36)
                    .contentShape(Rectangle())
                Link("Bảo mật", destination: URL(string: "https://sites.google.com/view/luyenthiioe/home/policy")!)
                    .frame(minHeight: compact ? 28 : 36)
                    .contentShape(Rectangle())
                    .accessibilityLabel("Chính sách bảo mật")
            }
            // Three links must stay on one line on a narrow iPhone.
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .font(.system(size: compact ? 14 : 18, weight: .semibold, design: .rounded))
            .foregroundStyle(Color(hex: "6D5BD0"))
        }
        .padding(compact ? 12 : 22)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(.white)
                .shadow(color: .black.opacity(0.2), radius: 10, y: 5)
        )
    }

    /// One cell per grade: tick any that are playable and still locked.
    private func gradeGrid(compact: Bool) -> some View {
        HStack(spacing: compact ? 6 : 10) {
            ForEach(Grade.allCases) { grade in
                gradeCell(grade, compact: compact)
            }
        }
    }

    private func gradeCell(_ grade: Grade, compact: Bool) -> some View {
        let isPicked = store.picked.contains(grade)
        let isOwned = store.isOwned(grade)
        let canPick = store.canPick(grade)
        let status = isOwned ? "Đã mở" : (canPick ? (isPicked ? "Đã chọn" : "Chọn") : "Sắp có")
        let accent = Color(hex: "FF5E62")
        let ink = Color(hex: "3B2A7A")
        return Button {
            HapticManager.playSelection()
            store.toggle(grade)
        } label: {
            VStack(spacing: 2) {
                Image(systemName: isOwned || isPicked ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: compact ? 15 : 20, weight: .bold))
                    .foregroundStyle(isOwned ? Color(hex: "16A34A") : (isPicked ? accent : ink.opacity(0.3)))
                Text(grade.displayName)
                    .font(.system(size: compact ? 15 : 19, weight: .heavy, design: .rounded))
                    .foregroundStyle(ink)
                Text(status)
                    .font(.system(size: compact ? 11 : 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(isOwned ? Color(hex: "16A34A") : (isPicked ? accent : ink.opacity(0.55)))
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.vertical, compact ? 6 : 12)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(isPicked ? Color(hex: "FFF1EC") : Color(hex: "F4F2FB"))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(isPicked ? accent : ink.opacity(0.12), lineWidth: isPicked ? 2.5 : 1.5)
            )
            .opacity(canPick || isOwned ? 1 : 0.5)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!canPick || store.isPurchasing || store.isRestoring)
        .accessibilityLabel("\(grade.displayName), \(status)")
        .accessibilityAddTraits(isPicked ? .isSelected : [])
    }

    @ViewBuilder
    private func priceSummary(compact: Bool) -> some View {
        VStack(spacing: compact ? 1 : 4) {
            if let price = store.priceText {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(price)
                        .font(.system(size: compact ? 26 : 34, weight: .black, design: .rounded))
                        .foregroundStyle(Color(hex: "FF5E62"))
                    if let list = store.listPriceText {
                        Text(list)
                            .font(.system(size: compact ? 15 : 19, weight: .semibold, design: .rounded))
                            .strikethrough()
                            .foregroundStyle(.secondary)
                    }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            }
            if let each = store.perGradeText {
                Text(each)
                    .font(.system(size: compact ? 13 : 16, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(hex: "16A34A"))
            }
            if let upsell = store.nextStepText {
                Text(upsell)
                    .font(.system(size: compact ? 13 : 16, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(hex: "EA580C"))
            }
            Label("Thanh toán 1 lần · Dùng mãi mãi", systemImage: "checkmark.seal.fill")
                .font(.system(size: compact ? 12 : 15, weight: .bold, design: .rounded))
                .foregroundStyle(Color(hex: "3B2A7A").opacity(0.7))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.75)
    }

    private func ctaButton(compact: Bool) -> some View {
        let isLoading = !store.isClaiming && store.state == .loading
        let isDisabled = store.isPurchasing || store.isRestoring || store.problem != nil
            || (!store.isClaiming && store.state != .ready)
        return Button {
            if store.needsConfirmation {
                confirming = true
            } else {
                buyOrClaim()
            }
        } label: {
            Group {
                if store.isPurchasing || isLoading {
                    ProgressView()
                        .tint(.white)
                        .frame(height: compact ? 24 : 32)
                } else {
                    // "Mua Lớp 1 – 159.000 ₫", never a bare "Mua ngay".
                    HStack(spacing: 8) {
                        Image(systemName: "lock.open.fill")
                        Text(PaywallCopy.buttonTitle(store.picked, price: store.priceText, claiming: store.isClaiming))
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                    }
                    .font(.system(size: compact ? 19 : 26, weight: .black, design: .rounded))
                }
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, compact ? 10 : 16)
            .padding(.horizontal, 8)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(LinearGradient(colors: [Color(hex: "FF9A3C"), Color(hex: "FF5E62")],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
            )
            .background(
                // Chunky "toy button" base
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color(hex: "C2410C"))
                    .offset(y: 4)
            )
            .overlay(Shine().clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous)))
            .opacity(isDisabled && !isLoading && !store.isPurchasing ? 0.55 : 1)
            .scaleEffect(ctaPulse ? 1.02 : 0.98)
            .animation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true), value: ctaPulse)
        }
        .buttonStyle(PressableButtonStyle())
        .disabled(isDisabled)
    }

    /// A load failure with a retry, or why the current ticks can't be bought.
    @ViewBuilder
    private var statusLine: some View {
        if case .failed(let message) = store.state, !store.isClaiming {
            HStack(spacing: 6) {
                Text(message)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(.red)
                Button("Thử lại") { Task { await loadOffering() } }
                    .font(.system(size: 13, weight: .bold, design: .rounded))
            }
        } else if store.state != .loading, let problem = store.problem {
            Text(problem)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(.red)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: Actions

    /// Syncs what this Apple ID owns every time the paywall opens: a grade bought before a
    /// reinstall, on another device or through Family Sharing gets the "already bought"
    /// notice instead of a second sale, and unused pack slots turn the paywall into a claim.
    private func loadOffering() async {
        store.attach(entitlements)
        if !store.isPreview {
            isCheckingStatus = true
            await entitlements.syncWithAppStore()
            isCheckingStatus = false
        }
        if entitlements.isUnlocked(store.grade) {
            print("[IAP] paywall \(store.grade.displayName): already unlocked")
            alreadyOwned = true
            withAnimation { showCelebration = true }
            return
        }
        await store.loadOffering()
    }

    private var closeButton: some View {
        Button { dismiss() } label: {
            Image(systemName: "xmark")
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(.white.opacity(0.9))
                .frame(width: 44, height: 44)
                .background(Circle().fill(.black.opacity(0.25)))
        }
        .accessibilityLabel("Đóng")
    }

    private func buyOrClaim() {
        if store.isClaiming {
            handle(store.claim())
        } else {
            Task { handle(await store.purchase()) }
        }
    }

    private func handle(_ outcome: PaywallStore.Outcome) {
        print("[IAP] paywall outcome: \(outcome)")
        switch outcome {
        case .unlocked: unlock()
        case .cancelled: break
        case .failed(let message): alertMessage = message
        }
    }

    private func unlock() {
        // Both the button path and the entitlement observer land here. The thank-you
        // screen stays until it's closed, so the parent reads which grades were unlocked.
        guard !showCelebration else { return }
        print("[IAP] paywall unlock -> thank-you screen")
        withAnimation { showCelebration = true }
        HapticManager.playSuccess()
    }

    private func close(then action: () -> Void) {
        print("[IAP] paywall dismissed")
        action()
        dismiss()
    }
}

// MARK: - Pieces

private struct FeatureRow: View {
    let emoji: String
    let title: String
    let detail: String
    let tint: Color
    let compact: Bool

    var body: some View {
        HStack(spacing: compact ? 10 : 14) {
            Text(emoji)
                .font(.system(size: compact ? 24 : 32))
                .frame(width: compact ? 44 : 56, height: compact ? 44 : 56)
                .background(Circle().fill(tint.opacity(0.25)))
                .overlay(Circle().strokeBorder(tint, lineWidth: 2))
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: compact ? 16 : 20, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                Text(detail)
                    .font(.system(size: compact ? 13.5 : 16, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.88))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, compact ? 10 : 14)
        .padding(.vertical, compact ? 5 : 10)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.14))
        )
    }
}

/// Animates a number counting up, formatted Vietnamese-style ("10.000").
private struct CountingText: View, Animatable {
    var value: Double
    /// The final value; its width is reserved up front so neighbors don't
    /// jump around as digits get added.
    var target: Double
    var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    var body: some View {
        Text(Self.format(target))
            .monospacedDigit()
            .hidden()
            .overlay(alignment: .trailing) {
                Text(Self.format(value))
                    .monospacedDigit()
                    .fixedSize()
                    // The string changes every frame inside an animated
                    // transaction; without this SwiftUI cross-fades each
                    // old/new string pair, so the number keeps fading out.
                    // (Not `.transaction { $0.animation = nil }`: that also
                    // stops the number following the column's slide-in.)
                    .contentTransition(.identity)
            }
    }

    static func format(_ value: Double) -> String {
        formatter.string(from: NSNumber(value: Int(value))) ?? "\(Int(value))"
    }

    private static let formatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.groupingSeparator = "."
        return f
    }()
}

private struct SpeechBubbleShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path(roundedRect: rect, cornerRadius: 16)
        let tailY = rect.midY
        path.move(to: CGPoint(x: rect.minX + 1, y: tailY - 7))
        path.addLine(to: CGPoint(x: rect.minX - 10, y: tailY + 4))
        path.addLine(to: CGPoint(x: rect.minX + 1, y: tailY + 7))
        path.closeSubpath()
        return path
    }
}

/// Diagonal light sweep across the CTA to draw the eye.
private struct Shine: View {
    @State private var move = false
    var body: some View {
        GeometryReader { geo in
            LinearGradient(colors: [.clear, .white.opacity(0.45), .clear],
                           startPoint: .leading, endPoint: .trailing)
                .frame(width: geo.size.width * 0.3)
                .rotationEffect(.degrees(20))
                .offset(x: move ? geo.size.width * 1.2 : -geo.size.width * 0.5)
                .onAppear {
                    withAnimation(.easeInOut(duration: 1.8).delay(0.8).repeatForever(autoreverses: false)) {
                        move = true
                    }
                }
        }
        .allowsHitTesting(false)
    }
}

private struct PressableButtonStyle: ButtonStyle {
    func makeBody(configuration: ButtonStyleConfiguration) -> some View {
        configuration.label
            .offset(y: configuration.isPressed ? 3 : 0)
            .animation(.spring(response: 0.2, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

private struct PaywallBackground: View {
    @State private var drift = false
    private let floaters = ["⭐️", "📚", "🎧", "✏️", "🏆", "🌟", "🔤", "🎯"]

    var body: some View {
        GeometryReader { geo in
            ZStack {
                LinearGradient(colors: [Color(hex: "6D5BD0"), Color(hex: "8B5CF6"), Color(hex: "EC4899")],
                               startPoint: .topLeading, endPoint: .bottomTrailing)

                Circle()
                    .fill(Color(hex: "FDE68A").opacity(0.25))
                    .frame(width: geo.size.width * 0.5)
                    .blur(radius: 40)
                    .offset(x: -geo.size.width * 0.3, y: -geo.size.height * 0.4)

                ForEach(Array(floaters.enumerated()), id: \.offset) { index, emoji in
                    let x = CGFloat((index * 137) % 100) / 100 * geo.size.width
                    let y = CGFloat((index * 61 + 17) % 100) / 100 * geo.size.height
                    Text(emoji)
                        .font(.system(size: CGFloat(18 + (index % 3) * 8)))
                        .opacity(0.35)
                        .position(x: x, y: y + (drift ? -12 : 12) * (index.isMultiple(of: 2) ? 1 : -1))
                }
            }
            .ignoresSafeArea()
            .onAppear {
                withAnimation(.easeInOut(duration: 3).repeatForever(autoreverses: true)) { drift = true }
            }
        }
        .ignoresSafeArea()
    }
}

/// Shown after a purchase, claim or restore: says which grades are now open and, while other
/// grades are still locked, that they're unlocked separately.
private struct ThankYouOverlay: View {
    /// The grade the paywall was opened on.
    let grade: Grade
    let unlockedNow: [Grade]
    let unlockedGrades: Set<Grade>
    /// Opened on a grade this Apple ID already owns: say so rather than thank for a purchase.
    var alreadyOwned = false
    let onContinue: () -> Void
    let onBrowseGrades: (() -> Void)?

    @State private var pop = false

    private var available: [Grade] { GradeStore.availableGrades() }
    private var unlockedEverything: Bool { available.allSatisfy(unlockedGrades.contains) }
    /// False when the parent bought other grades than the one on screen.
    private var canStartHere: Bool { unlockedGrades.contains(grade) }

    var body: some View {
        ZStack {
            Color.black.opacity(0.5).ignoresSafeArea()
            VStack(spacing: 10) {
                Text(alreadyOwned ? "✅" : "🎉")
                    .font(.system(size: 60))
                Text(alreadyOwned ? "Bạn đã mua rồi!" : "Cảm ơn bạn!")
                    .font(.system(size: 26, weight: .black, design: .rounded))
                    .foregroundStyle(Color(hex: "3B2A7A"))
                Text(alreadyOwned
                     ? PaywallCopy.alreadyOwned(grade: grade)
                     : PaywallCopy.thankYou(unlockedNow, unlockedEverything: unlockedEverything))
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(hex: "16A34A"))
                    .multilineTextAlignment(.center)
                if !unlockedEverything {
                    Text("Muốn luyện thêm lớp khác? Mỗi lớp được mở khóa riêng, chọn nhiều lớp cùng lúc để được giá tốt hơn.")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color(hex: "3B2A7A").opacity(0.8))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }

                HStack(spacing: 10) {
                    if !unlockedEverything, let onBrowseGrades {
                        Button("Xem các lớp khác", action: onBrowseGrades)
                            .buttonStyle(ThankYouButtonStyle(filled: !canStartHere))
                    }
                    if canStartHere {
                        Button("Bắt đầu luyện", action: onContinue)
                            .buttonStyle(ThankYouButtonStyle(filled: true))
                    } else if onBrowseGrades == nil {
                        Button("Đóng", action: onContinue)
                            .buttonStyle(ThankYouButtonStyle(filled: true))
                    }
                }
                .padding(.top, 4)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 18)
            .frame(maxWidth: 460)
            .background(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(.white)
                    .shadow(color: .black.opacity(0.25), radius: 14, y: 6)
            )
            .padding(16)
            .scaleEffect(pop ? 1 : 0.85)
        }
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.6)) { pop = true }
        }
    }
}

private struct ThankYouButtonStyle: ButtonStyle {
    let filled: Bool

    func makeBody(configuration: ButtonStyleConfiguration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .heavy, design: .rounded))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .foregroundStyle(filled ? .white : Color(hex: "6D5BD0"))
            .padding(.horizontal, 18)
            .frame(minHeight: 46)
            .background(
                Capsule().fill(filled
                    ? AnyShapeStyle(LinearGradient(colors: [Color(hex: "FF9A3C"), Color(hex: "FF5E62")],
                                                   startPoint: .leading, endPoint: .trailing))
                    : AnyShapeStyle(Color(hex: "EDE9FE")))
            )
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

// MARK: - Copy

/// Paywall wording that depends on the ticked grades. Kept pure so the unit tests pin it down.
/// Every line names grades, so nobody thinks one grade's purchase covers all.
enum PaywallCopy {
    static func cardTitle(freeSlots: Int) -> String {
        freeSlots > 0 ? "Chọn \(freeSlots) lớp đã mua" : "Chọn lớp muốn mở"
    }

    /// The line under the grade cells.
    static func scope(_ grades: [Grade]) -> String {
        switch grades.count {
        case 0: "Mỗi lớp được mở khóa riêng."
        case Grade.allCases.count: "Áp dụng cho tất cả các lớp: \(list(ordered(grades)))."
        default: "Áp dụng cho \(list(ordered(grades))). Các lớp khác mở khóa riêng."
        }
    }

    static func buttonTitle(_ grades: [Grade], price: String?, claiming: Bool) -> String {
        if grades.isEmpty { return "Chọn lớp muốn mở" }
        if claiming { return "Mở khóa \(grades.count) lớp" }
        let name = grades.count == 1 ? grades[0].displayName : "\(grades.count) lớp"
        return "Mua \(name)" + (price.map { " – \($0)" } ?? "")
    }

    static func confirmation(_ grades: [Grade]) -> String {
        "\(list(ordered(grades)))\nSau khi mở khóa sẽ không đổi được."
    }

    /// Shown when the paywall opens on a grade this Apple ID already owns.
    static func alreadyOwned(grade: Grade) -> String {
        "Tài khoản Apple này đã mở khóa \(grade.displayName). Bạn không cần mua lại."
    }

    static func thankYou(_ grades: [Grade], unlockedEverything: Bool) -> String {
        unlockedEverything ? "Bạn đã mở khóa tất cả các lớp." : "Bạn đã mở khóa \(list(ordered(grades)))."
    }

    /// "Lớp 1, 2, 3" / "Lớp 4".
    static func list(_ grades: [Grade]) -> String {
        "Lớp " + grades.map { "\($0.number)" }.joined(separator: ", ")
    }

    private static func ordered(_ grades: [Grade]) -> [Grade] {
        grades.sorted { $0.number < $1.number }
    }
}

@available(iOS 17.0, *)
#Preview(traits: .landscapeLeft) {
    IOEPaywallView(grade: .g3, store: PaywallStore(grade: .g3, isPreview: true))
        .environmentObject(EntitlementStore())
}
