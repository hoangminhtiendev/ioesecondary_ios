//
//  UpgradeNoticeView.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 30/10/26.
//

import SwiftUI

/// Shown once to users upgrading from v2.2 (grade 3 only): their purchase and progress
/// stay with grade 3, and the new grades are unlocked separately or with the all-grades
/// unlock. Without it a grade 3 buyer who opens Lớp 1 and sees a lock thinks the
/// purchase was lost.
struct UpgradeNoticeView: View {
    let isGrade3Buyer: Bool
    var availableGrades: [Grade] = GradeStore.availableGrades()
    let onDismiss: () -> Void

    @State private var appeared = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.45).ignoresSafeArea()

            VStack(spacing: DeviceType.scaled(10)) {
                Image(Grade.legacy.logoName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: DeviceType.scaled(52), height: DeviceType.scaled(52))
                Text("Có gì mới?")
                    .font(.system(size: DeviceType.scaled(24), weight: .heavy, design: .rounded))
                    .foregroundStyle(Color(hex: "3B2A7A"))
                Text(UpgradeNoticeView.message(isGrade3Buyer: isGrade3Buyer, available: availableGrades))
                    .font(.system(size: DeviceType.scaled(16), weight: .semibold, design: .rounded))
                    .foregroundStyle(Color(hex: "3B2A7A").opacity(0.85))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Button(action: onDismiss) {
                    Text("Đã hiểu")
                        .font(.system(size: DeviceType.scaled(18), weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, DeviceType.scaled(32))
                        .frame(minHeight: DeviceType.scaled(46))
                        .background(
                            Capsule().fill(LinearGradient(colors: [Color(hex: "38BDF8"), Color(hex: "6D5BD0")],
                                                          startPoint: .leading, endPoint: .trailing))
                        )
                }
                .buttonStyle(.plain)
                .padding(.top, 4)
            }
            .padding(.horizontal, DeviceType.scaled(26))
            .padding(.vertical, DeviceType.scaled(18))
            .frame(maxWidth: DeviceType.scaled(500))
            .background(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(.white)
                    .shadow(color: .black.opacity(0.25), radius: 14, y: 6)
            )
            .padding(16)
            .scaleEffect(appeared ? 1 : 0.9)
            .opacity(appeared ? 1 : 0)
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.75)) { appeared = true }
        }
    }

    /// e.g. "Gói Premium bạn đã mua được giữ nguyên cho Lớp 3. Ứng dụng nay có thêm Lớp 1, 2
    /// (và sắp có Lớp 4, 5), mở khóa riêng từng lớp hoặc theo Trọn bộ."
    static func message(isGrade3Buyer: Bool, available: [Grade]) -> String {
        let kept = isGrade3Buyer
            ? "Gói Premium bạn đã mua được giữ nguyên cho Lớp 3."
            : "Kết quả luyện Lớp 3 của bạn được giữ nguyên."
        let added = available.filter { $0 != .legacy }
        let upcoming = Grade.allCases.filter { !available.contains($0) }
        guard !added.isEmpty else { return kept }
        var news = "Ứng dụng nay có thêm \(list(added))"
        if !upcoming.isEmpty { news += " (và sắp có \(list(upcoming)))" }
        return "\(kept) \(news), mở khóa riêng từng lớp hoặc theo Trọn bộ."
    }

    private static func list(_ grades: [Grade]) -> String {
        "Lớp " + grades.map { "\($0.number)" }.joined(separator: ", ")
    }
}

#Preview {
    UpgradeNoticeView(isGrade3Buyer: true) {}
}
