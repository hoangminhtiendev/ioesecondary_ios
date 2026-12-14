//
//  LevelTestView.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 20/3/25.
//

import SwiftUI

struct LevelTestView: View {
    @EnvironmentObject var viewModel: ViewModel
    @EnvironmentObject var router: Router
    @EnvironmentObject private var entitlements: EntitlementStore
    @EnvironmentObject private var gradeStore: GradeStore
    @ObservedObject private var scoreManager: TestScoreManager
    @ObservedObject private var freeTrialManager: FreeTrialManager

    @State private var generatedTest: Test?
    @State private var showingTest = false
    @State private var showingParentalGate = false
    @State private var showingPaywall = false
    /// "Xem các lớp khác" on the paywall's thank-you screen: open the grade picker once
    /// the gate sheet is gone (the picker is drawn under presented sheets).
    @State private var browseGradesAfterGate = false
    /// Total rotation (degrees) of the header logo while it flips like a coin.
    @State private var coinSpin = 0.0
    @State private var isFlippingCoin = false
    @StateObject private var mediaPreloader = TestMediaPreloader()
    // A test whose media didn't fully download, kept so "Thử lại"/"Vẫn bắt đầu" act on the same questions.
    @State private var pendingTest: Test?
    @State private var failedDownloadCount = 0
    @State private var showingDownloadFailed = false

    let level: ExamLevel
    let grade: Grade

    init(level: ExamLevel, grade: Grade) {
        self.level = level
        self.grade = grade
        scoreManager = .shared(for: grade)
        freeTrialManager = .shared(for: grade)
    }

    private var isSubscribed: Bool { entitlements.isUnlocked(grade) }
    private var color: Color { level.tabItem.color }
    private var bestScore: TestScore? { scoreManager.getScore(for: level.slotId) }
    private var hasUsedFreeTrial: Bool { freeTrialManager.hasUsedFreeTrial(for: level.slotId) }
    private var isLocked: Bool { !isSubscribed && hasUsedFreeTrial }

    var body: some View {
        NavigationStack {
            Group {
                if !viewModel.poolsReady {
                    LoadingView()
                } else {
                    content
                }
            }
            .navigationDestination(isPresented: $showingTest) {
                if let generatedTest {
                    TestView(test: generatedTest, calledFromReview: false)
                }
            }
            .sheet(isPresented: $showingParentalGate, onDismiss: {
                if browseGradesAfterGate {
                    browseGradesAfterGate = false
                    gradeStore.beginChangingGrade()
                }
            }) {
                ParentalGateView(showingPaywall: $showingPaywall, grade: grade,
                                 onBrowseGrades: { browseGradesAfterGate = true })
                    .environmentObject(entitlements)
            }
            .alert("Không tải được \(failedDownloadCount) tệp", isPresented: $showingDownloadFailed, presenting: pendingTest) { test in
                Button("Thử lại") { prepareAndLaunch(test) }
                Button("Vẫn bắt đầu") { launch(test) }
                Button("Huỷ", role: .cancel) { pendingTest = nil }
            } message: { _ in
                Text("Hãy kiểm tra kết nối mạng. Nếu vẫn bắt đầu, một số hình ảnh hoặc âm thanh có thể không hiển thị.")
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var content: some View {
        VStack(alignment: .center, spacing: DeviceType.isIPad ? 36 : 10) {
            // iPad: center the block on the tall screen instead of leaving it pinned to the top.
            if DeviceType.isIPad {
                Spacer()
            }

//            Circle()
//                .fill(color.opacity(0.12))
//                .frame(width: 110, height: 110)
//                .overlay(
//                    Image(level.tabItem.imageName)
//                        .resizable()
//                        .scaledToFit()
//                        .frame(width: 56, height: 56)
//                )

            VStack(spacing: 8) {
                Text(viewModel.info(for: level)?.displayTitle ?? "\(level.tabItem.name) Test")
                    .font(.system(size: DeviceType.scaled(32), weight: Font.Weight.bold, design: .rounded))
                    .fontWeight(.bold)
                    .foregroundStyle(color)
                Text("Bài thi gồm \(viewModel.questionsPerTest) câu hỏi, bạn cần hoàn thành trong 30 phút.")
                    .font(.system(size: DeviceType.scaled(28), weight: Font.Weight.bold, design: .rounded))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 92)
            }

            // Shown even before the first test: an empty card invites the kid to start.
            TestProgressCard(score: bestScore, color: color)

//            Spacer()

            announcementOrLock

            if !isLocked {
                startButton
                    .padding(.bottom, 40)
            }
            Spacer()

        }
        // iPad: keep the text and start button a readable width instead of spanning the whole screen.
        .frame(maxWidth: DeviceType.isIPad ? 720 : nil)
        .padding(.horizontal, 50)
        .padding(.top, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(color.opacity(0.06).ignoresSafeArea())
        .overlay(alignment: .topLeading){
            Button{
                flipCoinThenChangeGrade()
            }
            label:{
                BouncingLogo(imageName: grade.logoName, size: DeviceType.scaled(80))
                    // Spins around the vertical axis like a coin when tapped.
                    .rotation3DEffect(.degrees(coinSpin), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
                    .padding(.top, 10)
                    .padding(.leading, DeviceType.isIPad ? 24 : 0)
            }
           

        }
        .overlay(alignment: .topTrailing) {
            ChangeGradeButton(grade: grade, color: color) {
//                SoundManager.instance.playSound(sound: .topicSelected)
                HapticManager.playImpact(style: .light)
                flipCoinThenChangeGrade()

//                gradeStore.beginChangingGrade()
            }
            .padding(.top, 10)
            .padding(.trailing, DeviceType.isIPad ? 24 : 0)
        }
    }

    @ViewBuilder
    private var announcementOrLock: some View {
        if isSubscribed {
            EmptyView()
        } else if !hasUsedFreeTrial {
            HStack(spacing: 8) {
                Image(systemName: "gift.fill")
                Text("Thi thử miễn phí lần đầu tiên!")
                    .fontWeight(.semibold)
            }
            .font(DeviceType.isIPad ? .title3 : .subheadline)
            .foregroundStyle(.white)
            .padding(.horizontal, DeviceType.scaled(16))
            .padding(.vertical, DeviceType.scaled(10))
            .background(
                Capsule().fill(
                    LinearGradient(colors: [.orange, .pink], startPoint: .leading, endPoint: .trailing)
                )
            )
        } else {
            Button {
                SoundManager.instance.playSound(sound: .topicSelected)
                HapticManager.playImpact(style: .medium)
                showingParentalGate = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "lock.fill")
                    Text("Mở khóa để tiếp tục")
                        .fontWeight(.semibold)
                }
                .font(DeviceType.isIPad ? .title3 : .subheadline)
                .foregroundStyle(.white)
                .padding(.horizontal, DeviceType.scaled(16))
                .padding(.vertical, DeviceType.scaled(10))
                .background(
                    Capsule().fill(
                        LinearGradient(colors: [.blue, .purple], startPoint: .leading, endPoint: .trailing)
                    )
                )
            }
        }
    }

    private var startButton: some View {
        Button {
            startTest()
        } label: {
            HStack {
                if mediaPreloader.isDownloading {
                    ProgressView()
                        .tint(.white)
                    Text("Đang tải dữ liệu… \(Int(mediaPreloader.progress * 100))%")
                        .fontWeight(.bold)
                        .monospacedDigit()
                } else {
                    Image(systemName: "play.fill")
                    Text("Bắt đầu thi")
                        .fontWeight(.bold)
                }
            }
            .font(DeviceType.isIPad ? .title : .title3)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, DeviceType.scaled(16))
            .background {
                if mediaPreloader.isDownloading {
                    // The button itself becomes the progress bar while media downloads.
                    Capsule()
                        .fill(color.opacity(0.35))
                        .overlay(alignment: .leading) {
                            GeometryReader { proxy in
                                Capsule()
                                    .fill(color)
                                    .frame(width: proxy.size.width * mediaPreloader.progress)
                                    .animation(.easeOut(duration: 0.2), value: mediaPreloader.progress)
                            }
                        }
                        .clipShape(Capsule())
                } else {
                    Capsule().fill(isLocked ? Color.gray : color)
                }
            }
        }
        .disabled(mediaPreloader.isDownloading)
        .disabled(isLocked)
        .padding(.horizontal, 20)
    }

    /// Header logo: spin like a coin, let it "drop" with a clink, and only then open the grade picker.
    private func flipCoinThenChangeGrade() {
        guard !isFlippingCoin else { return }
        isFlippingCoin = true
        HapticManager.playImpact(style: .light)
        withAnimation(.easeOut(duration: 0.8)) { coinSpin += 360 * 3 }
        Task {
            try? await Task.sleep(for: .seconds(0.6))
            SoundManager.instance.playCoinDrop()
            HapticManager.playImpact(style: .medium)
            try? await Task.sleep(for: .seconds(0.5))
            gradeStore.beginChangingGrade()
            isFlippingCoin = false
        }
    }

    private func startTest() {
        SoundManager.instance.playSound(sound: .topicSelected)
        HapticManager.playImpact(style: .medium)
        prepareAndLaunch(TestGenerator.makeTest(for: level, viewModel: viewModel))
    }

    /// Starts `test` straight away if all its images/audio are already on disk;
    /// otherwise downloads the missing ones first (the start button shows progress).
    private func prepareAndLaunch(_ test: Test) {
        let missing = mediaPreloader.missingItems(for: test)
        guard !missing.isEmpty else {
            launch(test)
            return
        }
        // Hide the custom tab bar before the loading screen appears, synchronously: waiting for
        // `isDownloading` to flip (it does so inside the Task) leaves it visible for a frame or more.
        // On success it stays hidden — TestView keeps it hidden; on failure it's shown again below.
        router.hidingTabBar = true
        // StartTab draws the loading screen above the tab bar while this preloader downloads.
        router.activeMediaPreloader = mediaPreloader
        // A happy loop on every download, independent of the in-test music switch.
        BackgroundMusicManager.shared.play(fileName: "LoadingJingle", fileExtension: "m4a", volume: 0.35, fadeInDuration: 0)
        Task {
            let failed = await mediaPreloader.download(missing)
            if failed.isEmpty {
                // Fade out alongside the loading screen instead of cutting off at 100%.
                BackgroundMusicManager.shared.fadeOut(ifPlaying: "LoadingJingle", duration: 1.5)
                launch(test)
            } else {
                BackgroundMusicManager.shared.stop(ifPlaying: "LoadingJingle")
                router.hidingTabBar = false
                pendingTest = test
                failedDownloadCount = failed.count
                showingDownloadFailed = true
            }
        }
    }

    private func launch(_ test: Test) {
        // Only use up the free trial once the test actually opens, not when a download fails.
        if !isSubscribed {
            freeTrialManager.markFreeTrialUsed(for: level.slotId)
        }
        pendingTest = nil
        generatedTest = test
        showingTest = true
    }
}

#Preview {
    LevelTestView(level: .school, grade: .g3)
        .environmentObject(EntitlementStore())
        .environmentObject(GradeStore())
        .environmentObject(ViewModel())
        .environmentObject(Router())
        .environmentObject(TriggerParicle())
}

/// The circular grade logo breathing: one smooth, perfectly even "in, out" swell per cycle with no
/// pause, so the rhythm never changes. Only `scaleEffect` is used, so layout never changes.
private struct BouncingLogo: View {
    let imageName: String
    let size: CGFloat

    private let period = 1.5 // seconds per full breath (in + out)
    private let amount = 0.12 // how much bigger the logo gets at full "in"
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var logo: some View {
        Image(imageName)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .clipShape(.circle)
    }

    var body: some View {
        if reduceMotion {
            logo
        } else {
            TimelineView(.animation) { context in
                let t = context.date.timeIntervalSinceReferenceDate
                // Cosine eased 0 → 1 → 0, evenly paced forever.
                let breath = (1 - cos(2 * .pi * t / period)) / 2
                logo.scaleEffect(1 + amount * breath)
            }
            .frame(width: size, height: size)
        }
    }
}

/// The circular grade logo rippling like a flag in the wind. The image is cut into thin vertical
/// strips; each strip bobs up and down on a travelling sine wave. The left edge (the "flagpole")
/// stays put and the swing grows towards the right. Layout size never changes: strips only use
/// `offset`, so the surrounding header looks exactly the same as with a static image.
private struct WavingFlagLogo: View {
    let imageName: String
    let size: CGFloat

    private let stripCount = 28
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var logo: some View {
        Image(imageName)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .clipShape(.circle)
    }

    var body: some View {
        if reduceMotion {
            logo
        } else {
            TimelineView(.animation) { context in
                waving(at: context.date.timeIntervalSinceReferenceDate)
            }
            .frame(width: size, height: size)
        }
    }

    private func waving(at time: TimeInterval) -> some View {
        let stripWidth = size / CGFloat(stripCount)
        let overlap: CGFloat = 0.5 // hides hairline seams between strips
        return HStack(spacing: -overlap) {
            ForEach(0..<stripCount, id: \.self) { index in
                let progress = Double(index) / Double(stripCount - 1)
                let phase = time * 4.0 - progress * 2 * .pi * 1.2
                logo
                    .offset(x: -CGFloat(index) * stripWidth)
                    .frame(width: stripWidth + overlap, height: size, alignment: .leading)
                    .clipped()
                    .brightness(cos(phase) * 0.06 * progress) // light/shadow on the folds
                    .offset(y: CGFloat(sin(phase) * progress) * size * 0.07)
            }
        }
        .frame(width: size, height: size, alignment: .leading)
    }
}

/// Chunky "(3) Lớp 3 · Đổi lớp 🔄" button in the level screen's header: a big grade-number
/// badge the kid can recognise at a glance, on the same 3D capsule as `KidButton`.
private struct ChangeGradeButton: View {
    let grade: Grade
    let color: Color
    let action: () -> Void

    @State private var spin = 0.0

    var body: some View {
        Button {
            // A quick spin of the swap arrows so the tap feels answered before the picker opens.
            withAnimation(.spring(response: 0.45, dampingFraction: 0.6)) { spin += 180 }
            action()
        } label: {
            HStack(spacing: DeviceType.scaled(8)) {
                Text("\(grade.number)")
                    .font(.system(size: DeviceType.scaled(20), weight: .black, design: .rounded))
                    .foregroundStyle(color)
                    .frame(width: DeviceType.scaled(30), height: DeviceType.scaled(30))
                    .background(Circle().fill(.white))

                VStack(alignment: .leading, spacing: 0) {
                    Text(grade.displayName)
                        .font(.system(size: DeviceType.scaled(11), weight: .bold, design: .rounded))
                        .opacity(0.9)
                    Text("Đổi lớp")
                        .font(.system(size: DeviceType.scaled(15), weight: .heavy, design: .rounded))
                }

                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.system(size: DeviceType.scaled(15), weight: .heavy))
                    .rotationEffect(.degrees(spin))
            }
            .foregroundStyle(.white)
            .lineLimit(1)
            .padding(.leading, DeviceType.scaled(5))
            .padding(.trailing, DeviceType.scaled(12))
            .padding(.vertical, DeviceType.scaled(5))
            .background(
                Capsule()
                    .fill(LinearGradient(colors: [color.opacity(0.85), color],
                                         startPoint: .top, endPoint: .bottom))
                    .shadow(color: color.opacity(0.8), radius: 0, y: 4)
            )
            .overlay(Capsule().strokeBorder(.white.opacity(0.6), lineWidth: 2))
        }
        .buttonStyle(KidPressStyle())
        .accessibilityLabel("Đổi lớp, đang học \(grade.displayName)")
    }
}
