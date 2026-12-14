//
//  StorageMigration.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 29/10/26.
//

import Foundation

/// One-time move from the single-grade (v2.2) storage layout to per-grade keys.
///
/// v2.2 was grade 3 only and stored progress under global keys. Version 1 of the layout
/// prefixes progress with the grade (`"g3.test_scores"`). For a user upgrading from v2.2
/// this selects grade 3 (so they skip the grade picker) and **copies** their progress to
/// the `g3.` keys. The old keys are left in place for one release so rolling back can't
/// lose anything.
enum StorageMigration {
    static let currentVersion = 1
    static let versionKey = "storage.version"
    static let selectedGradeKey = "selectedGrade"
    /// Set for users upgrading from v2.2 so they see `UpgradeNoticeView` once ("your grade 3
    /// purchase is kept; other grades unlock separately"). Cleared by `GradeStore`.
    static let upgradeNoticeKey = "notice.multiGradeUpgrade"

    /// v2.2 progress keys that move under the grade 3 prefix.
    static let legacyProgressKeys = ["test_scores", "free_trial_used_slots", "selectedPractice"]

    /// Any of these in UserDefaults means the app already ran as v2.2 or earlier.
    /// `isSubscribed` is written by every launch's entitlement check, so it catches users
    /// who never finished a test, including buyers.
    static let legacyMarkerKeys = legacyProgressKeys + ["isSubscribed"]

    /// Media cache folders in Documents that v2.2 created as soon as anything downloaded.
    static let legacyMediaFolders = ["downloaded_photos", "downloaded_audios"]

    /// Must run at launch before anything reads progress or creates the media folders,
    /// otherwise a brand-new user could look like an existing one.
    static func runIfNeeded(
        defaults: UserDefaults = .standard,
        documentsDirectory: URL = .documentsDirectory,
        fileManager: FileManager = .default
    ) {
        guard defaults.integer(forKey: versionKey) < currentVersion else { return }

        if isExistingUser(defaults: defaults, documentsDirectory: documentsDirectory, fileManager: fileManager) {
            let grade = Grade.legacy
            for key in legacyProgressKeys {
                let scopedKey = grade.storagePrefix + key
                // Never overwrite: if a scoped value exists it's newer than the legacy one.
                guard defaults.object(forKey: scopedKey) == nil,
                      let value = defaults.object(forKey: key) else { continue }
                defaults.set(value, forKey: scopedKey)
            }
            if defaults.object(forKey: selectedGradeKey) == nil {
                defaults.set(grade.rawValue, forKey: selectedGradeKey)
            }
            defaults.set(true, forKey: upgradeNoticeKey)
        }

        defaults.set(currentVersion, forKey: versionKey)
    }

    static func isExistingUser(
        defaults: UserDefaults,
        documentsDirectory: URL,
        fileManager: FileManager
    ) -> Bool {
        if legacyMarkerKeys.contains(where: { defaults.object(forKey: $0) != nil }) {
            return true
        }
        return legacyMediaFolders.contains { folder in
            fileManager.fileExists(atPath: documentsDirectory.appending(path: folder).path(percentEncoded: false))
        }
    }
}
