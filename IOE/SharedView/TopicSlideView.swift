//
//  TopicSlideView.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 23/3/25.
//

import SwiftUI
import RevenueCat

// Reports each carousel item's leading-edge position (in the scroll view's
// own coordinate space) so we can derive a discrete "current page" from
// continuous scroll offset. Reporting per-item (rather than once from the
// LazyHStack container) is what actually keeps firing on every scroll frame —
// a single GeometryReader backgrounding the LazyHStack itself doesn't update
// reliably inside a lazy container.
private struct TopicItemOffsetPreferenceKey: PreferenceKey {
    static var defaultValue: [Int: CGFloat] = [:]
    static func reduce(value: inout [Int: CGFloat], nextValue: () -> [Int: CGFloat]) {
        value.merge(nextValue()) { _, new in new }
    }
}

// Reports the ScrollView's own visible width, so we know exactly how far it
// can actually scroll — needed to make the last page reachable (see below).
private struct TopicViewportWidthPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

// Named coordinate space shared by the ScrollView and every card's own
// GeometryReader, so a card's rotation can be computed relative to the
// ScrollView's own leading edge (origin 0 in this space) directly — no need
// to separately measure the ScrollView's `.global` position and add it back
// in, which only invited a small measurement/timing error.
let topicCarouselCoordinateSpace = "topicScroll"

// Where a card's 3D tilt should read 0°, and how far (in points) it takes to
// reach the ±30° clamp — one `scale` step is defined as the distance to the
// next card slot, so a card reaches full tilt right as its neighbor takes
// its place at rest. `restCenterX` is expressed in `topicCarouselCoordinateSpace`.
struct CarouselTiltReference: Equatable {
    let restCenterX: CGFloat
    let scale: CGFloat
}

private struct CarouselTiltReferenceKey: EnvironmentKey {
    static let defaultValue: CarouselTiltReference? = nil
}

extension EnvironmentValues {
    // `nil` when no carousel is providing it (e.g. an isolated preview), so
    // consumers can fall back to a neutral (flat) rotation.
    var carouselTiltReference: CarouselTiltReference? {
        get { self[CarouselTiltReferenceKey.self] }
        set { self[CarouselTiltReferenceKey.self] = newValue }
    }
}

struct TopicSlideView<T: Identifiable & Hashable, ItemContent: View, DestinationContent: View>: View {
    // ✅ Use @EnvironmentObject efficiently - no copying
    @EnvironmentObject var viewModel: ViewModel

    // Storage for selected practice
    @AppStorage("g3.selectedPractice") private var selectedPracticeStorage: String = "0,0"

    // Subscription states
    @State private var showingPaywall = false
    @State private var showingParentalGate = false
    @AppStorage("isSubscribed") var isSubscribed = false
    @State private var parentalGatePassed = false

    // Data - mark as let for immutability
    let questions: [T]
    let id: Int
    let practiceType: String
    let color: Color

    // Header shown above the carousel, mirroring the Android LessonListScreen
    // header (icon badge + title). Optional so existing call sites keep
    // compiling without a header until they opt in.
    let title: String?
    let titleIcon: String?

    // The faint background tint is always the same color as the dots, just
    // washed out, so callers only need to supply one color.
    private var backgroundColor: Color { color.opacity(0.06) }

    private let itemSize = CGSize(width: UIScreen.main.bounds.size.width / 3, height: UIScreen.main.bounds.size.height / 2)//CGSize(width: 375, height: 200)
    private let itemPadding: CGFloat = 16
    private let itemSpacing: CGFloat = 50
    private let scrollLeadingInset: CGFloat = 10 // matches the LazyHStack's own .padding(.horizontal, 10)

    // Exact height of the single-row card carousel (card height + its own
    // padding), so the ScrollView hugs its content instead of stretching to
    // fill the space the VStack's top alignment leaves available.
    private var scrollViewHeight: CGFloat {
        itemSize.height + itemPadding * 2
    }

    // Distance (leading-edge to leading-edge) between two adjacent cards.
    private var itemPeriod: CGFloat {
        itemSize.width + itemPadding * 2 + itemSpacing
    }

    // The ScrollView's own visible width, measured live (see
    // TopicViewportWidthPreferenceKey below) since it depends on device/orientation.
    @State private var viewportWidth: CGFloat = UIScreen.main.bounds.width

    // The true visual center of the carousel's viewport (half its width, in
    // `topicCarouselCoordinateSpace` where 0 is the ScrollView's own leading
    // edge) — this carousel centers a card with symmetric peeks on both
    // sides, so that's where a card's tilt should read 0°.
    private var tiltReference: CarouselTiltReference {
        CarouselTiltReference(restCenterX: viewportWidth / 2, scale: itemPeriod)
    }

    private var totalContentWidth: CGFloat {
        let itemFootprint = itemSize.width + itemPadding * 2
        let count = CGFloat(questions.count)
        return scrollLeadingInset * 2 + itemFootprint * count + itemSpacing * max(count - 1, 0)
    }

    // How far the ScrollView can actually scroll before hitting its trailing
    // rest position. With several cards visible at once, that's *less* than
    // (count-1) * itemPeriod — the last card reaches its rest position well
    // before its own leading edge would reach the origin — so mapping raw
    // scroll distance directly to item-period steps under-shoots and the
    // last dot never lights up. Normalizing by this instead fixes that.
    private var maxScrollOffset: CGFloat {
        max(totalContentWidth - viewportWidth, 0)
    }

    // Converts continuous scroll offset into a discrete page index, mapping
    // the scrolled fraction (0...maxScrollOffset) proportionally onto the
    // page range (0...count-1) so both scroll extremes land exactly on the
    // first/last page regardless of how many cards are visible at once.
    private func updateCurrentPage(contentMinX: CGFloat) {
        guard questions.count > 1 else { return }
        let scrolled = min(max(scrollLeadingInset - contentMinX, 0), maxScrollOffset)
        let rawIndex: Int
        if maxScrollOffset > 0 {
            let fraction = scrolled / maxScrollOffset
            rawIndex = Int((fraction * CGFloat(questions.count - 1)).rounded())
        } else {
            rawIndex = 0
        }
        let clamped = min(max(rawIndex, 0), questions.count - 1)
        if currentPage != clamped {
            currentPage = clamped
        }
    }

    // View builders - use @ViewBuilder for proper type inference
    @ViewBuilder let itemBuilder: (T, GeometryProxy, Bool) -> ItemContent
    @ViewBuilder let destinationBuilder: (T) -> DestinationContent

    // Computed property for selected practice
    var selectedPracticeItem: (tabid: Int, testIndex: Int) {
        get {
            let components = selectedPracticeStorage.components(separatedBy: ",")
            guard components.count == 2,
                  let tabid = Int(components[0]),
                  let testIndex = Int(components[1]) else {
                return (0, 0)
            }
            return (tabid, testIndex)
        }
        set {
            selectedPracticeStorage = "\(newValue.tabid),\(newValue.testIndex)"
        }
    }

    @State private var selectedPractice: Int? = 0
    @State private var currentPage: Int? = 0

    init(
        questions: [T],
        id: Int,
        practiceType: String,
        color: Color = .indigo,
        title: String? = nil,
        titleIcon: String? = nil,
        @ViewBuilder itemBuilder: @escaping (T, GeometryProxy, Bool) -> ItemContent,
        @ViewBuilder destinationBuilder: @escaping (T) -> DestinationContent
    ) {
        self.questions = questions
        self.id = id
        self.practiceType = practiceType
        self.color = color
        self.title = title
        self.titleIcon = titleIcon
        self.itemBuilder = itemBuilder
        self.destinationBuilder = destinationBuilder
    }

    var body: some View {
//        ZStack {
            // Background color layer
//            backgroundColor
//                .ignoresSafeArea()

            NavigationStack {
            Group {
                if questions.isEmpty {
                    LoadingView()
//                    Text("Empty \(questions.count)")
                        .ignoresSafeArea()
                } else {
                    VStack(spacing: 0) {
                    if let title = title {
                        HStack(spacing: 12) {
                            if let titleIcon = titleIcon {
                                Circle()
                                    .fill(color.opacity(0.12))
                                    .frame(width: 40, height: 40)
                                    .overlay(
                                        Image(titleIcon)
                                            .resizable()
                                            .scaledToFit()
                                            .frame(width: 20, height: 20)
                                    )
                            }
                            Text(title)
                                .font(.title2)
                                .fontWeight(.bold)
                                .foregroundStyle(color)
                            Spacer()
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 6)
                    }
                    ScrollViewReader { scrollProxy in
                    ScrollView(.horizontal, showsIndicators: false) {
                        // Not lazy: with ~10 items this is cheap, and it's what
                        // makes scrollTo(anchor: .center) below reliable. A
                        // LazyHStack only measures cells near the visible
                        // area, so scrolling straight to a far-off index (e.g.
                        // restoring the current card after popping back from a
                        // lesson detail) could target a cell that hasn't been
                        // laid out yet — how much of a problem that is in
                        // practice varies by device/timing, which is exactly
                        // why it showed up on some devices and not others.
                        HStack(spacing: itemSpacing) {
                            ForEach(Array(questions.enumerated()), id: \.element.hashValue) { index, question in
                                GeometryReader { geometry in
                                    let isLocked = index != 0 && !isSubscribed
                                    // Same tilt formula as ItemCardViewForTest's own
                                    // `carouselTiltDegrees` — duplicated here because the crown
                                    // badge has to live outside the NavigationLink's label (see
                                    // note below) so it can't just inherit the card's transform.
                                    let tiltDegrees: Double = {
                                        guard tiltReference.scale > 0 else { return 0 }
                                        let cardCenterX = geometry.frame(in: .named(topicCarouselCoordinateSpace)).midX
                                        let normalizedOffset = Double(cardCenterX - tiltReference.restCenterX) / Double(tiltReference.scale)
                                        return max(-1, min(1, normalizedOffset)) * 30
                                    }()
                                    // Passing `nil` (rather than `.disabled(isLocked)`) keeps
                                    // navigation blocked for locked cards without disabling the
                                    // isEnabled environment for the whole subtree.
                                    NavigationLink(value: isLocked ? nil : question) {
                                        itemBuilder(
                                            question,
                                            geometry,
                                            selectedPracticeItem.tabid == id && selectedPractice == index
                                        )
                                            .opacity(isLocked ? 0.6 : 1.0)      // Dim
                                            .saturation(isLocked ? 0.7 : 1.0)    // Desaturate
                                            .blur(radius: isLocked ? 1.0 : 0)    // Subtle blur

                                    }
                                    .simultaneousGesture(TapGesture().onEnded {
                                        // ✅ Play sound when topic selected
                                        SoundManager.instance.playSound(sound: .topicSelected)

                                        // ✅ Optional: Add haptic feedback
                                        HapticManager.playImpact(style: .medium)
                                        selectedPracticeStorage = "\(id),\(index)"
                                    })
                                    .overlay(alignment: .bottomTrailing) {
                                        if isLocked {
                                            // Kept as a sibling of the NavigationLink (not nested
                                            // inside its label) — a Button nested inside a
                                            // NavigationLink's label doesn't reliably receive taps
                                            // in SwiftUI, which is what broke "Mở khóa" when this
                                            // badge was moved inside ItemCardViewForTest. Matching
                                            // rotation3DEffect keeps it visually pinned to the
                                            // card during scroll instead.
                                            PremiumLockButton {
                                                showingParentalGate.toggle()
                                            }
                                            .rotation3DEffect(
                                                Angle(degrees: tiltDegrees),
                                                axis: (x: 10, y: -40, z: 0)
                                            )
                                        }
                                    }
                                }
                                .frame(width: itemSize.width, height: itemSize.height)
                                .padding(itemPadding)
                                .background(
                                    GeometryReader { itemGeometry in
                                        Color.clear.preference(
                                            key: TopicItemOffsetPreferenceKey.self,
                                            value: [index: itemGeometry.frame(in: .named(topicCarouselCoordinateSpace)).minX]
                                        )
                                    }
                                )
                                .id(index)
                            }
                        }
                        .padding(.horizontal, 10)
                    }
                    .frame(height: scrollViewHeight)
                    .coordinateSpace(name: topicCarouselCoordinateSpace)
                    .environment(\.carouselTiltReference, tiltReference)
                    .background(
                        GeometryReader { viewportGeometry in
                            Color.clear
                                .preference(
                                    key: TopicViewportWidthPreferenceKey.self,
                                    value: viewportGeometry.size.width
                                )
                        }
                    )
                    .onPreferenceChange(TopicViewportWidthPreferenceKey.self) { width in
                        if width > 0 { viewportWidth = width }
                    }
                    .onPreferenceChange(TopicItemOffsetPreferenceKey.self) { offsets in
                        // Every reporting item implies the same scroll offset;
                        // normalize whichever one we got back to "where item 0
                        // would be" so the existing edge-clamped math applies.
                        guard let (index, minX) = offsets.first else { return }
                        let equivalentLeadingMinX = minX - CGFloat(index) * itemPeriod
                        updateCurrentPage(contentMinX: equivalentLeadingMinX)
                    }
//                    .offset(y: -40)
                    .sheet(isPresented: $showingParentalGate) {
                        // TopicSlideView is grade 3-only practice content.
                        ParentalGateView(showingPaywall: $showingPaywall, grade: .legacy)
                    }

//                    .onChange(of: showingPaywall, perform: { new in
//                        print("old: new: \(new)")
//                    })
                    // Restores the current card from AppStorage and silently
                    // (no visible scrolling motion — an instant snap) re-centers
                    // the carousel on it, in particular after popping back from
                    // the lesson detail screen. Just omitting withAnimation
                    // isn't enough to guarantee "no animation": without an
                    // explicit transaction, scrollTo inherits whatever ambient
                    // transaction is active at the time, which right after a
                    // NavigationStack pop can still be the pop transition's own
                    // transaction — so the call can be silently coalesced into
                    // that animation, or dropped, depending on OS version (this
                    // is what varied between devices/simulators and iOS 17
                    // betas). Wrapping in a transaction with
                    // disablesAnimations = true forces it to be instant
                    // regardless of the ambient transaction. It's retried at a
                    // spread of delays (not just one) because how long the pop
                    // transition + relayout takes before the target id's frame
                    // is actually available also varies by OS/device.
                    .onAppear {
                        guard selectedPracticeItem.tabid == id else { return }
                        let target = selectedPracticeItem.testIndex
                        selectedPractice = target
                        func snapToTarget() {
                            var transaction = Transaction()
                            transaction.disablesAnimations = true
                            withTransaction(transaction) {
                                scrollProxy.scrollTo(target, anchor: .center)
                            }
                        }
                        snapToTarget()
                        for delay in [0.1, 0.25, 0.4, 0.6, 0.9] {
                            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: snapToTarget)
                        }
                    }
                    }

                    if questions.count > 1 {
                        DotCarouselIndicator(
                            pageCount: questions.count,
                            currentPage: currentPage ?? 0,
                            color: color
                        )
                    }
                    }
                    .padding(.top, 10)

                }
            }
//            .padding(.bottom, 20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(
                    backgroundColor
                        .ignoresSafeArea()
            )
            .scrollContentBackground(.hidden)
            .ignoresSafeArea(edges: .top)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: T.self) { question in
                destinationBuilder(question)
            }
        }
//        }

    }
}

// Example usage with explicit generic parameters
struct TopicSlideViewExample: View {
    @StateObject var viewModel = ViewModel()

    var body: some View {
        TopicSlideView<MultiChoiceTopic, AnyView, AnyView>(
            questions: viewModel.multiChoicetopics,
            id: 1,
            practiceType: "MultiChoice",
            itemBuilder: { question, geometry, isSelected in
                AnyView(
                    ItemCardView(
                        id: question.id,
                        title: question.text,
//                        imageUrl: question.imageUrl,
                        geometry: geometry,
                        currentCard: isSelected,
                        lastScore: nil
                    )
                )
            },
            destinationBuilder: { question in
                // Replace with your actual destination view
                AnyView(Text("Question: \(question.text)"))
            }
        )
        .environmentObject(viewModel)
    }
}

struct TopicSlideViewExample2: View {
    @EnvironmentObject var viewModel : ViewModel

    var body: some View {
        TopicSlideView<WordTopic, AnyView, AnyView>(
            questions: viewModel.topics,
            id: 1,
            practiceType: "MultiChoice",
            itemBuilder: { question, geometry, isSelected in
                AnyView(
                    ItemCardView(
                        id: question.id,
                        title: question.text,
//                        imageUrl: question.imageUrl,
                        geometry: geometry,
                        currentCard: isSelected,
                        lastScore: nil
                    )
                )
            },
            destinationBuilder: { question in
                // Replace with your actual destination view
                AnyView( LearnDetailView( topic: question))
//                AnyView(Text("Question: \(question.text)"))
            }
        )

    }
}

#Preview{
    TopicSlideViewExample2()
        .environmentObject(ViewModel())
        .environmentObject(Router())

}
// Alternative simplified usage with type inference
//extension TopicSlideView where ItemContent == AnyView, DestinationContent == AnyView {
//    static func createFor<T: Identifiable & Hashable>(
//        questions: [T],
//        id: Int,
//        practiceType: String,
//        itemBuilder: @escaping (T, GeometryProxy, Bool) -> some View,
//        destinationBuilder: @escaping (T) -> some View
//    ) -> TopicSlideView<T, AnyView, AnyView> {
//        return TopicSlideView<T, AnyView, AnyView>(
//            questions: questions,
//            id: id,
//            practiceType: practiceType,
//            itemBuilder: { question, geometry, isSelected in
//                AnyView(itemBuilder(question, geometry, isSelected))
//            },
//            destinationBuilder: { question in
//                AnyView(destinationBuilder(question))
//            }
//        )
//    }
//}

// Placeholders to make the preview work
//struct MultiChoiceQuestion: Identifiable, Hashable {
//    let id: Int
//    let title: String
//    let options: [String]
//    let correctAnswer: Int
//
//    func hash(into hasher: inout Hasher) {
//        hasher.combine(id)
//    }
//
//    static func == (lhs: MultiChoiceQuestion, rhs: MultiChoiceQuestion) -> Bool {
//        return lhs.id == rhs.id
//    }
//}

//class ViewModel: ObservableObject {
//    @Published var multiChoiceQuestions: [MultiChoiceQuestion] = [
//        MultiChoiceQuestion(id: 1, title: "Question 1", options: ["A", "B", "C"], correctAnswer: 0),
//        MultiChoiceQuestion(id: 2, title: "Question 2", options: ["A", "B", "C"], correctAnswer: 1),
//        MultiChoiceQuestion(id: 3, title: "Question 3", options: ["A", "B", "C"], correctAnswer: 2)
//    ]
//}

//struct LoadingView: View {
//    var body: some View {
//        ProgressView("Loading...")
//    }
//}

/// "Ask a grown-up" gate shown before the paywall. Apple requires purchases in
/// kids' apps to sit behind a check a child can't easily pass, so the question
/// is a two-digit × two-digit multiplication (beyond a 3rd-grader's level)
/// answered on an in-app keypad (the system keyboard would cover most of the
/// screen in landscape).
struct ParentalGateView: View {
    @Binding var showingPaywall: Bool
    /// The grade the paywall behind this gate sells.
    let grade: Grade
    /// Passed to the paywall's thank-you screen ("Xem các lớp khác"). The paywall closes
    /// itself and then this gate; anything shown afterwards is up to the caller.
    var onBrowseGrades: (() -> Void)?
    @EnvironmentObject private var entitlements: EntitlementStore
    @Environment(\.dismiss) private var dismiss

    @State private var showPaywall = false
    @State private var question = GateQuestion.random()
    @State private var input = ""
    @State private var status: GateStatus = .idle
    @State private var wrongAttempts = 0
    @State private var shakes: CGFloat = 0

    private static let maxDigits = 4
    private static let attemptsBeforeNewQuestion = 3

    var body: some View {
        GeometryReader { geo in
            let isWide = geo.size.width > geo.size.height * 1.15
            let layout = isWide
                ? AnyLayout(HStackLayout(alignment: .center, spacing: 28))
                : AnyLayout(VStackLayout(spacing: 20))

            ZStack {
                ParentalGateBackground()

                layout {
                    questionPanel(compact: geo.size.height < 420)
                        .frame(maxWidth: .infinity)
                    GateKeypad(
                        onDigit: appendDigit,
                        onDelete: deleteDigit,
                        onSubmit: submit,
                        canSubmit: !input.isEmpty && status != .correct
                    )
                    .frame(maxWidth: isWide ? 300 : 340)
                }
                .padding(.horizontal, isWide ? 32 : 20)
                .padding(.vertical, 16)
                .frame(maxWidth: 900)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color(hex: "6D5BD0"))
                        .frame(width: 32, height: 32)
                        .background(Circle().fill(.white.opacity(0.9)))
                        .shadow(color: .black.opacity(0.1), radius: 3, y: 1)
                }
                .accessibilityLabel("Đóng")
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                .padding(14)
            }
        }
        .fullScreenCover(isPresented: $showPaywall, onDismiss: {
            Task {
                await entitlements.refresh()
                showingPaywall = entitlements.isUnlocked(grade)  // báo lại cho parent
            }
            dismiss()  // đóng cả ParentalGate sau khi paywall xong
        }) {
            IOEPaywallView(grade: grade, onBrowseGrades: onBrowseGrades) {
                showPaywall = false
            }
            .environmentObject(entitlements)
        }
    }

    // MARK: Question side

    private func questionPanel(compact: Bool) -> some View {
        VStack(spacing: compact ? 10 : 16) {
            HStack(spacing: 10) {
                Text("🧒")
                    .font(.system(size: compact ? 36 : 48))
                Text("Kho bài học mới đang chờ bé! 🎁")
                    .font(.system(size: compact ? 17 : 22, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color(hex: "3B2A7A"))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(.white)
                            .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
                    )
            }

            VStack(spacing: compact ? 8 : 12) {
                Label("Dành cho phụ huynh", systemImage: "lock.shield.fill")
                    .font(.system(size: compact ? 13 : 15, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(hex: "6D5BD0"))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color(hex: "EDE9FE")))

                Text("Để tránh bé mua nhầm, ba mẹ vui lòng trả lời phép tính sau:")
                    .font(.system(size: compact ? 13 : 15, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 12) {
                    Text("\(question.a) + \(question.b) =")
                        .font(.system(size: compact ? 30 : 38, weight: .black, design: .rounded))
                        .foregroundStyle(Color(hex: "3B2A7A"))
                        .monospacedDigit()
                    answerBox(compact: compact)
                }
                .modifier(ShakeEffect(animatableData: shakes))

                statusLine
                    .font(.system(size: compact ? 13 : 15, weight: .bold, design: .rounded))
                    .frame(height: compact ? 18 : 22)
            }
            .padding(compact ? 14 : 20)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(.white)
                    .shadow(color: Color(hex: "6D5BD0").opacity(0.18), radius: 12, y: 6)
            )
        }
    }

    private func answerBox(compact: Bool) -> some View {
        let border: Color = switch status {
        case .correct: .green
        case .wrong: .red
        default: Color(hex: "C4B5FD")
        }
        return Text(input.isEmpty ? "?" : input)
            .font(.system(size: compact ? 30 : 38, weight: .black, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(input.isEmpty ? Color(hex: "C4B5FD") : Color(hex: "3B2A7A"))
            .frame(minWidth: compact ? 92 : 112)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color(hex: "F5F3FF"))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(border, lineWidth: 2.5)
            )
            .animation(.easeInOut(duration: 0.2), value: status)
    }

    @ViewBuilder
    private var statusLine: some View {
        switch status {
        case .idle:
            Text("Bé ơi, nhờ ba mẹ trả lời giúp nhé!")
                .foregroundStyle(.secondary)
        case .wrong:
            Text("Chưa đúng rồi, ba mẹ thử lại nhé!")
                .foregroundStyle(.red)
        case .newQuestion:
            Text("Mình đổi sang phép tính khác nhé!")
                .foregroundStyle(.orange)
        case .correct:
            Label("Chính xác! Cảm ơn ba mẹ!", systemImage: "checkmark.circle.fill")
                .foregroundStyle(.green)
        }
    }

    // MARK: Input

    private func appendDigit(_ digit: Int) {
        guard status != .correct, input.count < Self.maxDigits else { return }
        if input == "0" { input = "" }
        input.append(String(digit))
        if status == .wrong || status == .newQuestion { status = .idle }
        HapticManager.playSelection()
    }

    private func deleteDigit() {
        guard status != .correct, !input.isEmpty else { return }
        input.removeLast()
        HapticManager.playSelection()
    }

    private func submit() {
        guard let value = Int(input), status != .correct else { return }
        if value == question.answer {
            status = .correct
            HapticManager.playSuccess()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                showPaywall = true
            }
        } else {
            wrongAttempts += 1
            HapticManager.playError()
            withAnimation(.linear(duration: 0.4)) { shakes += 1 }
            input = ""
            if wrongAttempts >= Self.attemptsBeforeNewQuestion {
                wrongAttempts = 0
                question = GateQuestion.random(excluding: question)
                status = .newQuestion
            } else {
                status = .wrong
            }
        }
    }
}

private enum GateStatus: Equatable {
    case idle, wrong, newQuestion, correct
}

private struct GateQuestion: Equatable {
    let a: Int
    let b: Int
    var answer: Int { a + b }

    static func random(excluding previous: GateQuestion? = nil) -> GateQuestion {
        var next: GateQuestion
        repeat {
            next = GateQuestion(a: Int.random(in: 12...19), b: Int.random(in: 11...15))
        } while next == previous
        return next
    }
}

private struct GateKeypad: View {
    let onDigit: (Int) -> Void
    let onDelete: () -> Void
    let onSubmit: () -> Void
    let canSubmit: Bool

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 3)

    var body: some View {
        LazyVGrid(columns: columns, spacing: 10) {
            ForEach(1...9, id: \.self) { digit in
                key { onDigit(digit) } label: { Text("\(digit)") }
            }
            key(fill: Color(hex: "FDE2E4"), foreground: Color(hex: "E11D48"), action: onDelete) {
                Image(systemName: "delete.left.fill")
            }
            .accessibilityLabel("Xoá")
            key { onDigit(0) } label: { Text("0") }
            key(fill: canSubmit ? Color(hex: "22C55E") : Color(hex: "BBF7D0"),
                foreground: .white,
                action: onSubmit) {
                Image(systemName: "checkmark")
            }
            .disabled(!canSubmit)
            .accessibilityLabel("Xác nhận")
        }
    }

    private func key<Label: View>(
        fill: Color = .white,
        foreground: Color = Color(hex: "3B2A7A"),
        action: @escaping () -> Void,
        @ViewBuilder label: () -> Label
    ) -> some View {
        Button(action: action) {
            label()
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundStyle(foreground)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(fill)
                        .shadow(color: Color(hex: "6D5BD0").opacity(0.18), radius: 0, y: 3)
                )
        }
        .buttonStyle(GateKeyButtonStyle())
    }
}

private struct GateKeyButtonStyle: ButtonStyle {
    func makeBody(configuration: ButtonStyleConfiguration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .offset(y: configuration.isPressed ? 2 : 0)
            .animation(.spring(response: 0.18, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

private struct ShakeEffect: GeometryEffect {
    var animatableData: CGFloat
    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 10 * sin(animatableData * .pi * 6), y: 0))
    }
}

private struct ParentalGateBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: "EEF2FF"), Color(hex: "FCE7F3")],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            GeometryReader { geo in
                ForEach(Array(["⭐️", "✏️", "📚", "🌈", "🎈", "⭐️"].enumerated()), id: \.offset) { index, emoji in
                    Text(emoji)
                        .font(.system(size: 26))
                        .opacity(0.25)
                        .position(
                            x: CGFloat((index * 173 + 40) % 100) / 100 * geo.size.width,
                            y: CGFloat((index * 59 + 10) % 100) / 100 * geo.size.height
                        )
                }
            }
        }
        .ignoresSafeArea()
    }
}

@available(iOS 17.0, *)
#Preview("Parental gate", traits: .landscapeLeft) {
    ParentalGateView(showingPaywall: .constant(false), grade: .g3)
        .environmentObject(EntitlementStore())
}

//struct PaywallView: View {
//    let displayCloseButton: Bool
//    @AppStorage("isSubscribed") var isSubscribed = false
//    @Environment(\.dismiss) var dismiss
//    var body: some View {
//        VStack {
//            Text("Paywall")
//            if displayCloseButton {
//                Button("Close") {
//                    isSubscribed = true
//                    dismiss()
//                }
//            }
//        }
//    }
//}

//extension PaywallView {
//    func onRestoreCompleted(_ action: @escaping (Bool) -> Void) -> PaywallView {
//        var copy = self
//        // In a real app, you would implement this properly
//        action(true)
//        return copy
//    }
//}


// Example of simplified usage with the helper method
//struct SimplifiedExampleView: View {
//    @StateObject var viewModel = ViewModel()
//
//    var body: some View {
//        TopicSlideView.createFor(
//            questions: viewModel.topics,
//            id: 1,
//            practiceType: "MultiChoice",
//            itemBuilder: { question, geometry, isSelected in
//                ItemCardView(
//                    practiceId: question.id,
//                    practiceType: question.title,
//                    geometry: geometry,
//                    currentCard: isSelected,
//                    lastScore: nil
//                )
//            },
//            destinationBuilder: { question in
//                Text("Question: \(question.title)")
//            }
//        )
//        .environmentObject(viewModel)
//    }
//}
//
//#Preview {
//    SimplifiedExampleView()
//}
