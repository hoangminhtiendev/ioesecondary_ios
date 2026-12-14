//
//  TrayHelper.swift
//  IOE
//
//  Created by Hoang Minh Tien on 7/3/25.
//

import SwiftUI

struct TrayConfig {
    /// Portion of the screen height the tray should occupy (0...1).
    var heightFraction: CGFloat = 0.5
    var cornerRadius: CGFloat = 30
    var isInteractieDismissDisabled: Bool = false
    var showsDragIndicator: Bool = true
    var backdropOpacity: Double = 0.3
}

extension View {
    /// Presents `content` as a bottom tray occupying `config.heightFraction` of the screen.
    ///
    /// This intentionally does NOT use `.sheet` + `presentationDetents`: the app runs
    /// landscape-only on iPhone, and in a compact-height environment UIKit ignores the
    /// `.medium`/`.fraction` detents and forces the sheet to full height. Instead we present
    /// a `.fullScreenCover` with a clear background and size a bottom panel manually with a
    /// `GeometryReader`, so the height is correct in any orientation. Using a real presentation
    /// (rather than an in-place overlay) keeps `@Environment(\.dismiss)` inside the presented
    /// content working, which `HintView` relies on.
    func systemTrayView<Content: View>(
        _ show: Binding<Bool>,
        config: TrayConfig = .init(),
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        fullScreenCover(isPresented: show) {
            TrayScaffold(show: show, config: config, content: content)
        }
    }
}

private struct TrayScaffold<Content: View>: View {
    @Binding var show: Bool
    let config: TrayConfig
    @ViewBuilder let content: () -> Content

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .bottom) {
                // Dimmed, tap-to-dismiss backdrop over the (visible) content behind.
                Color.black.opacity(config.backdropOpacity)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        if !config.isInteractieDismissDisabled { show = false }
                    }

                // Bottom panel, sized to a fraction of the screen height.
                VStack(spacing: 0) {
                    if config.showsDragIndicator {
                        Capsule()
                            .fill(Color.secondary.opacity(0.5))
                            .frame(width: 40, height: 5)
                            .padding(.vertical, 8)
                    }
                    content()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .frame(width: proxy.size.width,
                       height: proxy.size.height * config.heightFraction)
                .background(
                    UnevenRoundedRectangle(
                        topLeadingRadius: config.cornerRadius,
                        topTrailingRadius: config.cornerRadius
                    )
                    .fill(Color(.systemBackground))
                )
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .ignoresSafeArea()
        .modifier(ClearPresentationBackground())
    }
}

/// Makes the `fullScreenCover` background transparent so the tray floats over the
/// dimmed app. `presentationBackground` is iOS 16.4+, so fall back gracefully below that.
private struct ClearPresentationBackground: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 16.4, *) {
            content.presentationBackground(.clear)
        } else {
            content
        }
    }
}
