//
//  StatusView.swift
//  IOE
//
//  Created by Hoang Minh Tien on 4/2/25.
//

import SwiftUI

struct StatusView<TopCenter: View>: ViewModifier {
    let timeRemaining:  Int?
    let score: Int?
//    let questions: [Question]
    let keyboardHeight: CGFloat
    @Binding var currentQuestionIndex: Int
    let numberOfQuestions: Int
    @AppStorage("showHintAfterSubmit") var showHintAfterSubmit = true
    @Environment(\.dismiss) private var dismiss
 
    @State private var showHintMessage: Bool = false
    @State private var confirmExit: Bool = false
    @State private var trigger: Bool = false
    @EnvironmentObject var triggerParticle: TriggerParicle
    @EnvironmentObject var questionViewModel: ViewModel
    let calledFromTest: Bool
    
    // Background music control — shared across every screen via AppStorage,
    // so toggling it on one screen keeps it set on the next.
    @AppStorage("playMusic") var playMusic: Bool = true
    let showMusicButton: Bool
    @Environment(\.scenePhase) var scenePhase
    @Binding var showFinishConfirmation: Bool
    // Optional view placed between the status (left) and the buttons (right),
    // e.g. TopQuestionScrollView, so they share one layout and never overlap.
    let topCenter: TopCenter
    // Shows the key button for answered questions; nil hides it.
    let onShowHint: (() -> Void)?
    @State private var hintTapCount = 0

   
    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                topBar
            }
            .overlay{
                FireworksView(burstId: triggerParticle.burstId, origin: triggerParticle.origin)
            }
            .overlay(alignment: .bottomLeading) {
                if let onShowHint,
                   questionViewModel.answeredQuestions.indices.contains(currentQuestionIndex),
                   questionViewModel.answeredQuestions[currentQuestionIndex] != nil {
                    HintKeyButton {
                        hintTapCount += 1
                        onShowHint()
                    }
                    .softImpactFeedback(trigger: hintTapCount)
                    .padding(.leading, DeviceType.isIPad ? 28 : 16)
                    .padding(.bottom, DeviceType.isIPad ? 28 : 16)
                    .transition(.scale.combined(with: .opacity))
                }
            }
            .coordinateSpace(name: AnswerCelebrationCoordinateSpace.name)
            .ignoresSafeArea()
            .onAppear {
                // Start background music if enabled
                if showMusicButton && playMusic {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        BackgroundMusicManager.shared.play(fileName: "Musicgame1", volume: 0.3)
                    }
                }
            }
            .onDisappear {
                // Stop background music when view disappears
                if showMusicButton {
                    BackgroundMusicManager.shared.stop()
                }
            }
            .onChange(of: playMusic) { newValue in
                if showMusicButton {
                    if newValue {
                        BackgroundMusicManager.shared.play(fileName: "Musicgame1", volume: 0.3)
                    } else {
                        BackgroundMusicManager.shared.pause()
                    }
                }
            }
            .onChange(of: scenePhase) { newScenePhase in
                if showMusicButton {
                    if newScenePhase == .inactive || newScenePhase == .background {
                        BackgroundMusicManager.shared.pause()
                    } else {
                        if playMusic {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                                BackgroundMusicManager.shared.play(fileName: "Musicgame1", volume: 0.3)
                            }
                        }
                    }
                }
            }
            // Staying is the first (green) button: we'd rather the kid finish.
            .kidAlert("Chưa xong đâu!", isPresented: $confirmExit, emoji: "🙈",
                      message: "Còn \(checkComplete()) câu chưa làm. Cố làm nốt nhé!", tint: .orange,
                      buttons: [
                        KidAlertButton(title: "Làm tiếp", icon: "pencil", color: .green),
                        KidAlertButton(title: "Thoát", icon: "door.left.hand.open", color: .orange) {
                            dismiss()
                        }
                      ])
            .toast(isShowing: $showHintMessage, message: showHintAfterSubmit ? "Hiện đáp án" : "Tắt đáp án", duration: 2)
    }
    // Status, center slot (e.g. TopQuestionScrollView) and buttons always share
    // one row. Status and buttons keep their full size; the center slot gets
    // whatever width is left between them.
    private var topBar: some View {
        HStack(alignment: .center, spacing: 8) {
            leadingStatus
                .fixedSize()
            topCenter
                .frame(maxWidth: .infinity)
            trailingButtons
                .fixedSize()
        }
        .padding(.horizontal, DeviceType.isIPad ? 24 : 15)
        // The bar ignores the safe area; on iPad that would put it under the system status bar.
        .padding(.top, DeviceType.isIPad ? 30 : 15)
    }

    @ViewBuilder
    private var leadingStatus: some View {
        if calledFromTest, let timeRemaining {
            HStack(spacing: 2) {
                // The grade this test belongs to ("IOE 1" / "IOE 3").
                Image(questionViewModel.grade.logoName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: DeviceType.scaled(45), height: DeviceType.scaled(45))
                    .clipShape(.circle)
                TimeRemainingView(text: "Time Remaining", value: timeRemaining)
//                if let score {
//                    ScoreView(text: "Score", value: score, total: numberOfQuestions)
//                }
            }
        }
    }

    private var trailingButtons: some View {
        HStack(alignment: .top, spacing: 15) {
            if showMusicButton {
                Button {
                    playMusic.toggle()
                } label: {
                    Image(playMusic ? "unmuteNote" : "muteNote")
                        .resizable()
                        .scaledToFit()
                        .frame(width: DeviceType.scaled(50), height: DeviceType.scaled(50))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .overlay {
                            Color(red: 0.7, green: 0.5, blue: 0.3).opacity(playMusic ? 0 : 0.3)
                        }
                }
            }

//            Button {
//                showHintMessage = true
//                showHintAfterSubmit.toggle()
//            } label: {
//                Image(showHintAfterSubmit ? "showHint" : "hideHint")
//                    .resizable()
//                    .scaledToFit()
//                    .frame(width: 50, height: 50)
//                    .clipShape(RoundedRectangle(cornerRadius: 10))
//                    .overlay {
//                        Color(red: 0.7, green: 0.5, blue: 0.3).opacity(showHintAfterSubmit ? 0 : 0.3)
//                    }
//            }

            Button {
                if checkComplete() > 0 {
                    if !questionViewModel.isTimeOver {
                        confirmExit.toggle()
                    } else {
                        questionViewModel.isTimeOver = false
                        dismiss()
                    }
                } else {
                    questionViewModel.isTimeOver = false
                    dismiss()
                }
            } label: {
                Image("exit")
                    .resizable()
                    .scaledToFit()
                    .frame(width: DeviceType.scaled(50), height: DeviceType.scaled(50))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
        .padding(5)
    }

    func checkComplete() -> Int{
        let answered = questionViewModel.answeredQuestions.filter {$0 == nil }
        return answered.count
    }
}
extension View{
    func showStatus(timeRemaining:  Int?, score: Int?, numberOfQuestions: Int, keyboardHeight: CGFloat, currentQuestionIndex: Binding<Int>, calledFromTest: Bool,
                    showMusicButton: Bool = false, showFinishConfirmation: Binding<Bool> = .constant(true), onShowHint: (() -> Void)? = nil) -> some View{
        showStatus(timeRemaining: timeRemaining, score: score, numberOfQuestions: numberOfQuestions, keyboardHeight: keyboardHeight, currentQuestionIndex: currentQuestionIndex, calledFromTest: calledFromTest,
                   showMusicButton: showMusicButton, showFinishConfirmation: showFinishConfirmation, onShowHint: onShowHint) {
            EmptyView()
        }
    }

    func showStatus<TopCenter: View>(timeRemaining:  Int?, score: Int?, numberOfQuestions: Int, keyboardHeight: CGFloat, currentQuestionIndex: Binding<Int>, calledFromTest: Bool,
                                     showMusicButton: Bool = false, showFinishConfirmation: Binding<Bool> = .constant(true), onShowHint: (() -> Void)? = nil,
                                     @ViewBuilder topCenter: () -> TopCenter) -> some View{
        modifier(StatusView(timeRemaining: timeRemaining, score: score, keyboardHeight: keyboardHeight, currentQuestionIndex: currentQuestionIndex, numberOfQuestions: numberOfQuestions, calledFromTest: calledFromTest,
                            showMusicButton: showMusicButton, showFinishConfirmation: showFinishConfirmation, topCenter: topCenter(), onShowHint: onShowHint))
    }
}

//#Preview ("Nontest"){
////    ContentView(questionViewModel: QuestionViewModel())
//    Text("Hello")
//        .frame(maxWidth: .infinity, maxHeight: .infinity)
//        .showStatus( numberOfQuestions: 10, keyboardHeight: 0, currentQuestionIndex: .constant(0), calledFromTest: true, playMusic: .constant(true),
//                    showMusicButton: true)
//        .environmentObject(TriggerParicle())
//        .environmentObject(ViewModel())
//}

#Preview ("Test"){
//    ContentView(questionViewModel: QuestionViewModel())
    Text("Hello")
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .showStatus(timeRemaining: 19, score: 12, numberOfQuestions: 10, keyboardHeight: 0, currentQuestionIndex: .constant(0), calledFromTest: true,
                    showMusicButton: true)
        .environmentObject(TriggerParicle())
        .environmentObject(ViewModel())
}

private extension View {
    // sensoryFeedback is iOS 17+; the app target still supports iOS 16.
    @ViewBuilder
    func softImpactFeedback<T: Equatable>(trigger: T) -> some View {
        if #available(iOS 17.0, *) {
            sensoryFeedback(.impact(flexibility: .soft), trigger: trigger)
        } else {
            self
        }
    }
}

// Big, bright "Đáp án" pill for small fingers: 64pt tall (well above the
// 44pt minimum), a label as well as an icon, and a gentle wiggle so kids
// notice it when they come back to a finished question.
private struct HintKeyButton: View {
    let action: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var wiggle = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: "key.fill")
                    .font(.system(size: DeviceType.scaled(28), weight: .bold))
                    .rotationEffect(.degrees(wiggle ? -20 : 10))
                Text("Đáp án")
                    .font(.system(size: DeviceType.scaled(22), weight: .heavy, design: .rounded))
            }
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.2), radius: 0, x: 0, y: 1.5)
            .padding(.horizontal, DeviceType.scaled(22))
            .frame(minWidth: DeviceType.scaled(64), minHeight: DeviceType.scaled(64))
        }
        .buttonStyle(ChunkyButtonStyle())
        .accessibilityLabel("Xem đáp án")
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true)) {
                wiggle = true
            }
        }
    }
}

// Candy-style 3D button: a darker "base" peeks out underneath and the face
// sinks onto it while pressed, so the tap feels physical.
private struct ChunkyButtonStyle: ButtonStyle {
    private let depth: CGFloat = 6
    private let face = LinearGradient(colors: [Color(red: 1.0, green: 0.80, blue: 0.20),
                                               Color(red: 1.0, green: 0.58, blue: 0.0)],
                                      startPoint: .top, endPoint: .bottom)
    private let base = Color(red: 0.85, green: 0.42, blue: 0.0)

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        configuration.label
            .background(Capsule().fill(face))
            .overlay(Capsule().strokeBorder(.white.opacity(0.9), lineWidth: 3))
            .offset(y: pressed ? depth : 0)
            .background(Capsule().fill(base).offset(y: depth))
            .shadow(color: .black.opacity(0.25), radius: 6, x: 0, y: 4)
            .contentShape(Capsule())
            .scaleEffect(pressed ? 0.96 : 1)
            .animation(.spring(response: 0.2, dampingFraction: 0.6), value: pressed)
    }
}

#Preview("Key button") {
    HintKeyButton {}
        .padding(40)
        .background(Color(red: 0.85, green: 0.93, blue: 1.0))
}
