//
//  PurchaseCopyTests.swift
//  Thi Hoc Ky Tieng Anh Lop 3Tests
//

import Foundation
import Testing
@testable import IOE

/// The wording that tells a customer what a purchase covers.
struct PurchaseCopyTests {
    private let shipping: [Grade] = [.g1, .g2, .g3]

    @Test func scopeNamesTheTickedGradesInOrder() {
        #expect(PaywallCopy.scope([.g3]) == "Áp dụng cho Lớp 3. Các lớp khác mở khóa riêng.")
        #expect(PaywallCopy.scope([.g4, .g1]) == "Áp dụng cho Lớp 1, 4. Các lớp khác mở khóa riêng.")
        #expect(PaywallCopy.scope(Grade.allCases) == "Áp dụng cho tất cả các lớp: Lớp 1, 2, 3, 4, 5.")
        #expect(PaywallCopy.scope([]) == "Mỗi lớp được mở khóa riêng.")
    }

    @Test func buttonSaysWhatItBuys() {
        #expect(PaywallCopy.buttonTitle([.g1], price: "159.000 ₫", claiming: false) == "Mua Lớp 1 – 159.000 ₫")
        #expect(PaywallCopy.buttonTitle([.g1, .g2], price: "289.000 ₫", claiming: false) == "Mua 2 lớp – 289.000 ₫")
        #expect(PaywallCopy.buttonTitle([.g1, .g2], price: nil, claiming: true) == "Mở khóa 2 lớp")
        #expect(PaywallCopy.buttonTitle([], price: nil, claiming: false) == "Chọn lớp muốn mở")
    }

    @Test func claimingChangesTheCardTitle() {
        #expect(PaywallCopy.cardTitle(freeSlots: 0) == "Chọn lớp muốn mở")
        #expect(PaywallCopy.cardTitle(freeSlots: 3) == "Chọn 3 lớp đã mua")
    }

    @Test func confirmationListsTheGradesAndWarnsTheChoiceIsFinal() {
        #expect(PaywallCopy.confirmation([.g5, .g2]) == "Lớp 2, 5\nSau khi mở khóa sẽ không đổi được.")
    }

    @Test func alreadyOwnedSaysNoNeedToBuyAgain() {
        #expect(PaywallCopy.alreadyOwned(grade: .g3) == "Tài khoản Apple này đã mở khóa Lớp 3. Bạn không cần mua lại.")
    }

    @Test func thankYouSaysWhatWasUnlocked() {
        #expect(PaywallCopy.thankYou([.g1], unlockedEverything: false) == "Bạn đã mở khóa Lớp 1.")
        #expect(PaywallCopy.thankYou([.g3, .g1], unlockedEverything: false) == "Bạn đã mở khóa Lớp 1, 3.")
        #expect(PaywallCopy.thankYou([.g1], unlockedEverything: true) == "Bạn đã mở khóa tất cả các lớp.")
    }

    @Test func pickerBadgeFollowsPurchaseAndFreeTrials() {
        #expect(GradeLockStatus.of(isUnlocked: true, levelSlotIds: [1, 2, 3], usedFreeTrialSlotIds: [1, 2, 3]) == .unlocked)
        #expect(GradeLockStatus.of(isUnlocked: false, levelSlotIds: [1, 2, 3], usedFreeTrialSlotIds: [1]) == .freeTrial)
        #expect(GradeLockStatus.of(isUnlocked: false, levelSlotIds: [1, 2, 3], usedFreeTrialSlotIds: [1, 2, 3]) == .locked)
    }

    @Test func upgradeNoticeTellsBuyersTheirPurchaseStaysWithGradeThree() {
        #expect(UpgradeNoticeView.message(isGrade3Buyer: true, available: shipping)
            == "Gói Premium bạn đã mua được giữ nguyên cho Lớp 3. Ứng dụng nay có thêm Lớp 1, 2 (và sắp có Lớp 4, 5), mở khóa riêng từng lớp hoặc theo Trọn bộ.")
        #expect(UpgradeNoticeView.message(isGrade3Buyer: false, available: shipping)
            .hasPrefix("Kết quả luyện Lớp 3 của bạn được giữ nguyên."))
    }
}
