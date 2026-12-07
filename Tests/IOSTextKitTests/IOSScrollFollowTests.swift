#if os(iOS)
import XCTest
import UIKit
import PMModel
import PMState
@testable import PMTextKit

/// The view follows the caret when a change is made at it, and stays where the reader put it
/// when a change is made somewhere else: a card ticked far from the caret, another device's
/// edit, an app's update of a card.
@MainActor
final class IOSScrollFollowTests: XCTestCase {
    /// A long note with the caret in its first line and a card at its end, scrolled to the end.
    private func hostAtEnd() throws -> (HostedTextView, card: Int) {
        var blocks: [JSONValue] = []
        for i in 0..<80 { blocks.append(J.p("Paragraph \(i) with some words in it to fill a line.")) }
        blocks.append(CheckCard.json("Water the plants"))
        let doc = try CheckCard.doc(blocks)
        let hosted = CheckCard.host(doc)
        hosted.view.animatesReveal = false
        let card = try XCTUnwrap(CheckCard.positions(doc).last)
        let view = hosted.view
        view.contentOffset.y = view.contentSize.height - view.bounds.height + view.adjustedContentInset.bottom
        hosted.settle()
        XCTAssertGreaterThan(view.contentOffset.y, 500, "the note is taller than the screen")
        return (hosted, card)
    }

    private func settle(_ hosted: HostedTextView) {
        hosted.settle()
        RunLoop.current.run(until: Date().addingTimeInterval(0.05))
    }

    func testTickingACardAwayFromTheCaretLeavesTheScrollAlone() throws {
        let (hosted, card) = try hostAtEnd()
        let offset = hosted.view.contentOffset.y

        XCTAssertTrue(hosted.view.run(CheckCard.toggle(at: card + 2)))
        settle(hosted)

        XCTAssertEqual(hosted.state.doc.nodeAt(card)?.attrs["checked"]?.boolValue, true)
        XCTAssertEqual(hosted.view.contentOffset.y, offset, accuracy: 1, "the tick scrolled the note to the caret")
    }

    func testAChangeMadeElsewhereWithoutHistoryLeavesTheScrollAlone() throws {
        let (hosted, card) = try hostAtEnd()
        let offset = hosted.view.contentOffset.y

        // As another device's edit arrives: text put in the card's title, off the undo history.
        let tr = try hosted.state.tr.insertText("!", card + 2, card + 2)
        hosted.view.dispatch(tr.setMeta("addToHistory", false))
        settle(hosted)

        XCTAssertEqual(hosted.view.contentOffset.y, offset, accuracy: 1, "a change from elsewhere scrolled the note to the caret")
    }

    func testAChangeAtTheCaretBringsItIntoView() throws {
        let (hosted, _) = try hostAtEnd()
        let head = hosted.state.selection.head

        hosted.view.dispatch(try hosted.state.tr.insertText("x", head, head))
        settle(hosted)

        XCTAssertLessThan(hosted.view.contentOffset.y, 100, "a change at the caret didn't bring it into view")
    }
}
#endif
