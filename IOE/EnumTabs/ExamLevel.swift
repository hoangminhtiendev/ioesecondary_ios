//
//  ExamLevel.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 20/3/25.
//

import SwiftUI

/// An IOE exam round. The case gives a level its look (icon, color) and its slot id;
/// which levels a grade has, their names, titles and topic ranges come from that grade's
/// `manifest.json` (see `ViewModel.levels` / `ViewModel.info(for:)`). The raw value is the
/// manifest's level `key`.
enum ExamLevel: String, Identifiable, CaseIterable {
    case school, district, province, national
    var id: Self { self }

    // Score and free-trial key within a grade (storage is prefixed per grade, so grades
    // can reuse the same slots). Grade 3's values are what v2.2 stored progress under.
    var slotId: Int {
        switch self {
        case .school: return 1
        case .district: return 2
        case .province: return 3
        case .national: return 4
        }
    }

    var tabItem: TabItem {
        switch self {
        case .school:
            .init(name: "School", imageName: "grade_school", color: .green)
        case .district:
            .init(name: "District", imageName: "grade_district", color: .orange)
        case .province:
            .init(name: "Province", imageName: "grade_province", color: .purple)
        case .national:
            .init(name: "National", imageName: "grade_national", color: .indigo)
        }
    }
}
