//
//  FreeTrialManager.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 20/9/26.
//

import Foundation

/// Tracks, per grade and level tab (`ExamLevel.slotId`), whether that tab's one free
/// randomly-generated test has already been used. Only consulted while the user
/// isn't subscribed — once `isSubscribed` is true every tab stays unlocked and
/// this is never checked.
@MainActor
final class FreeTrialManager: ObservableObject {
    /// Grade 3's free trials, the only grade the screens show until they take a `Grade`.
    static var shared: FreeTrialManager { shared(for: .legacy) }

    private static var instances: [Grade: FreeTrialManager] = [:]

    /// One manager per grade: each grade gets its own free test per level.
    static func shared(for grade: Grade) -> FreeTrialManager {
        if let manager = instances[grade] { return manager }
        let manager = FreeTrialManager(grade: grade)
        instances[grade] = manager
        return manager
    }

    let grade: Grade
    private let userDefaults: UserDefaults
    /// e.g. `"g3.free_trial_used_slots"`.
    private let usedSlotsKey: String

    @Published private(set) var usedSlotIds: Set<Int>

    init(grade: Grade, userDefaults: UserDefaults = .standard) {
        self.grade = grade
        self.userDefaults = userDefaults
        self.usedSlotsKey = grade.storagePrefix + "free_trial_used_slots"
        let stored = userDefaults.array(forKey: usedSlotsKey) as? [Int] ?? []
        usedSlotIds = Set(stored)
    }

    func hasUsedFreeTrial(for slotId: Int) -> Bool {
        usedSlotIds.contains(slotId)
    }

    func markFreeTrialUsed(for slotId: Int) {
        guard usedSlotIds.insert(slotId).inserted else { return }
        userDefaults.set(Array(usedSlotIds), forKey: usedSlotsKey)
    }
}
