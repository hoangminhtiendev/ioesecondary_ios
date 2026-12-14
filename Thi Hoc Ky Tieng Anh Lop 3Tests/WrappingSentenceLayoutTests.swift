//
//  WrappingSentenceLayoutTests.swift
//
//  Row packing for the complete-sentence flow layout (pure logic, no views).
//

import Testing
import CoreGraphics
@testable import IOE

struct WrappingSentenceLayoutTests {
    private func pack(_ widths: [CGFloat], breaks: Set<Int> = [], maxWidth: CGFloat, spacing: CGFloat = 10) -> [[Int]] {
        let sizes = widths.map { CGSize(width: $0, height: 30) }
        let flags = widths.indices.map { breaks.contains($0) }
        return WrappingSentenceLayout
            .pack(sizes: sizes, breaks: flags, maxWidth: maxWidth, hSpacing: spacing)
            .map(\.indices)
    }

    @Test func everythingFitsOnOneRow() {
        #expect(pack([50, 50, 50], maxWidth: 200) == [[0, 1, 2]])
    }

    @Test func wrapsWhenTheNextItemDoesNotFit() {
        // 100 + 10 + 100 = 210 > 200, so the second 100 starts a new row.
        #expect(pack([100, 100, 40], maxWidth: 200) == [[0], [1, 2]])
    }

    @Test func itemExactlyFillingTheRowStays() {
        #expect(pack([95, 95], maxWidth: 200) == [[0, 1]])
    }

    @Test func oversizedItemGetsItsOwnRowAndNeverLoopsForever() {
        #expect(pack([30, 500, 30], maxWidth: 200) == [[0], [1], [2]])
        #expect(pack([500], maxWidth: 200) == [[0]])
    }

    @Test func lineBreakStartsANewRow() {
        // Index 2 is a forced break (zero-size item).
        #expect(pack([40, 40, 0, 40], breaks: [2], maxWidth: 500) == [[0, 1], [3]])
    }

    @Test func emptyInputYieldsOneEmptyRow() {
        #expect(pack([], maxWidth: 200) == [[]])
    }

    @Test func rowHeightIsTheTallestItem() {
        let rows = WrappingSentenceLayout.pack(
            sizes: [CGSize(width: 40, height: 34), CGSize(width: 40, height: 51)],
            breaks: [false, false], maxWidth: 200, hSpacing: 8)
        #expect(rows.first?.height == 51)
        #expect(rows.first?.width == 88)
    }
}
