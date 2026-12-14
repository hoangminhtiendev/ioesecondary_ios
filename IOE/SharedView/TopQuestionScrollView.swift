//
//  TopQuestionScrollView.swift
//  IOE
//
//  Created by Hoang Minh Tien on 4/2/25.
//

import SwiftUI

struct TopQuestionScrollView: View {
    @Binding var currentQuestionIndex: Int
    @EnvironmentObject var questionViewModel: ViewModel
    let numberOfQuestions: Int

    // One circle "cell" (circle + its own padding) plus the gap to the next cell.
    private let circleDiameter: CGFloat = DeviceType.scaled(40)
    private let circlePadding: CGFloat = DeviceType.scaled(6)
    private let itemSpacing: CGFloat = DeviceType.scaled(8)
    private var cellWidth: CGFloat { circleDiameter + circlePadding * 2 }
    private var itemStride: CGFloat { cellWidth + itemSpacing }

    // Resting scroll offset (<= 0), always a whole multiple of `itemStride` so a
    // circle is never left half-visible at either edge of the viewport.
    @State private var settledOffset: CGFloat = 0
    @GestureState private var dragTranslation: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            let visibleCount = visibleItemCount(for: geo.size.width)
            let viewportWidth = viewportWidth(for: visibleCount)

            HStack(spacing: itemSpacing) {
                ForEach(0..<numberOfQuestions, id: \.self) { index in
                    circleView(for: index)
                }
            }
            .offset(x: currentOffset(visibleCount: visibleCount))
            .frame(width: viewportWidth, height: geo.size.height, alignment: .leading)
            .clipped()
            .contentShape(Rectangle())
            .gesture(dragGesture(visibleCount: visibleCount))
            .frame(maxWidth: .infinity)
            .onAppear {
                snapToCurrentIndex(visibleCount: visibleCount, animated: false)
            }
            .onChange(of: currentQuestionIndex) { _ in
                snapToCurrentIndex(visibleCount: visibleCount, animated: true)
            }
        }
        .frame(height: cellWidth)
        // iPad has room to show more question numbers at once.
        .frame(minWidth: 100, maxWidth: DeviceType.isIPad ? 640 : 300)
    }

    @ViewBuilder
    private func circleView(for index: Int) -> some View {
        Circle()
            .fill(currentQuestionColor(for: currentQuestionIndex, index: index))
            .frame(width: circleDiameter, height: circleDiameter)
            .padding(circlePadding)
            .overlay{
                if currentQuestionIndex == index {
                    Circle()
                        .stroke(lineWidth: 2)
                        .foregroundStyle(.blue)
                        .padding(4)
                }
            }
            .overlay{
                Text("\(index + 1)")
                    .iPadOnly { $0.font(.title2) }
                    .bold()
                    .foregroundColor(.white)
            }
            .onTapGesture {
                currentQuestionIndex = index
            }
    }

    // MARK: - Snapping geometry

    private func visibleItemCount(for width: CGFloat) -> Int {
        guard width > 0, numberOfQuestions > 0 else { return 1 }
        let count = Int(((width + itemSpacing) / itemStride).rounded(.down))
        return max(1, min(count, numberOfQuestions))
    }

    private func viewportWidth(for visibleCount: Int) -> CGFloat {
        CGFloat(visibleCount) * itemStride - itemSpacing
    }

    private func maxLeadingIndex(visibleCount: Int) -> Int {
        max(0, numberOfQuestions - visibleCount)
    }

    private func maxOffsetMagnitude(visibleCount: Int) -> CGFloat {
        CGFloat(maxLeadingIndex(visibleCount: visibleCount)) * itemStride
    }

    private func currentOffset(visibleCount: Int) -> CGFloat {
        let raw = settledOffset + dragTranslation
        let maxMagnitude = maxOffsetMagnitude(visibleCount: visibleCount)
        return min(0, max(-maxMagnitude, raw))
    }

    private func dragGesture(visibleCount: Int) -> some Gesture {
        DragGesture(minimumDistance: 2)
            .updating($dragTranslation) { value, state, _ in
                state = value.translation.width
            }
            .onEnded { value in
                let maxMagnitude = maxOffsetMagnitude(visibleCount: visibleCount)
                let projected = min(0, max(-maxMagnitude, settledOffset + value.translation.width))
                let nearestLeadingIndex = (-projected / itemStride).rounded()
                let clampedIndex = min(CGFloat(maxLeadingIndex(visibleCount: visibleCount)), max(0, nearestLeadingIndex))
                withAnimation(.easeOut(duration: 0.25)) {
                    settledOffset = -clampedIndex * itemStride
                }
            }
    }

    private func snapToCurrentIndex(visibleCount: Int, animated: Bool) {
        let maxLeading = maxLeadingIndex(visibleCount: visibleCount)
        // Keep the current question roughly centered, but only ever land on a
        // leading index that shows whole circles all the way to both edges.
        let desiredLeading = currentQuestionIndex - (visibleCount - 1) / 2
        let clampedLeading = min(maxLeading, max(0, desiredLeading))
        let target = -CGFloat(clampedLeading) * itemStride

        if animated {
            withAnimation(.easeInOut(duration: 0.25)) { settledOffset = target }
        } else {
            settledOffset = target
        }
    }

    func currentQuestionColor(for currentQuest: Int, index: Int) -> Color{
        if let answered = questionViewModel.answeredQuestions[index]{
            if answered {
                return .blue.opacity(0.8)
            }else{
                return .red.opacity(0.8)
            }
        }else{
            if currentQuest == index{
                return .gray
            }else{
                return .gray.opacity(0.7)
            }
        }
    }
}

#Preview {
    TopQuestionScrollView(currentQuestionIndex: .constant(3), numberOfQuestions: 10)
        .environmentObject(ViewModel())
}
