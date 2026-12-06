#if canImport(UIKit) && !os(macOS)
import UIKit
import PMModel
import PMState

/// The active node's controls (a task card's "New Task", "Description", "Delete") as quiet text
/// buttons in the footer the card reserves while active: the iOS counterpart of the AppKit
/// `ChromeControls`. Only the active node has buttons.
final class UIChromeControls {
    private(set) var pos: Int?
    private var signature: [String] = []
    private(set) var buttons: [ChromeButton] = []
    private(set) var controls: [ChromeControl] = []

    func update(in view: ProseTextView, pos: Int?, region: ChromeRegion?, controls newControls: [ChromeControl]) {
        let newSignature = newControls.map { [$0.title, $0.compactTitle ?? "", $0.symbol ?? ""].joined(separator: "\u{1F}") }
        if pos != self.pos || newSignature != signature { rebuild(in: view, controls: newControls) }
        self.pos = pos
        signature = newSignature
        controls = newControls
        guard let region, let rect = view.chromeRect(region) else {
            buttons.forEach { $0.isHidden = true }
            return
        }
        let progress = region.progress
        let footer = region.box.footer * progress
        let centerY = rect.maxY - region.box.paddingBottom / 2 - footer / 2
        // The row sits in the card's own padding, its first capsule under the checkbox's edge.
        var leading = rect.minX + 14, trailing = rect.maxX - 14
        // On a card too narrow for the row (a small phone, a large text size), the icons go.
        let gap: CGFloat = 8
        setCompact(fullRowWidth + gap * CGFloat(buttons.count) > trailing - leading)
        // Shown once the footer is past half open, whole: never faded. A glass button is a
        // visual effect view, which draws wrongly (or not at all, until something makes it
        // draw again, such as a scroll) while its opacity is below 1.
        let shown = progress > 0.5
        for (button, control) in zip(buttons, controls) {
            button.isHidden = !shown
            let size = button.intrinsicContentSize
            let x: CGFloat
            if control.trailing { trailing -= size.width; x = trailing; trailing -= gap } else { x = leading; leading += size.width + gap }
            button.frame = CGRect(x: x, y: centerY - size.height / 2, width: size.width, height: size.height)
            // At least 44 × 44 pt to touch, around the smaller capsule.
            button.touchOutset = CGSize(width: max(0, (minimumTouchTarget - size.width) / 2),
                                        height: max(0, (minimumTouchTarget - size.height) / 2))
            // While the footer opens the row is under 44 pt and the touch area reaches past the
            // card, over the next paragraph's first line: touches there stay the text's.
            button.touchClip = rect
            button.alpha = 1
            button.isEnabled = shown
        }
    }

    /// A control's icon in its label's colour (a glass button draws a template image darker).
    private static func icon(_ symbol: String, destructive: Bool) -> UIImage? {
        UIImage(systemName: symbol)?.withTintColor(destructive ? .systemRed : .secondaryLabel, renderingMode: .alwaysOriginal)
    }

    private var compact = false
    /// The buttons' widths with their icons, summed (measured when they are made).
    private var fullRowWidth: CGFloat = 0
    /// Show the buttons without their icons (`true`) or with them.
    private func setCompact(_ on: Bool) {
        guard on != compact else { return }
        compact = on
        for (button, control) in zip(buttons, controls) {
            button.configuration?.image = on ? nil : control.symbol.flatMap { Self.icon($0, destructive: control.destructive) }
        }
    }

    var visibleTitles: [String] { buttons.compactMap { $0.isHidden ? nil : $0.accessibilityIdentifier } }

    private func rebuild(in view: ProseTextView, controls: [ChromeControl]) {
        buttons.forEach { $0.removeFromSuperview() }
        buttons = []
        compact = false
        for (index, control) in controls.enumerated() {
            // Small glass capsules (a tinted fill before iOS 26). A control's icon, if it has one, before its
            // title; no shortcut glyphs (they are for a hardware keyboard: the Mac card shows them).
            var config: UIButton.Configuration
            if #available(iOS 26.0, *) { config = .glass() } else { config = .gray() }
            config.cornerStyle = .capsule
            config.contentInsets = NSDirectionalEdgeInsets(top: 5, leading: 10, bottom: 5, trailing: 10)
            config.attributedTitle = AttributedString(control.compactTitle ?? control.title, attributes: AttributeContainer([
                .font: UIFont.systemFont(ofSize: 13, weight: .medium),
            ]))
            if let symbol = control.symbol {
                config.image = Self.icon(symbol, destructive: control.destructive)
                config.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: 10, weight: .semibold)
                config.imagePadding = 4
            }
            config.baseForegroundColor = control.destructive ? .systemRed : .secondaryLabel
            let button = ChromeButton(configuration: config, primaryAction: UIAction { [weak view] _ in
                view?.pressChromeControl(at: index)
            })
            button.accessibilityIdentifier = control.title
            button.accessibilityLabel = control.compactTitle ?? control.title
            button.isHidden = true
            view.addSubview(button)
            buttons.append(button)
        }
        fullRowWidth = buttons.reduce(0) { $0 + $1.intrinsicContentSize.width }
    }
}

/// A control button whose touch area (at least 44 × 44 pt, around a smaller capsule) stops at
/// its card's edge.
final class ChromeButton: UIButton {
    /// The card's rect in the button's superview (the text view); nil takes the whole area.
    var touchClip: CGRect?
    /// How far the touch area reaches past the capsule on each side.
    var touchOutset = CGSize.zero

    /// The touch area in the superview's coordinates (before `touchClip`).
    var touchFrame: CGRect { frame.insetBy(dx: -touchOutset.width, dy: -touchOutset.height) }

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        guard bounds.insetBy(dx: -touchOutset.width, dy: -touchOutset.height).contains(point) else { return false }
        guard let touchClip, let superview else { return true }
        return touchClip.contains(convert(point, to: superview))
    }
}

extension ProseTextView {
    func layoutChromeControls() {
        let pos = chromeState.activePos
        let region = pos.flatMap { p in renderer.chromes.first { $0.pos == p } }
        if let region {
            ensureLayout(around: CGRect(origin: contentOffset, size: bounds.size))
            ensureLayout(for: region)
        }
        // Outside the view's own layout pass (a footer's animation, a transaction) the text
        // may still be laid out from estimates: after a change of attributes a tall paragraph
        // above keeps an estimated height until TextKit's viewport layout runs, and everything
        // under it is measured that much too high. The buttons of a card after a long one sat
        // a hundred points up, inside the long card, until something else (a scroll) laid the
        // view out. So what is placed here is placed again in that pass, which runs before
        // the frame is drawn and measures what is drawn.
        if !inLayoutSubviews { setNeedsLayout() }
        let controls = pos.flatMap { state.doc.nodeAt($0) }.map { renderer.style.controls(for: $0) } ?? []
        // Never animated: inside UIKit's own animations (the keyboard's, a rotation's) new
        // buttons would fly in from the view's corner and placed ones would trail their card.
        UIView.performWithoutAnimation {
            chromeControls.update(in: self, pos: pos, region: region, controls: controls)
        }
    }

    func pressChromeControl(at index: Int) {
        guard let pos = chromeControls.pos, index < chromeControls.controls.count else { return }
        // A button press is its own undo step, and the next typing starts another.
        runChromeControl(chromeControls.controls[index], at: pos)
    }

    /// The active chrome node and its control buttons, for tests.
    public var activeChrome: (pos: Int, progress: CGFloat, buttons: [String])? {
        guard let pos = chromeState.activePos else { return nil }
        return (pos, chromeState.progress(pos), chromeControls.visibleTitles)
    }

    /// Press the active node's control with this title, as a tap would. For tests.
    public func pressChromeControl(_ title: String) {
        guard let index = chromeControls.controls.firstIndex(where: { $0.title == title }) else { return }
        pressChromeControl(at: index)
    }
}
#endif
