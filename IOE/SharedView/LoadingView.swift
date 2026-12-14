//
//  LoadingView.swift
//  Ezy English
//
//  Created by Hoang Minh Tien on 14/11/24.
//

import SwiftUI

struct LoadingView: View {
    @StateObject var networkManager = NetworkManager()

    var body: some View {
        Group {
            if !networkManager.isConnected {
                ZStack {
                    Color(.systemBlue)
                        .ignoresSafeArea()
                    VStack {
                        Image(systemName: "wifi.slash")
                            .resizable()
                            .scaledToFit()
                            .frame(width: DeviceType.scaled(180), height: DeviceType.scaled(180))

                        Text("Vui lòng kiểm tra lại kết nối Internet!")
                            .font(.system(size: DeviceType.scaled(25)))
                    }
                    .foregroundStyle(.white)
                    .padding()
                    .offset(y: -20)
                }
            } else {
                PlayfulLoadingView()
            }
        }
    }
}

// MARK: - Playful loading screen

/// Everything is derived from the elapsed time inside a single `TimelineView`,
/// so the animation starts on the very first frame — important because the
/// wait is usually short and kids should see motion immediately.
///
/// Pass `progress` (0...1) to show a progress bar along the bottom, e.g. while
/// a test's media downloads.
struct PlayfulLoadingView: View {
    var progress: Double? = nil

    @State private var startDate = Date()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // @State so the shuffle happens once per appearance. As plain `let`s they were reshuffled
    // every time the parent rebuilt this view (each `progress` tick), swapping the mascot constantly.
    @State private var mascots = ["🐻", "🐰", "🐼", "🦊", "🐸", "🐵", "🐱", "🐧"].shuffled()
    @State private var messages = [
        "Gọi các bạn thú đến lớp... 🐾",
        "Gọt bút chì thật nhọn ✏️",
        "Mở sách ra nào! 📖",
        "Ready, set, go! 🚀",
        "Sắp xong rồi! ⭐️"
    ].shuffled()
    private let letters = Array("Loading")
    private let letterColors: [Color] = [.red, .orange, .yellow, .green, .mint, .blue, .purple]

    /// Seconds for one full hop of the mascot.
    private let hopDuration = 0.6

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            let time = context.date.timeIntervalSince(startDate)

            ZStack {
                LinearGradient(
                    colors: [Color(red: 0.55, green: 0.80, blue: 1.0),
                             Color(red: 0.88, green: 0.78, blue: 1.0)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                FloatingDecorations(time: time)
                    .ignoresSafeArea()

                VStack(spacing: 28) {
                    hoppingMascot(time: time)
                    wavyLoadingWord(time: time)
//                    funMessage(time: time)
                }
                .padding(.horizontal, 24)
                // The mascot and letters are drawn at iPhone sizes; grow them on the big screen.
                .iPadOnly { $0.scaleEffect(DeviceType.layoutScale) }
            }
            .overlay(alignment: .bottom) {
                if let progress {
                    progressBar(progress)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Đang tải")
        .accessibilityValue(progress.map { "\(Int($0 * 100))%" } ?? "")
    }

    // MARK: Progress

    private func progressBar(_ progress: Double) -> some View {
        let clamped = min(max(progress, 0), 1)

        return HStack(spacing: 12) {
            Capsule()
                .fill(.white.opacity(0.6))
                .overlay(alignment: .leading) {
                    GeometryReader { proxy in
                        Capsule()
                            .fill(LinearGradient(colors: [.orange, .pink, .purple],
                                                 startPoint: .leading, endPoint: .trailing))
                            .frame(width: proxy.size.width * clamped)
                            .animation(.easeOut(duration: 0.2), value: clamped)
                    }
                }
                .clipShape(Capsule())
                .frame(height: DeviceType.scaled(14))

            Text("\(Int(clamped * 100))%")
                .font(.system(size: DeviceType.scaled(20), weight: .heavy, design: .rounded))
                .foregroundStyle(.purple)
                .monospacedDigit()
                .frame(minWidth: DeviceType.scaled(56), alignment: .trailing)
        }
        .frame(maxWidth: DeviceType.isIPad ? 600 : 420)
        .padding(.horizontal, 24)
        // iPad: clear the home indicator, which the full-screen loader draws under.
        .padding(.bottom, DeviceType.isIPad ? 40 : 16)
    }

    // MARK: Mascot

    private func hoppingMascot(time: Double) -> some View {
        let phase = (time / hopDuration).truncatingRemainder(dividingBy: 1)
        let lift = sin(phase * .pi)              // 0 on the ground, 1 at the top
        let squash = max(0, 1 - lift * 4)        // only near the ground
        // Swap animal every 3 hops — always while touching the ground.
        let mascotIndex = Int(time / (hopDuration * 3)) % mascots.count

        return VStack(spacing: 0) {
            Text(mascots[mascotIndex])
                .font(.system(size: 110))
                .scaleEffect(x: 1 + 0.18 * squash, y: 1 - 0.18 * squash, anchor: .bottom)
                .rotationEffect(.degrees(sin(time * 2 * .pi / 1.2) * 10))
                .offset(y: -lift * 60)

            Ellipse()
                .fill(.black.opacity(0.15 - 0.08 * lift))
                .frame(width: 100 - 40 * lift, height: 16)
        }
        .frame(height: 210, alignment: .bottom)
    }

    // MARK: "Loading" letters

    private func wavyLoadingWord(time: Double) -> some View {
        HStack(spacing: 2) {
            ForEach(letters.indices, id: \.self) { index in
                let wave = sin(time * 5 - Double(index) * 0.6)
                Text(String(letters[index]))
                    .font(.system(size: 44, weight: .heavy, design: .rounded))
                    .foregroundStyle(letterColors[index % letterColors.count])
                    .shadow(color: .white, radius: 0, x: 2, y: 2)
                    .offset(y: -wave * 10)
                    .scaleEffect(1 + max(0, wave) * 0.15)
            }
            ForEach(0..<3, id: \.self) { dot in
                let bounce = max(0, sin(time * 6 - Double(dot) * 0.8))
                Circle()
                    .fill(.white)
                    .frame(width: 10, height: 10)
                    .offset(y: -bounce * 14)
                    .padding(.leading, 3)
            }
        }
    }

    // MARK: Rotating message

//    private func funMessage(time: Double) -> some View {
//        let index = Int(time / 1.8) % messages.count
//
//        return ZStack {
//            Text(messages[index])
//                .font(.system(size: 20, weight: .semibold, design: .rounded))
//                .foregroundStyle(.purple)
//                .multilineTextAlignment(.center)
//                .padding(.horizontal, 20)
//                .padding(.vertical, 12)
//                .background(.white.opacity(0.85), in: Capsule())
//                .id(index)
//                .transition(.asymmetric(
//                    insertion: .scale(scale: 0.5).combined(with: .opacity),
//                    removal: .opacity
//                ))
//        }
//        .animation(.spring(response: 0.4, dampingFraction: 0.55), value: index)
//    }
}

// MARK: - Floating background stickers

private struct FloatingDecorations: View {
    let time: Double

    private let stickers = ["⭐️", "🎈", "☁️", "🍭", "🌟", "🎵", "🍎", "🦋", "🎈", "⭐️"]

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let travel = size.height + 120

            ForEach(stickers.indices, id: \.self) { index in
                let speed = 35 + Double(index % 4) * 12
                let seed = Double(index) * 137
                let y = size.height + 60 - (time * speed + seed).truncatingRemainder(dividingBy: travel)
                let baseX = (Double(index) + 0.5) / Double(stickers.count) * size.width
                let x = baseX + sin(time * 1.5 + Double(index)) * 18

                Text(stickers[index])
                    .font(.system(size: 26 + CGFloat(index % 3) * 8))
                    .rotationEffect(.degrees(sin(time * 2 + Double(index)) * 15))
                    .opacity(0.75)
                    .position(x: x, y: y)
            }
        }
        .allowsHitTesting(false)
    }
}

#Preview {
    LoadingView()
}

#Preview("With progress") {
    PlayfulLoadingView(progress: 0.42)
}
