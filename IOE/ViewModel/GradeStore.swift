//
//  GradeStore.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 29/10/26.
//

import Foundation

/// The grade the user is studying. `nil` until a new user picks one; users upgrading from
/// v2.2 get grade 3 from `StorageMigration` and never see the picker.
///
/// `ObservableObject` rather than `@Observable` because the app still supports iOS 16.
@MainActor
final class GradeStore: ObservableObject {
    @Published private(set) var selectedGrade: Grade?
    /// "Đổi lớp" was tapped: show the picker even though a grade is selected.
    @Published private(set) var isChangingGrade = false
    /// A v2.2 user's one-time "what changed" notice (`StorageMigration.upgradeNoticeKey`).
    @Published private(set) var showsUpgradeNotice: Bool

    var needsGradePicker: Bool { selectedGrade == nil }
    var showsGradePicker: Bool { needsGradePicker || isChangingGrade }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        selectedGrade = defaults.object(forKey: StorageMigration.selectedGradeKey)
            .flatMap { $0 as? Int }
            .flatMap(Grade.init(rawValue:))
        showsUpgradeNotice = defaults.bool(forKey: StorageMigration.upgradeNoticeKey)
    }

    func dismissUpgradeNotice() {
        showsUpgradeNotice = false
        defaults.removeObject(forKey: StorageMigration.upgradeNoticeKey)
    }

    func select(_ grade: Grade) {
        selectedGrade = grade
        isChangingGrade = false
        defaults.set(grade.rawValue, forKey: StorageMigration.selectedGradeKey)
    }

    func beginChangingGrade() {
        isChangingGrade = true
    }

    /// Closes "Đổi lớp" without changing anything. A new user can't skip the picker.
    func cancelChangingGrade() {
        isChangingGrade = false
    }

    /// Grades whose content ships in this build, in picker order.
    nonisolated static func availableGrades(bundle: Bundle = .main) -> [Grade] {
        Grade.allCases.filter { ContentRepository.hasContent(for: $0, bundle: bundle) }
    }
}
