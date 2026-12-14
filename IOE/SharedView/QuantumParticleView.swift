//
//  QuantumParticleView.swift
//  IOE
//
//  Created by Hoang Minh Tien on 10/3/25.
//

import SwiftUI

struct QuantumParticleView: View {
    var body: some View {
        QuantumParticles()
            .preferredColorScheme(.light)
            .background(.blue)
    }
}

struct QuantumParticles: View {
    @State private var particles: [QuantumParticle] = []//[QuantumParticle].init(repeating: 10, count: 10)
    
    var body: some View {
        TimelineView(.animation){timeline in
            Canvas{ context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate
                for particle in particles {
                    let angle = time * particle.speed
                    let x = particle.orgin.x + cos(angle) * particle.radius
                    let y = particle.orgin.y + sin(angle) * particle.radius
                    context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 10, height: 10)), with: .color(particle.color))
                }
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now())
            {
                for _ in 0 ... 10{
                    particles.append(QuantumParticle())
                }
            }
        }
    }
}

struct QuantumParticle {
    let orgin = CGPoint(x: CGFloat.random(in: 10...30), y: CGFloat.random(in: 10...30))
    let radius = CGFloat.random(in: 10...50)
    let speed = Double.random(in: 5...10)
    let color = Color(hue: Double.random(in: 0...1), saturation: 1, brightness: 1)
    
}


// MARK: - Correct-answer celebration
//
// Ported from the Android app's CelebrationOverlay.kt: a radial confetti burst that
// expands outward from the tapped answer, arcs under gravity, and fades out — all
// particles sharing one fixed-duration animation instead of each tracking its own
// independent lifetime the way the previous version did.

/// Shared coordinate space used to measure both an answer widget's tap position and the
/// celebration overlay's own origin, so a burst drawn in the overlay's local coordinate
/// space lines up with the answer the kid actually tapped — mirrors the Android version's
/// use of `onGloballyPositioned`/`positionInRoot` for the same purpose.
enum AnswerCelebrationCoordinateSpace {
    static let name = "AnswerCelebrationRoot"
}

extension View {
    /// Tracks this view's center, in `AnswerCelebrationCoordinateSpace`, into `origin` —
    /// attach to a submit button so a correct-answer celebration can burst from wherever
    /// the kid actually tapped.
    ///
    /// Uses `.onGeometryChange` rather than a `PreferenceKey`: a `PreferenceKey`'s
    /// `reduce` also runs (with the key's default value) for every sibling in the same
    /// subtree that doesn't set the preference, and on this button that default
    /// consistently arrived at `.onPreferenceChange` *after* the real measurement,
    /// clobbering it back to `.zero`. `.onGeometryChange` reports straight into the
    /// binding with no reduction step to race.
    func trackAnswerOrigin(into origin: Binding<CGPoint?>) -> some View {
        onGeometryChange(for: CGRect.self) { proxy in
            proxy.frame(in: .named(AnswerCelebrationCoordinateSpace.name))
        } action: { frame in
            origin.wrappedValue = CGPoint(x: frame.midX, y: frame.midY)
        }
    }

    /// Same as `trackAnswerOrigin(into:)`, keyed by `id` — attach to each answer choice
    /// in a list so the celebration can burst from the specific choice tapped.
    func trackAnswerOrigin(id: Int, into origins: Binding<[Int: CGPoint]>) -> some View {
        onGeometryChange(for: CGRect.self) { proxy in
            proxy.frame(in: .named(AnswerCelebrationCoordinateSpace.name))
        } action: { frame in
            origins.wrappedValue[id] = CGPoint(x: frame.midX, y: frame.midY)
        }
    }
}

private let fireworkColors: [Color] = [
    Color(red: 1.00, green: 0.788, blue: 0.235),  // gold
    Color(red: 1.00, green: 0.420, blue: 0.420),  // coral
    Color(red: 0.306, green: 0.804, blue: 0.769), // teal
    Color(red: 0.424, green: 0.361, blue: 0.906), // violet
    Color(red: 0.180, green: 0.800, blue: 0.443), // green
    Color(red: 1.00, green: 0.624, blue: 0.110),  // orange
]

private let fireworkParticleCount = 42
private let fireworkBurstDuration: TimeInterval = 0.65
private let fireworkMinRadius: CGFloat = 6
private let fireworkRadiusRange: CGFloat = 10
private let fireworkMinSpeed: CGFloat = 90
private let fireworkSpeedRange: CGFloat = 140
private let fireworkGravity: CGFloat = 90

// A particle representing a fragment of the correct-answer celebration burst.
struct FireworkParticle: Identifiable {
    let id = UUID()
    let angle: Double      // Randomized direction, in radians.
    let speed: CGFloat     // Points travelled per second along `angle`.
    let color: Color
    let radius: CGFloat

    init() {
        angle = Double.random(in: 0...(2 * .pi))
        speed = CGFloat.random(in: fireworkMinSpeed...(fireworkMinSpeed + fireworkSpeedRange))
        color = fireworkColors.randomElement()!
        radius = CGFloat.random(in: fireworkMinRadius...(fireworkMinRadius + fireworkRadiusRange))
    }
}

/// A confetti burst that fires each time `burstId` changes, from `origin` (in
/// `AnswerCelebrationCoordinateSpace`, falling back to this view's own center when
/// `origin` is nil) — positive feedback for a correct answer. Always mounted (unlike an
/// `if trigger { FireworksView(...) }`-style conditional view, whose mount/unmount timing
/// against `StatusView`'s own frequent re-renders left the burst racing its own teardown
/// and the `Canvas` never seeing the particles set moments earlier) and driven by
/// `.task(id:)`, mirroring `BubbleEffectOverlay` — the same pattern already used
/// reliably for the tab-bar bubble burst. Purely decorative: it never attaches pointer
/// input, so it can't block taps on whatever's underneath.
struct FireworksView: View {
    let burstId: Int
    var origin: CGPoint? = nil

    @State private var particles: [FireworkParticle] = []
    @State private var burstStart: Date = .now
    @State private var overlayOrigin: CGPoint = .zero
    // `TriggerParicle` (and its `burstId`) lives once at the app root, so a freshly
    // mounted FireworksView — e.g. right after navigating into a brand new lesson from
    // TopicSlideView — starts out with whatever nonzero `burstId` a PREVIOUS lesson last
    // left behind, not 0. Without this flag, `.task(id:)`'s very first firing (for that
    // inherited, stale id) would replay someone else's old celebration on screen. Once
    // that first firing is skipped, only a genuine new `celebrate()` call made while
    // this view is already alive — a real .task(id:) restart — goes on to fire a burst.
    @State private var hasProcessedInitialBurstId = false

    var body: some View {
        TimelineView(.animation) { timeline in
            // Deliberately no early `return`/`guard` here based on `@State` — on this
            // SDK, an early return in a Canvas closure whose condition reads `@State`
            // reliably suppressed the *entire* draw call on later frames, even on ticks
            // where the guard didn't fire (confirmed by bisecting against a Canvas with
            // zero early-return control flow, which always rendered fine). Looping over
            // `particles` is naturally a no-op when it's empty, so no guard is needed.
            Canvas { context, size in
                let t = min(max(timeline.date.timeIntervalSince(burstStart) / fireworkBurstDuration, 0), 1)
                let fade = 1 - t
                let center: CGPoint
                if let origin {
                    center = CGPoint(x: origin.x - overlayOrigin.x, y: origin.y - overlayOrigin.y)
                } else {
                    center = CGPoint(x: size.width / 2, y: size.height * 0.4)
                }
                for particle in particles {
                    let dist = particle.speed * CGFloat(t)
                    let fall = fireworkGravity * CGFloat(t * t)
                    let x = center.x + cos(particle.angle) * dist
                    let y = center.y + sin(particle.angle) * dist + fall
                    let rect = CGRect(x: x - particle.radius, y: y - particle.radius, width: particle.radius * 2, height: particle.radius * 2)
                    context.opacity = fade
                    context.fill(Path(ellipseIn: rect), with: .color(particle.color))
                }
            }
        }
        .allowsHitTesting(false)
        .onGeometryChange(for: CGPoint.self) { proxy in
            proxy.frame(in: .named(AnswerCelebrationCoordinateSpace.name)).origin
        } action: { newOrigin in
            overlayOrigin = newOrigin
        }
        .task(id: burstId) {
            guard hasProcessedInitialBurstId else {
                hasProcessedInitialBurstId = true
                return
            }
            guard burstId > 0 else { return }
            particles = (0..<fireworkParticleCount).map { _ in FireworkParticle() }
            burstStart = .now
            do {
                try await Task.sleep(for: .seconds(fireworkBurstDuration))
                particles = []
            } catch {
                // Cancelled by a newer burst starting — that burst now owns the state,
                // so this stale task must NOT touch it.
            }
        }
    }
}

struct Star: Shape {
    var points: Int = 5

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        let innerRadius = radius * 0.5
        let angleIncrement = .pi / CGFloat(points)
        let startAngle = -CGFloat.pi / 2
        
        var angle = startAngle
        for i in 0..<(points * 2) {
            let pointRadius = (i % 2 == 0) ? radius : innerRadius
            let x = center.x + cos(angle) * pointRadius
            let y = center.y + sin(angle) * pointRadius
            if i == 0 {
                path.move(to: CGPoint(x: x, y: y))
            } else {
                path.addLine(to: CGPoint(x: x, y: y))
            }
            angle += angleIncrement
        }
        path.closeSubpath()
        return path
    }
}

#Preview {
    FireworksView(burstId: 1)
}
