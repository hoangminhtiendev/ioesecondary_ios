//
//  KidAlert.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 25/10/26.
//

import SwiftUI
import UIKit

// MARK: - Buttons

struct KidAlertButton: Identifiable {
    let id = UUID()
    let title: String
    var icon: String? = nil
    var color: Color = .blue
    var action: () -> Void = {}

    static let ok = KidAlertButton(title: "OK", icon: "hand.thumbsup.fill", color: .green)
}

/// Big, chunky, rounded button that's easy for small fingers to hit.
struct KidButton: View {
    let title: String
    var icon: String? = nil
    let color: Color
    let action: () -> Void

    var body: some View {
        Button {
            SoundManager.instance.playSound(sound: .clickSound)
            action()
        } label: {
            HStack(spacing: 6) {
                if let icon { Image(systemName: icon) }
                Text(title)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .font(.system(size: DeviceType.scaled(18), weight: .heavy, design: .rounded))
            .foregroundStyle(.white)
            .padding(.horizontal, DeviceType.scaled(18))
            .frame(minHeight: DeviceType.scaled(48))
            .background(
                Capsule()
                    .fill(color)
                    .shadow(color: color.opacity(0.8), radius: 0, y: 4)
            )
        }
        .buttonStyle(KidPressStyle())
    }
}

/// Squish-and-sink press feedback shared by the kid-styled buttons.
struct KidPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .offset(y: configuration.isPressed ? 3 : 0)
            .animation(.spring(response: 0.2, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

// MARK: - Card

/// The kid-styled replacement for a system alert: a rounded, colorful card with a
/// big picture on the left (`leading`), a title and message on the right, optional
/// extra content and chunky buttons. Stacks vertically when it doesn't fit side by side.
struct KidAlertView<Leading: View, Extra: View>: View {
    var badge: (text: String, color: Color)? = nil
    let title: String
    var message: String? = nil
    var tint: Color = .blue
    let buttons: [KidAlertButton]
    /// Non-nil lets a tap on the dimmed backdrop close the alert.
    var onBackdropTap: (() -> Void)? = nil
    var celebrate: Bool = false
    @ViewBuilder let leading: () -> Leading
    @ViewBuilder let extra: () -> Extra

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false
    @State private var burstId = 0

    var body: some View {
        ZStack {
            Color.black.opacity(appeared ? 0.45 : 0)
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture { onBackdropTap?() }

            // Too tall for the screen (e.g. stacked layout on a landscape iPhone): scroll instead of clipping.
            ViewThatFits(in: .vertical) {
                card
                ScrollView {
                    card.padding(.vertical, 12)
                }
                .scrollIndicators(.hidden)
            }
            .scaleEffect(appeared ? 1 : 0.6)
            .opacity(appeared ? 1 : 0)
            .padding(16)

            FireworksView(burstId: burstId)
                .ignoresSafeArea()
        }
        // The card has its own light, sunny colors; keep text readable in dark mode.
        .environment(\.colorScheme, .light)
        .task { await playEntrance() }
    }

    private var card: some View {
        VStack(spacing: DeviceType.scaled(10)) {
            if let badge {
                Text(badge.text)
                    .font(.system(size: DeviceType.scaled(17), weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, DeviceType.scaled(16))
                    .padding(.vertical, DeviceType.scaled(6))
                    .background(badge.color, in: .capsule)
            }

            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center, spacing: DeviceType.scaled(24)) {
                    leading()
                    mainColumn
                }
                VStack(spacing: DeviceType.scaled(14)) {
                    leading()
                    mainColumn
                }
            }
        }
        .padding(.horizontal, DeviceType.scaled(24))
        .padding(.vertical, DeviceType.scaled(16))
        .background(
            RoundedRectangle(cornerRadius: DeviceType.scaled(28), style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(red: 1.0, green: 0.98, blue: 0.88),
                                 Color(red: 0.90, green: 0.95, blue: 1.0)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: DeviceType.scaled(28), style: .continuous)
                .strokeBorder(tint.opacity(0.6), lineWidth: DeviceType.scaled(4))
        )
        .shadow(color: .black.opacity(0.25), radius: 16, y: 8)
        // Wide enough for the side-by-side layout of a test result (score + 3 stat chips)
        // on a landscape iPhone; at 600 it fell back to the stacked layout and overflowed.
        .frame(maxWidth: DeviceType.scaled(720))
    }

    private var mainColumn: some View {
        VStack(spacing: DeviceType.scaled(10)) {
            VStack(spacing: 2) {
                Text(title)
                    .font(.system(size: DeviceType.scaled(26), weight: .heavy, design: .rounded))
                    .foregroundStyle(tint)
                if let message {
                    Text(message)
                        .font(.system(size: DeviceType.scaled(16), weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
                }
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)

            extra()

            buttonRows
                .padding(.top, DeviceType.scaled(2))
        }
    }

    // One row when they fit, otherwise two per row.
    private var buttonRows: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: DeviceType.scaled(12)) {
                ForEach(buttons) { kidButton($0) }
            }
            VStack(spacing: DeviceType.scaled(10)) {
                ForEach(Array(stride(from: 0, to: buttons.count, by: 2)), id: \.self) { start in
                    HStack(spacing: DeviceType.scaled(10)) {
                        ForEach(buttons[start..<min(start + 2, buttons.count)]) { kidButton($0) }
                    }
                }
            }
        }
    }

    private func kidButton(_ button: KidAlertButton) -> some View {
        KidButton(title: button.title, icon: button.icon, color: button.color, action: button.action)
    }

    private func playEntrance() async {
        withAnimation(reduceMotion ? .none : .spring(response: 0.45, dampingFraction: 0.7)) {
            appeared = true
        }
        // FireworksView ignores the burstId it first appears with (0), so each
        // increment here is a real burst.
        guard celebrate, !reduceMotion else { return }
        try? await Task.sleep(for: .milliseconds(900))
        for _ in 0..<3 {
            burstId += 1
            try? await Task.sleep(for: .milliseconds(700))
        }
    }
}

extension KidAlertView where Extra == EmptyView {
    init(badge: (text: String, color: Color)? = nil, title: String, message: String? = nil, tint: Color = .blue,
         buttons: [KidAlertButton], onBackdropTap: (() -> Void)? = nil, celebrate: Bool = false,
         @ViewBuilder leading: @escaping () -> Leading) {
        self.init(badge: badge, title: title, message: message, tint: tint, buttons: buttons,
                  onBackdropTap: onBackdropTap, celebrate: celebrate, leading: leading, extra: { EmptyView() })
    }
}

/// A big emoji that gently bobs, used as the picture of simple alerts.
struct KidAlertEmoji: View {
    let emoji: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var bounce = false

    var body: some View {
        Text(emoji)
            .font(.system(size: DeviceType.scaled(64)))
            .offset(y: bounce ? -6 : 0)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true)) {
                    bounce = true
                }
            }
    }
}

// MARK: - Result pieces (shared by practice and test results)

/// Mascot, title and encouragement for a score. Every kid who finishes gets at least one star.
struct ResultTier {
    let stars: Int
    let mascot: String
    let title: String
    let subtitle: String
    let color: Color

    init(correct: Int, total: Int) {
        let ratio = total > 0 ? Double(correct) / Double(total) : 0
        switch ratio {
        case 0.9...:
            self.init(stars: 3, mascot: "🦁", title: "Xuất sắc!", subtitle: "Bạn giỏi quá đi thôi!", color: .orange)
        case 0.6...:
            self.init(stars: 2, mascot: "🐻", title: "Giỏi lắm!", subtitle: "Cố thêm chút nữa là được 3 sao rồi!", color: .blue)
        default:
            self.init(stars: 1, mascot: "🐢", title: "Cố lên nhé!", subtitle: "Xem lại bài để lần sau làm tốt hơn nhé!", color: .purple)
        }
    }

    private init(stars: Int, mascot: String, title: String, subtitle: String, color: Color) {
        self.stars = stars
        self.mascot = mascot
        self.title = title
        self.subtitle = subtitle
        self.color = color
    }
}

/// Bobbing mascot, 3 stars that pop in one by one, and the big score.
struct ResultScoreBadge: View {
    let tier: ResultTier
    let score: Int
    let maxScore: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shownStars = 0

    var body: some View {
        VStack(spacing: DeviceType.scaled(4)) {
            KidAlertEmoji(emoji: tier.mascot)

            HStack(spacing: DeviceType.scaled(6)) {
                ForEach(0..<3, id: \.self) { index in
                    let lit = index < tier.stars && index < shownStars
                    Image(systemName: "star.fill")
                        .font(.system(size: DeviceType.scaled(index == 1 ? 40 : 32)))
                        .foregroundStyle(lit ? Color.yellow : Color.gray.opacity(0.3))
                        .shadow(color: lit ? .orange.opacity(0.6) : .clear, radius: 4)
                        .scaleEffect(lit ? 1 : 0.8)
                        .offset(y: index == 1 ? -6 : 0)
                }
            }

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(score)")
                    .font(.system(size: DeviceType.scaled(44), weight: .heavy, design: .rounded))
                    .foregroundStyle(tier.color)
                Text("/ \(maxScore) điểm")
                    .font(.system(size: DeviceType.scaled(18), weight: .bold, design: .rounded))
                    .foregroundStyle(.secondary)
            }
        }
        .task {
            for star in 1...tier.stars {
                try? await Task.sleep(for: .milliseconds(reduceMotion ? 0 : 280))
                withAnimation(reduceMotion ? .none : .spring(response: 0.3, dampingFraction: 0.45)) {
                    shownStars = star
                }
                SoundManager.instance.playSound(sound: .bubbleSound)
            }
        }
    }
}

/// Colored right / wrong / skipped counts.
struct ResultStatChips: View {
    let correct: Int
    let wrong: Int
    let undone: Int

    var body: some View {
        HStack(spacing: DeviceType.scaled(8)) {
            chip(icon: "checkmark.circle.fill", value: correct, label: "Đúng", color: .green)
            chip(icon: "xmark.circle.fill", value: wrong, label: "Sai", color: .red)
            if undone > 0 {
                chip(icon: "questionmark.circle.fill", value: undone, label: "Chưa làm", color: .gray)
            }
        }
    }

    private func chip(icon: String, value: Int, label: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
            Text("\(value)")
                .fontWeight(.heavy)
            Text(label)
                .fontWeight(.medium)
        }
        .font(.system(size: DeviceType.scaled(15), design: .rounded))
        .foregroundStyle(color)
        .padding(.horizontal, DeviceType.scaled(10))
        .padding(.vertical, DeviceType.scaled(6))
        .background(color.opacity(0.15), in: .capsule)
    }
}

// MARK: - Presentation

/// Shows a kid alert in its own window above everything, like a system alert.
/// An overlay wouldn't do: the detail views sit *under* the status bar overlay
/// and are sometimes inside the hint tray, so an overlay would be clipped or
/// leave the top bar tappable. A separate window also never fights the
/// sheets/full-screen covers that the alert's buttons open.
///
/// There is exactly ONE alert window, created once and never released, and it
/// never becomes key. Creating a key window per alert and freeing it after the
/// fade crashed on device (iOS 27) in `objc_msgSend`: UIKit still messaged the
/// freed window/hosting controller afterwards.
@MainActor
private final class KidAlertWindowHost {
    static let shared = KidAlertWindowHost()

    private var window: UIWindow?
    private var host: UIHostingController<AnyView>?
    /// The modifier currently showing; only it may hide the window.
    private var owner: ObjectIdentifier?

    func show(_ view: AnyView, owner: AnyObject) {
        guard let window = windowForActiveScene(), let host else { return }
        self.owner = ObjectIdentifier(owner)
        // A fresh identity each time, so the entrance animation and star pops replay.
        host.rootView = AnyView(view.id(UUID()))
        // Dismiss the keyboard like a system alert would, without making this window key.
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        window.alpha = 1
        window.isHidden = false
    }

    func hide(owner: AnyObject) {
        guard self.owner == ObjectIdentifier(owner), let window else { return }
        self.owner = nil
        UIView.animate(withDuration: 0.2, animations: { window.alpha = 0 }) { _ in
            // Shown again while fading out: leave it visible.
            guard self.owner == nil else { return }
            window.isHidden = true
            self.host?.rootView = AnyView(EmptyView())
        }
    }

    private func windowForActiveScene() -> UIWindow? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first else {
            return nil
        }
        if let window, window.windowScene === scene { return window }

        let host = UIHostingController(rootView: AnyView(EmptyView()))
        host.view.backgroundColor = .clear
        let newWindow = UIWindow(windowScene: scene)
        newWindow.windowLevel = .alert
        newWindow.backgroundColor = .clear
        newWindow.rootViewController = host
        newWindow.isHidden = true
        window = newWindow
        self.host = host
        return newWindow
    }
}

/// Identity of one `.kidAlert` modifier, so a modifier only hides its own alert.
private final class KidAlertToken {}

/// Everything the alert shows is a closure, evaluated when the alert opens.
/// Plain values went stale: `onChange(of:perform:)` can run with the modifier
/// from *before* the update that flipped `isPresented`, so an answer saved in
/// the same tap as opening the alert wasn't counted yet. Closures that read
/// the view model when the alert appears always see the latest data.
private struct KidAlertModifier<Leading: View, Extra: View>: ViewModifier {
    @Binding var isPresented: Bool
    let badge: () -> (text: String, color: Color)?
    let title: () -> String
    let message: () -> String?
    let tint: () -> Color
    let buttons: () -> [KidAlertButton]
    let dismissOnBackdropTap: Bool
    let celebrate: () -> Bool
    let leading: () -> Leading
    let extra: () -> Extra

    @State private var token = KidAlertToken()

    func body(content: Content) -> some View {
        content
            .onChange(of: isPresented) { show in update(show) }
            .onAppear { if isPresented { update(true) } }
            .onDisappear { KidAlertWindowHost.shared.hide(owner: token) }
    }

    private func update(_ show: Bool) {
        guard show else { KidAlertWindowHost.shared.hide(owner: token); return }
        let isPresented = $isPresented
        let close = { isPresented.wrappedValue = false }
        // Every button closes the alert first, then runs its own action (system alert order).
        let closingButtons = buttons().map { button in
            KidAlertButton(title: button.title, icon: button.icon, color: button.color) {
                close()
                button.action()
            }
        }
        KidAlertWindowHost.shared.show(
            AnyView(KidAlertView(badge: badge(), title: title(), message: message(), tint: tint(), buttons: closingButtons,
                                 onBackdropTap: dismissOnBackdropTap ? close : nil, celebrate: celebrate(),
                                 leading: leading, extra: extra)),
            owner: token
        )
    }
}

extension View {
    /// Kid-friendly replacement for `.alert(_:isPresented:)` with a big emoji picture.
    /// Tapping outside the card closes it.
    /// `title`, `message`, `tint` and `buttons` are read when the alert opens, not when this modifier is built.
    func kidAlert(_ title: @autoclosure @escaping () -> String, isPresented: Binding<Bool>, emoji: String,
                  message: @autoclosure @escaping () -> String? = nil,
                  tint: @autoclosure @escaping () -> Color = .blue,
                  buttons: @autoclosure @escaping () -> [KidAlertButton] = [.ok]) -> some View {
        modifier(KidAlertModifier(isPresented: isPresented, badge: { nil }, title: title, message: message, tint: tint,
                                  buttons: buttons, dismissOnBackdropTap: true, celebrate: { false },
                                  leading: { KidAlertEmoji(emoji: emoji) }, extra: { EmptyView() }))
    }

    /// Kid alert with a custom picture and extra content; must be closed with a button.
    /// Like the simple form, every value is read when the alert opens.
    func kidAlert<Leading: View, Extra: View>(_ title: @autoclosure @escaping () -> String, isPresented: Binding<Bool>,
                                              message: @autoclosure @escaping () -> String? = nil,
                                              badge: @autoclosure @escaping () -> (text: String, color: Color)? = nil,
                                              tint: @autoclosure @escaping () -> Color = .blue,
                                              celebrate: @autoclosure @escaping () -> Bool = false,
                                              buttons: @autoclosure @escaping () -> [KidAlertButton],
                                              @ViewBuilder leading: @escaping () -> Leading,
                                              @ViewBuilder extra: @escaping () -> Extra) -> some View {
        modifier(KidAlertModifier(isPresented: isPresented, badge: badge, title: title, message: message, tint: tint,
                                  buttons: buttons, dismissOnBackdropTap: false, celebrate: celebrate,
                                  leading: leading, extra: extra))
    }
}

#Preview {
    KidAlertView(title: "Bạn chưa chọn ảnh", message: "Hãy chọn một bức ảnh nhé!", tint: .orange,
                 buttons: [.ok]) {
        KidAlertEmoji(emoji: "🖼️")
    }
}
