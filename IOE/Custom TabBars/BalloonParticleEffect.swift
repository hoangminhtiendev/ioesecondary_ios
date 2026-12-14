//
//  BubbleParticleEffect.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 27/6/26.
//

import SwiftUI

/// Shared coordinate space name used to measure both a tab's tap position and the
/// bubble canvas's own origin. `TabView` bridges to UIKit internally, which can make
/// its subtree disagree with sibling content (like a `safeAreaInset` view) about
/// `.global` coordinates — a named space anchored on their common ancestor sidesteps
/// that entirely, since both sides then measure relative to the exact same view.
enum BubbleCoordinateSpace {
    static let name = "BubbleEffectRoot"
}

/// Fires a new staggered bubble burst from `origin` each time `trigger` is called — e.g. on a bottom-tab tap.
final class BubbleEffectController: ObservableObject {
    @Published private(set) var burstId = 0
    private(set) var origin: CGPoint?

    /// - Parameter origin: Where to burst from, in the `BubbleCoordinateSpace.name` coordinate space.
    func trigger(origin: CGPoint? = nil) {
        self.origin = origin
        burstId += 1
    }
}

private struct BubbleOverlayOriginKey: PreferenceKey {
    static var defaultValue: CGPoint = .zero
    static func reduce(value: inout CGPoint, nextValue: () -> CGPoint) {
        value = nextValue()
    }
}

private struct Bubble {
    let spawnXOffset: CGFloat
    let driftX: CGFloat
    let riseDistance: CGFloat
    let startRadius: CGFloat
    let growthFactor: CGFloat
    let startDelayMs: Double
    let wobbleAmplitude: CGFloat
    let wobbleSpeed: Double
    let startAngleDeg: Double
    let rotationDeltaDeg: Double
    let color: Color
}

/// A staggered burst of hollow, glowing "glass" bubbles that release from
/// `BubbleEffectController.origin`, grow as they float upward with a side-to-side
/// wobble, and fade out — plus a matching bubbling sound. Fires once per
/// `BubbleEffectController.trigger` call and then stops; purely decorative, drawn on
/// top of everything and never touches pointer input.
struct BubbleEffectOverlay: View {
    @ObservedObject var controller: BubbleEffectController

    private static let bubbleCount = 6
    private static let staggerMs: Double = 100
    private static let riseDurationMs: Double = 2500
    private static let burstDurationMs = staggerMs * Double(bubbleCount - 1) + riseDurationMs + 100
    private static let spawnSpread: CGFloat = 60
    private static let driftRange: CGFloat = 90
    private static let riseMin: CGFloat = 550
    private static let riseRange: CGFloat = 100
    private static let fadeInFraction: Double = 0.12
    private static let fadeOutStartFraction: Double = 0.85

    private static let colors: [Color] = [
        .cyan, .blue, .mint, .teal,
        Color(red: 0.4, green: 0.8, blue: 1.0),
        Color(red: 0.6, green: 0.9, blue: 1.0),
        .purple,
        Color(red: 0.5, green: 1.0, blue: 0.9)
    ]

    @State private var active = false
    @State private var bubbles: [Bubble] = []
    @State private var burstOrigin: CGPoint = .zero
    @State private var burstStart: Date = .now
    @State private var overlayOrigin: CGPoint = .zero

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, _ in
                guard active else { return }
                draw(context: context, elapsedMs: timeline.date.timeIntervalSince(burstStart) * 1000)
            }
        }
        .allowsHitTesting(false)
        .ignoresSafeArea()
        .background(
            GeometryReader { proxy in
                Color.clear
                    .preference(key: BubbleOverlayOriginKey.self, value: proxy.frame(in: .named(BubbleCoordinateSpace.name)).origin)
            }
        )
        .onPreferenceChange(BubbleOverlayOriginKey.self) { overlayOrigin = $0 }
        .task(id: controller.burstId) {
            guard controller.burstId > 0 else { return }
            bubbles = Self.randomBubbles()
            let origin = controller.origin ?? .zero
            burstOrigin = CGPoint(x: origin.x - overlayOrigin.x, y: origin.y - overlayOrigin.y)
            burstStart = .now
            active = true
            await SoundManager.instance.playSound(sound: .bubbleSound)
            do {
                try await Task.sleep(for: .milliseconds(Int(Self.burstDurationMs)))
                active = false
            } catch {
                // Cancelled by a newer burst starting — that burst now owns `active`,
                // so this stale task must NOT touch it (that's exactly what caused
                // rapid re-taps to kill the new burst before it could render).
            }
        }
    }

    private func draw(context: GraphicsContext, elapsedMs: Double) {
        for bubble in bubbles {
            let localElapsed = elapsedMs - bubble.startDelayMs
            guard localElapsed >= 0 else { continue }
            let rawT = localElapsed / Self.riseDurationMs
            guard rawT < 1 else { continue }
            let t = Self.easeInOut(rawT)

            let jitter = sin(rawT * 2 * .pi * bubble.wobbleSpeed) * bubble.wobbleAmplitude
            let center = CGPoint(
                x: burstOrigin.x + bubble.spawnXOffset + bubble.driftX * t + jitter,
                y: burstOrigin.y - bubble.riseDistance * t
            )

            let fadeIn = min(max(rawT / Self.fadeInFraction, 0), 1)
            let fadeOut = min(max((1 - rawT) / (1 - Self.fadeOutStartFraction), 0), 1)
            let alpha = min(fadeIn, fadeOut) * 0.9

            let radius = bubble.startRadius * (1 + (bubble.growthFactor - 1) * t)
            let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)

            // Hollow "glass" bubble: transparent center brightening toward a colored
            // rim, plus a stroked outline and a small shimmer highlight that orbits
            // slowly around the rim as the bubble rotates while it rises.
            let gradient = Gradient(stops: [
                .init(color: bubble.color.opacity(0), location: 0),
                .init(color: bubble.color.opacity(0.3 * alpha), location: 0.6),
                .init(color: bubble.color.opacity(0.6 * alpha), location: 1)
            ])
            context.fill(
                Path(ellipseIn: rect),
                with: .radialGradient(gradient, center: center, startRadius: 0, endRadius: radius)
            )
            context.stroke(
                Path(ellipseIn: rect),
                with: .color(bubble.color.opacity(0.8 * alpha)),
                lineWidth: 1.5
            )

            let angleRad = (bubble.startAngleDeg + bubble.rotationDeltaDeg * t) * .pi / 180
            let highlightDistance = radius * 0.4
            let highlightRadius = radius * 0.24
            let highlightCenter = CGPoint(
                x: center.x + cos(angleRad) * highlightDistance,
                y: center.y + sin(angleRad) * highlightDistance
            )
            let highlightRect = CGRect(
                x: highlightCenter.x - highlightRadius,
                y: highlightCenter.y - highlightRadius,
                width: highlightRadius * 2,
                height: highlightRadius * 2
            )
            context.fill(Path(ellipseIn: highlightRect), with: .color(.white.opacity(0.6 * alpha)))
        }
    }

    private static func randomBubbles() -> [Bubble] {
        (0..<bubbleCount).map { i in
            Bubble(
                spawnXOffset: CGFloat.random(in: -spawnSpread...spawnSpread),
                driftX: CGFloat.random(in: -driftRange...driftRange),
                riseDistance: CGFloat.random(in: riseMin...(riseMin + riseRange)),
                startRadius: CGFloat.random(in: 18...36),
                growthFactor: CGFloat.random(in: 1.3...1.6),
                startDelayMs: Double(i) * staggerMs,
                wobbleAmplitude: CGFloat.random(in: 6...14),
                wobbleSpeed: Double.random(in: 2.5...4.0),
                startAngleDeg: Double.random(in: -10...10),
                rotationDeltaDeg: Double.random(in: -120...120),
                color: colors[i % colors.count]
            )
        }
    }

    private static func easeInOut(_ t: Double) -> Double {
        let c = min(max(t, 0), 1)
        return c * c * (3 - 2 * c)
    }
}

extension View {
    func bubbleEffect(controller: BubbleEffectController) -> some View {
        overlay {
            BubbleEffectOverlay(controller: controller)
        }
    }
}
