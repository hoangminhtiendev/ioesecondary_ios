//
//  DeviceType.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 28/4/26.
//
import UIKit
import SwiftUI

struct DeviceType {
    static var isIPad: Bool {
        UIDevice.current.userInterfaceIdiom == .pad
    }
    static var isIPhone: Bool {
        UIDevice.current.userInterfaceIdiom == .phone
    }

    /// Multiplier for the fixed sizes (fonts, buttons, cards) that were tuned on a
    /// landscape iPhone. Exactly 1 on iPhone, so the iPhone layout never changes.
    static var layoutScale: CGFloat {
        isIPad ? 1.4 : 1
    }

    /// `value` on iPhone, scaled up by `layoutScale` on iPad.
    static func scaled(_ value: CGFloat) -> CGFloat {
        value * layoutScale
    }

    /// Room the in-test top bar (timer, question strip, music/exit buttons) takes,
    /// so question content can start below it. The iPad bar is taller and also
    /// sits below the system status bar, which landscape iPhones don't show.
    static var testTopBarInset: CGFloat {
        isIPad ? 110 : 60
    }
}

extension View {
    /// Applies `transform` only on iPad, so the iPhone view stays exactly as it was
    /// (no extra modifiers, not even ones that would override inherited values).
    @ViewBuilder
    func iPadOnly<Content: View>(_ transform: (Self) -> Content) -> some View {
        if DeviceType.isIPad {
            transform(self)
        } else {
            self
        }
    }
}
