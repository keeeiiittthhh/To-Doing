import SwiftUI
import XCTest
@testable import ToDoing

/// Pins `PanelVariant.standard` to the values the app had before any of this was a variable.
///
/// These numbers were literals scattered across five files, and moving forty of them in one go is
/// exactly where a transposed digit hides — the panel would still build, still run, and just look
/// subtly wrong. The test is also a lock: changing the design everyone starts on should be a
/// deliberate edit here, not a side effect of trying something out.
final class VariantTests: XCTestCase {
    private let glass = PanelVariant.standard.glass
    private let metrics = PanelVariant.standard.metrics
    private let motion = PanelVariant.standard.motion

    func testGlassMatchesTheOriginalLiterals() {
        XCTAssertTrue(glass.clear)
        XCTAssertEqual(glass.tint, 0.15)
        XCTAssertEqual(glass.aloneTintBoost, 0.15)

        XCTAssertEqual(glass.scrimClearLight, 0.62)
        XCTAssertEqual(glass.scrimClearDark, 0.45)
        XCTAssertEqual(glass.scrimRegularLight, 0.22)
        XCTAssertEqual(glass.scrimRegularDark, 0.14)
        XCTAssertEqual(glass.scrimContrastLight, 0.75)
        XCTAssertEqual(glass.scrimContrastDark, 0.55)

        XCTAssertEqual(glass.edgeOpacity, 0.22)
        XCTAssertEqual(glass.edgeContrastOpacity, 0.5)
        XCTAssertEqual(glass.edgeWidth, 1)

        XCTAssertEqual(glass.haloOpacity, 0.4)
        XCTAssertEqual(glass.haloRadius, 1.5)
        XCTAssertEqual(glass.haloY, 0.5)

        XCTAssertEqual(glass.shadowLight, 0.22)
        XCTAssertEqual(glass.shadowDark, 0.45)
        XCTAssertEqual(glass.shadowRadius, 9)
        XCTAssertEqual(glass.shadowY, 3)

        XCTAssertEqual(glass.rowHoverOpacity, 0.08)
        XCTAssertEqual(glass.badgeFillOpacity, 0.14)
        XCTAssertEqual(glass.badgeEdgeOpacity, 0.18)
    }

    func testMetricsMatchTheOriginalLiterals() {
        XCTAssertEqual(metrics.contentWidth, 300)
        XCTAssertEqual(metrics.inset, 18)
        XCTAssertEqual(metrics.stackSpacing, 10)

        XCTAssertEqual(metrics.cardRadius, 18)
        XCTAssertEqual(metrics.barRadius, 20)
        XCTAssertEqual(metrics.fieldRadius, 14)
        XCTAssertEqual(metrics.rowRadius, 6)

        XCTAssertEqual(metrics.cardPadding, 12)
        XCTAssertEqual(metrics.barHeight, 40)
        XCTAssertEqual(metrics.barPaddingLeading, 11)
        XCTAssertEqual(metrics.barPaddingTrailing, 14)
        XCTAssertEqual(metrics.fieldHeight, 32)
        XCTAssertEqual(metrics.fieldPaddingHorizontal, 12)
        XCTAssertEqual(metrics.rowPaddingVertical, 3)
        XCTAssertEqual(metrics.rowPaddingHorizontal, 4)

        XCTAssertEqual(metrics.peek, 9)
        XCTAssertEqual(metrics.cardGap, 10)
        XCTAssertEqual(metrics.gripSpan, 22)
        XCTAssertEqual(metrics.depthScaleStep, 0.05)
        XCTAssertEqual(metrics.depthBrightnessStep, 0.03)
        XCTAssertEqual(metrics.titleGap, 8)
    }

    func testMotionMatchesTheOriginalLiterals() {
        XCTAssertEqual(motion.unveil, .spring(response: 0.5, dampingFraction: 0.64))
        XCTAssertEqual(motion.cardNudge, .spring(response: 0.3, dampingFraction: 0.7))
        XCTAssertEqual(motion.rowNudge, .spring(response: 0.35, dampingFraction: 0.7))
        XCTAssertEqual(motion.heightSettle, .spring(response: 0.3, dampingFraction: 0.85))
        XCTAssertEqual(motion.deleteGroup, .spring(response: 0.4, dampingFraction: 0.7))
        XCTAssertEqual(motion.gripFade, .easeOut(duration: 0.15))

        XCTAssertEqual(motion.collapseDelay, 0.25)
        XCTAssertEqual(motion.brushDwell, 0.4)
        XCTAssertEqual(motion.shooWindow, 1.5)
        XCTAssertEqual(motion.deleteConfirmTimeout, 3)

        XCTAssertEqual(motion.openStagger, 0.05)
        XCTAssertEqual(motion.gatherStagger, 0.025)

        XCTAssertEqual(motion.followStiffness, 700)
        XCTAssertEqual(motion.followDamping, 2 * sqrt(700) * 0.72, accuracy: 0.0001)
        XCTAssertEqual(motion.snapStiffness, 240)
        XCTAssertEqual(motion.snapDamping, 2 * sqrt(240) * 0.48, accuracy: 0.0001)
    }

    /// Every variant needs a distinct name: the menu checkmark and the saved choice both key off it.
    func testVariantNamesAreUniqueAndStandardIsFirst() {
        let names = PanelVariant.all.map(\.name)
        XCTAssertEqual(names.first, "Standard")
        XCTAssertEqual(Set(names).count, names.count, "duplicate variant name in \(names)")
    }
}
