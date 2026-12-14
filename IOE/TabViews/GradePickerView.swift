//
//  GradePickerView.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 29/10/26.
//

import SwiftUI

/// Full-screen "Bé học lớp mấy?" picker: shown on a new user's first launch (no way to
/// skip it) and from the "Đổi lớp" button (closable). Grades whose content isn't in this
/// build show as "Sắp ra mắt"; the others show whether they're unlocked, so a customer who
/// bought one grade sees the lock on the next one before tapping it.
struct GradePickerView: View {
    @ObservedObject var gradeStore: GradeStore
    @ObservedObject var entitlements: EntitlementStore
    var availableGrades: [Grade] = GradeStore.availableGrades()

    @State private var appeared = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: "E0F2FE"), Color(hex: "EDE9FE")],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()

            VStack(spacing: DeviceType.scaled(18)) {
                // The current grade's logo when changing grades; a new user hasn't got one yet.
                if let grade = gradeStore.selectedGrade {
                    Image(grade.logoName)
                        .resizable()
                        .scaledToFit()
                        .frame(width: DeviceType.scaled(80), height: DeviceType.scaled(80))
                        .clipShape(RoundedRectangle(cornerRadius: 7))

                }

                VStack(spacing: 4) {
                    Text("Bé học lớp mấy?")
                        .font(.system(size: DeviceType.scaled(30), weight: .heavy, design: .rounded))
                        .foregroundStyle(Color(hex: "3B2A7A"))
                    Text("Chọn lớp để bắt đầu luyện thi IOE. Có thể đổi lớp bất cứ lúc nào.")
                        .font(.system(size: DeviceType.scaled(16), weight: .semibold, design: .rounded))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }

                HStack(spacing: DeviceType.scaled(12)) {
                    ForEach(Grade.allCases) { grade in
                        GradeCard(
                            grade: grade,
                            isAvailable: availableGrades.contains(grade),
                            isSelected: gradeStore.selectedGrade == grade,
                            status: lockStatus(of: grade)
                        ) {
                            SoundManager.instance.playSound(sound: .topicSelected)
                            HapticManager.playImpact(style: .medium)
                            gradeStore.select(grade)
                        }
                    }
                }
                // Cards with a "Sắp ra mắt" badge are taller; stretch the rest to match.
                .fixedSize(horizontal: false, vertical: true)
                .scaleEffect(appeared ? 1 : 0.9)
                .opacity(appeared ? 1 : 0)
            }
            .padding(.horizontal, 20)
            .frame(maxWidth: DeviceType.isIPad ? 980 : nil)

            if !gradeStore.needsGradePicker {
                Button {
                    gradeStore.cancelChangingGrade()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(Color(hex: "6D5BD0"))
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(.white.opacity(0.9)))
                        .shadow(color: .black.opacity(0.1), radius: 3, y: 1)
                }
                .accessibilityLabel("Đóng")
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                .padding(DeviceType.isIPad ? 24 : 14)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.75)) { appeared = true }
        }
    }

    private func lockStatus(of grade: Grade) -> GradeLockStatus {
        let slotIds = (try? ContentRepository.loadManifest(for: grade))?.levels.map(\.slotId) ?? []
        return .of(isUnlocked: entitlements.isUnlocked(grade),
                   levelSlotIds: slotIds,
                   usedFreeTrialSlotIds: FreeTrialManager.shared(for: grade).usedSlotIds)
    }
}

/// What the grade picker's badge says about a playable grade.
enum GradeLockStatus: Equatable {
    /// "Đã mở khóa": bought (or all grades bought).
    case unlocked
    /// "Dùng thử": not bought, but some level still has its free test.
    case freeTrial
    /// "Chưa mở khóa": not bought and every free test used.
    case locked

    static func of(isUnlocked: Bool, levelSlotIds: [Int], usedFreeTrialSlotIds: Set<Int>) -> Self {
        if isUnlocked { return .unlocked }
        return levelSlotIds.contains { !usedFreeTrialSlotIds.contains($0) } ? .freeTrial : .locked
    }

    var label: String {
        switch self {
        case .unlocked: "Đã mở khóa"
        case .freeTrial: "Dùng thử"
        case .locked: "Chưa mở khóa"
        }
    }

    /// Both locked states show a lock, so a grade bought elsewhere never looks open.
    var icon: String {
        switch self {
        case .unlocked: "checkmark.seal.fill"
        case .freeTrial, .locked: "lock.fill"
        }
    }

    var color: Color {
        switch self {
        case .unlocked: Color(hex: "16A34A")
        case .freeTrial: Color(hex: "EA580C")
        case .locked: Color(hex: "6B7280")
        }
    }
}

private struct GradeCard: View {
    let grade: Grade
    let isAvailable: Bool
    let isSelected: Bool
    let status: GradeLockStatus
    let action: () -> Void

    private var colors: [Color] {
        switch grade {
        case .g1: [Color(hex: "FF9A3C"), Color(hex: "FF5E62")]
        case .g2: [Color(hex: "4ADE80"), Color(hex: "059669")]
        case .g3: [Color(hex: "38BDF8"), Color(hex: "6D5BD0")]
        case .g4: [Color(hex: "F472B6"), Color(hex: "DB2777")]
        case .g5: [Color(hex: "FACC15"), Color(hex: "EA580C")]
        }
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: DeviceType.scaled(8)) {
                Text("\(grade.number)")
                    .font(.system(size: DeviceType.scaled(48), weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(width: DeviceType.scaled(84), height: DeviceType.scaled(84))
                    .background(
                        Circle().fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                    )
                    .shadow(color: colors[1].opacity(0.4), radius: 8, y: 4)

                Text(grade.displayName)
                    .font(.system(size: DeviceType.scaled(20), weight: .heavy, design: .rounded))
                    .foregroundStyle(Color(hex: "3B2A7A"))

                if !isAvailable {
                    Text("Sắp ra mắt")
                        .font(.system(size: DeviceType.scaled(13), weight: .bold, design: .rounded))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(.gray))
                } else {
                    Label(status.label, systemImage: status.icon)
                        .font(.system(size: DeviceType.scaled(12), weight: .bold, design: .rounded))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .foregroundStyle(status.color)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(status.color.opacity(0.12)))
                    if isSelected {
                        Text("Đang học")
                            .font(.system(size: DeviceType.scaled(12), weight: .semibold, design: .rounded))
                            .foregroundStyle(colors[1])
                            .lineLimit(1)
                    }
                }
            }
            // Five grades share one row in iPhone landscape: every card takes an equal
            // share of the width instead of sizing to its own label.
            .padding(.vertical, DeviceType.scaled(14))
            .padding(.horizontal, 6)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(.white)
                    .shadow(color: .black.opacity(0.08), radius: 8, y: 4)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(isSelected ? colors[1] : .clear, lineWidth: 3)
            )
            .opacity(isAvailable ? 1 : 0.55)
        }
        .buttonStyle(.plain)
        .disabled(!isAvailable)
        .accessibilityLabel(isAvailable
            ? "\(grade.displayName), \(status.label)\(isSelected ? ", đang học" : "")"
            : "\(grade.displayName), sắp ra mắt")
    }
}

#Preview {
    GradePickerView(gradeStore: GradeStore(defaults: UserDefaults(suiteName: "preview")!),
                    entitlements: EntitlementStore(defaults: UserDefaults(suiteName: "preview")!))
}
