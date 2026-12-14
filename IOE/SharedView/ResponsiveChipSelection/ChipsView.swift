//
//  ChipsView.swift
//  Thi Hoc Ky Tieng Anh Lop 3
//
//  Created by Hoang Minh Tien on 30/3/25.
//

import SwiftUI

struct ChipsView<Content: View, Tag: Equatable>: View where Tag: Hashable {
    var spacing: CGFloat = 10
    var animation: Animation = .easeInOut(duration: 0.2)
    var tags: [Tag]
    // Positions in `tags`, in tap order. Tracked by index (not value) so duplicate words
    // are independent chips. Owned by the caller so other views can deselect a chip too.
    @Binding var selectedIndices: [Int]
    /// When true, selected chips are removed from the layout instead of shown highlighted.
    var hidesSelected: Bool = false
    /// Most chips that can be selected at once; nil means no limit.
    var maxSelection: Int? = nil
    /// Called instead of selecting when a tap would go past `maxSelection`.
    var onSelectionLimitReached: (() -> Void)? = nil
    @ViewBuilder var content: (Tag, Bool) -> Content
    var didChangeSelection: ([Tag]) -> ()
    var body: some View {
        CustomChipLayout(spacing: spacing){
            ForEach(tags.indices.filter { !hidesSelected || !selectedIndices.contains($0) }, id: \.self){ index in
                content(tags[index], selectedIndices.contains(index))
                    .contentShape(.rect)
                    .onTapGesture {
                        // A chip from the previous question can still be on screen while `tags` changes.
                        guard tags.indices.contains(index) else { return }
                        if !selectedIndices.contains(index), let maxSelection, selectedIndices.count >= maxSelection {
                            onSelectionLimitReached?()
                            return
                        }
                        withAnimation(animation){
                            if let position = selectedIndices.firstIndex(of: index){
                                selectedIndices.remove(at: position)
                            }else{
                                selectedIndices.append(index)
                            }
                        }
                        //callback after update
                        didChangeSelection(selectedIndices.compactMap { tags.indices.contains($0) ? tags[$0] : nil })
                    }
            }
        }
    }
}

/// Wrapping flow layout; each row is centered horizontally.
struct CustomChipLayout: Layout{
    var spacing: CGFloat
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 0
        let rows = rows(maxWidth: width, proposal: proposal, subviews: subviews)
        let height = rows.reduce(0) { $0 + $1.height } + spacing * CGFloat(max(rows.count - 1, 0))
        return .init(width: width, height: height)
    }
    
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in rows(maxWidth: bounds.width, proposal: proposal, subviews: subviews){
            var x = bounds.minX + (bounds.width - row.width) / 2
            for index in row.indices{
                let fitSize = subviews[index].sizeThatFits(proposal)
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: proposal)
                x += fitSize.width + spacing
            }
            y += row.height + spacing
        }
    }
    
    private struct Row{
        var indices: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }
    
    /// Greedily packs subviews into rows that fit `maxWidth`.
    private func rows(maxWidth: CGFloat, proposal: ProposedViewSize, subviews: Subviews) -> [Row]{
        var rows: [Row] = []
        var current = Row()
        for index in subviews.indices{
            let fitSize = subviews[index].sizeThatFits(proposal)
            let neededWidth = current.indices.isEmpty ? fitSize.width : current.width + spacing + fitSize.width
            if neededWidth > maxWidth && !current.indices.isEmpty{
                rows.append(current)
                current = Row(indices: [index], width: fitSize.width, height: fitSize.height)
            }else{
                current.indices.append(index)
                current.width = neededWidth
                current.height = max(current.height, fitSize.height)
            }
        }
        if !current.indices.isEmpty{
            rows.append(current)
        }
        return rows
    }
}
