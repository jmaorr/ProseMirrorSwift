#if os(macOS)
import XCTest
import AppKit
import PMModel
import PMState
import PMExampleSetup
@testable import PMTextKit

/// The view follows the caret when a change is made at it, and stays where the reader put it
/// when a change is made somewhere else: a task ticked far from the caret, another device's
/// edit, an app's update of a block.
@MainActor
final class ScrollFollowTests: XCTestCase {
    private var hosts: [HostedTextView] = []
    override func tearDown() { hosts = []; super.tearDown() }

    /// A long note with the caret in its first line and a heading at its end, scrolled down
    /// to it. Returns the view, its scroll view and the heading's position.
    private func viewAtEnd() throws -> (ProseTextView, NSScrollView, heading: Int) {
        var blocks: [JSONValue] = []
        for i in 0..<120 { blocks.append(J.p("Paragraph \(i) with some words in it to fill a line.")) }
        blocks.append(J.h(2, "The end"))
        let doc = try TestDocs.doc(blocks)
        let hosted = HostedTextView(doc, width: 600)
        hosts.append(hosted)
        let view = hosted.view, scroll = hosted.scroll
        if let tlm = view.textLayoutManager { tlm.ensureLayout(for: tlm.documentRange) }
        hosted.settle()
        let clip = scroll.contentView
        // Short of the very end: there a block getting shorter moves the view by itself.
        clip.scroll(to: NSPoint(x: 0, y: view.frame.height - clip.bounds.height - 200))
        scroll.reflectScrolledClipView(clip)
        settle()
        XCTAssertGreaterThan(scroll.contentView.bounds.minY, 500, "the note is taller than the window")
        var heading = 0
        doc.descendants { node, pos, _, _ in
            if node.type.name == "heading" { heading = pos }
            return true
        }
        return (view, scroll, heading)
    }

    private func settle() { RunLoop.current.run(until: Date().addingTimeInterval(0.05)) }

    func testAChangeAwayFromTheCaretLeavesTheScrollAlone() throws {
        let (view, scroll, heading) = try viewAtEnd()
        let offset = scroll.contentView.bounds.minY

        // As a task is ticked: a block's attributes change, the caret stays where it was.
        view.dispatch(try view.state.tr.setNodeMarkup(heading, nil, Attrs([("level", .number(3))])))
        settle()

        XCTAssertEqual(view.state.doc.nodeAt(heading)?.attrs["level"], .number(3))
        XCTAssertEqual(scroll.contentView.bounds.minY, offset, accuracy: 1, "the change scrolled the note to the caret")
    }

    func testAChangeMadeElsewhereWithoutHistoryLeavesTheScrollAlone() throws {
        let (view, scroll, heading) = try viewAtEnd()
        let offset = scroll.contentView.bounds.minY

        // As another device's edit arrives: text put in the heading, off the undo history.
        view.dispatch(try view.state.tr.insertText("!", heading + 1, heading + 1).setMeta("addToHistory", false))
        settle()

        XCTAssertEqual(scroll.contentView.bounds.minY, offset, accuracy: 1, "a change from elsewhere scrolled the note to the caret")
    }

    func testAChangeAtTheCaretBringsItIntoView() throws {
        let (view, scroll, _) = try viewAtEnd()
        let head = view.state.selection.head

        view.dispatch(try view.state.tr.insertText("x", head, head))
        settle()

        XCTAssertLessThan(scroll.contentView.bounds.minY, 100, "a change at the caret didn't bring it into view")
    }
}
#endif
