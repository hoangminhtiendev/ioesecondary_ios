//
//  ContentView.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 20/3/25.
//

import SwiftUI

struct StartTab: View {
    @StateObject private var router = Router()
    @StateObject private var triggerParticle = TriggerParicle()
    @StateObject private var bubbleController = BubbleEffectController()
//    @StateObject var viewModel = ViewModel()
    @EnvironmentObject var viewModel: ViewModel
    @State private var  isHidden = false
    var body: some View {
        ZStack {
            TabView (selection: $router.selectedTab){
                ForEach(viewModel.levels){ tab in
                    LevelTestView(level: tab, grade: viewModel.grade)
//                        .tabItem {
//                            Label(tabItem.name, systemImage: tabItem.imageName)
//                        }
                        .tag(tab)
                        .toolbar(.hidden, for: .tabBar)
    //                    .toolbarVisibility(.hidden, for: .tabBar) ios 18
                        .background{
                            if !isHidden{
                                RemoveMoreButton{
                                    isHidden = true
                                }
                            }
                        }

                }
            }
//            .onChange(of: router.selectedTab) { _ in
//                // ✅ Play sound on tab change
//                SoundManager.instance.playSound(sound: .bubbleSound)
//                HapticManager.playSelection()
//            }
            // A fresh set of pages per grade, so no state (a generated test, an alert)
            // carries over from the other grade.
            .id(viewModel.grade)
            .onChange(of: viewModel.grade) { _ in
                // Grade 1 has no National level; land on its first level instead.
                if !viewModel.levels.contains(router.selectedTab) {
                    router.selectedTab = viewModel.levels.first ?? .school
                }
            }
        .environmentObject(router)
        .environmentObject(triggerParticle)
        .environmentObject(viewModel)
        .safeAreaInset(edge: .bottom) {
            // Also hidden while the launch loading screen shows, so it doesn't sit on top of it.
            if !router.hidingTabBar && viewModel.poolsReady {
                CustomTabBar(selectedTab: $router.selectedTab, levels: viewModel.levels, bubbleController: bubbleController)
            }
//            if !router.hidingTabBar{
//                SemiCircleTabBar(selectedTab: $router.selectedTab)
//            }
        }
            if let preloader = router.activeMediaPreloader {
                MediaDownloadOverlay(preloader: preloader)
            }
        }
        .bubbleEffect(controller: bubbleController)
        .coordinateSpace(name: BubbleCoordinateSpace.name)
        .ignoresSafeArea()
//        .onAppear{
//            viewModel.fetchData()
//
//        }

    }
}

/// Covers the whole screen, tab bar included, with the playful animation while a test's media downloads.
private struct MediaDownloadOverlay: View {
    @ObservedObject var preloader: TestMediaPreloader

    var body: some View {
        ZStack {
            if preloader.isDownloading {
                PlayfulLoadingView(progress: preloader.progress)
                    .ignoresSafeArea()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 1.0), value: preloader.isDownloading)
    }
}

#Preview {
    StartTab()
        .environmentObject(ViewModel())
}

class Router: ObservableObject{
    @Published var selectedTab: ExamLevel = .school
    @Published var hidingTabBar: Bool = false
    @Published var callFromTest: Bool = false
    @Published var shouldDismissToRoot: Bool = false
    /// The preloader whose download StartTab covers with the loading screen. Shown here, above
    /// the custom tab bar, because an overlay inside a tab page can't cover the tab bar.
    @Published var activeMediaPreloader: TestMediaPreloader?
    
    func popToRoot() {
        shouldDismissToRoot = true
    }
    
    func resetDismissFlag() {
        shouldDismissToRoot = false
    }
}

class TriggerParicle: ObservableObject{
    /// Bumped on every `celebrate()` call; `FireworksView` fires a new burst each time
    /// this changes (see its `.task(id: burstId)`).
    @Published private(set) var burstId: Int = 0
    /// Where the celebration should burst from, in `AnswerCelebrationCoordinateSpace`.
    /// Nil bursts from the center of the screen instead.
    private(set) var origin: CGPoint?

    /// Fires the correct-answer celebration from `origin` (the tapped answer/submit
    /// button's position), or centered on screen when `origin` is nil.
    func celebrate(origin: CGPoint? = nil) {
        self.origin = origin
        burstId += 1
    }
}
