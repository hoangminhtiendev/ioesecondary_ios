//
//  Thi_Hoc_Ky_Tieng_Anh_Lop_3UITestsLaunchTests.swift
//  Thi Hoc Ky Tieng Anh Lop 3UITests
//
//  Created by Hoang Minh Tien on 20/3/25.
//

import XCTest

final class Thi_Hoc_Ky_Tieng_Anh_Lop_3UITestsLaunchTests: XCTestCase {

    override class var runsForEachTargetApplicationUIConfiguration: Bool {
        true
    }

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testLaunch() throws {
        let app = XCUIApplication()
        app.launch()

        // Insert steps here to perform after app launch but before taking a screenshot,
        // such as logging into a test account or navigating somewhere in the app

        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "Launch Screen"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
