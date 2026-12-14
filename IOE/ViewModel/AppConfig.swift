//
//  AppConfig.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 23/3/25.
//

import Foundation

enum AppConfig {
    
    // MARK: - Display
    static let gradeLevel = 3          // e.g. 3, 4, 5 …
    static let semester   = 2          // 1 or 2

    static var appTitle: String {
        "Ôn Thi Tiếng Anh HK\(semester) Lớp \(gradeLevel)"
    }
    static var launchWelcome: String {
        "Chào mừng đến với app luyện thi học kỳ môn tiếng Anh lớp \(gradeLevel)"
    }
    static let launchSubtitle = "Bấm vào vòng tròn phía dưới để chọn các chức năng."

    // MARK: - RevenueCat
//    static let revenueCatAPIKey    = "appl_LtcuAAVXnywRoBTUDlUWdzKkboK"
    //appl_HbJBWqTzjrekEcotCDzKaytWwhW IOE3
    //test_RCIpjpOwDVCNLRnSnzaCXsBKKZD test IOE3
    
        static let revenueCatAPIKey    = "appl_HbJBWqTzjrekEcotCDzKaytWwhW" // "test_RCIpjpOwDVCNLRnSnzaCXsBKKZD"//
//1yearPermernant
    static var entitlementName: String = "1yearPermernant"//"pro"//{ "\(appTitle) Pro" }
    static var entitlementIOE1: String = "ioe1Premium"//"pro"//{ "\(appTitle) Pro" }
    static var entitlementIOE2: String = "ioe2Premium"
    static var entitlementIOE4: String = "ioe4Premium"
    static var entitlementIOE5: String = "ioe5Premium"
    
    // MARK: - Random test generation
    // A generated test has `numberOfQuestionsPerTest` questions total, split evenly
    // across the 7 question types (see `TestGenerator`) and arranged as sets of one
    // question of every type each. Each grade's manifest sets its own count
    // (`questionsPerTest`); this is the fallback when it doesn't.
    static let numberOfQuestionsPerTest = 200

    // JSON file names and remote update URLs now live in each grade's
    // Content/grade<N>/manifest.json (see `ContentRepository`).
}
