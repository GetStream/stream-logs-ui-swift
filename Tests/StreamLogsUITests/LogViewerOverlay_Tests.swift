//
// Copyright © 2026 Stream.io Inc. All rights reserved.
//

@testable import StreamLogsUI
import UIKit
import XCTest

@available(iOS 16.0, *)
@MainActor
final class LogViewerOverlay_Tests: XCTestCase {
    private var floatingButtonStartsMinimized: Bool!

    override func setUp() async throws {
        try await super.setUp()
        floatingButtonStartsMinimized = LogViewer.floatingButtonStartsMinimized
    }

    override func tearDown() async throws {
        LogViewer.floatingButtonStartsMinimized = floatingButtonStartsMinimized
        floatingButtonStartsMinimized = nil
        try await super.tearDown()
    }

    // MARK: - Initial floating button layout

    func test_floatingButtonStartsMinimized_defaultsToTrue() {
        XCTAssertTrue(LogViewer.floatingButtonStartsMinimized)
    }

    func test_initialFloatingButtonLayout_byDefault_isStashedOnTheLeadingEdge() {
        XCTAssertEqual(
            LogViewerOverlay.initialFloatingButtonLayout(layoutDirection: .leftToRight),
            LogViewerFloatingButtonLayout(side: .left, isStashed: true)
        )
        XCTAssertEqual(
            LogViewerOverlay.initialFloatingButtonLayout(layoutDirection: .rightToLeft),
            LogViewerFloatingButtonLayout(side: .right, isStashed: true)
        )
    }

    func test_initialFloatingButtonLayout_notStartingMinimized_isVisibleOnTheLeadingEdge() {
        LogViewer.floatingButtonStartsMinimized = false

        XCTAssertEqual(
            LogViewerOverlay.initialFloatingButtonLayout(layoutDirection: .leftToRight),
            LogViewerFloatingButtonLayout(side: .left, isStashed: false)
        )
        XCTAssertEqual(
            LogViewerOverlay.initialFloatingButtonLayout(layoutDirection: .rightToLeft),
            LogViewerFloatingButtonLayout(side: .right, isStashed: false)
        )
    }

    // MARK: - Overlay view controller

    func test_viewController_stashedLayout_placesTheButtonStashedOnItsSide() {
        let layout = LogViewerFloatingButtonLayout(side: .left, isStashed: true)
        let viewController = makeViewController(layout: layout)
        let button = floatingButton(in: viewController)

        XCTAssertEqual(button.side, .left)
        XCTAssertTrue(button.isStashed)
        XCTAssertEqual(button.center, layout.center(in: viewController.view.bounds, safeAreaInsets: .zero))
    }

    func test_viewController_visibleLayout_placesTheButtonFullyVisibleOnItsSide() {
        let layout = LogViewerFloatingButtonLayout(side: .left, isStashed: false)
        let viewController = makeViewController(layout: layout)
        let button = floatingButton(in: viewController)

        XCTAssertEqual(button.side, .left)
        XCTAssertFalse(button.isStashed)
        XCTAssertEqual(button.center, layout.center(in: viewController.view.bounds, safeAreaInsets: .zero))
    }

    func test_viewController_buttonIsHiddenUntilShown() {
        let viewController = makeViewController(layout: LogViewerFloatingButtonLayout(side: .left, isStashed: true))
        let button = floatingButton(in: viewController)

        XCTAssertTrue(button.isHidden)

        viewController.setFloatingButtonHidden(false, animated: false)

        XCTAssertFalse(button.isHidden)
    }

    func test_viewController_activatingTheStashedButton_bringsItOutWithoutOpeningTheViewer() {
        let viewController = makeViewController(layout: LogViewerFloatingButtonLayout(side: .left, isStashed: true))
        var openedViewerCount = 0
        viewController.onOpenViewer = { openedViewerCount += 1 }
        let button = floatingButton(in: viewController)

        _ = button.accessibilityActivate()

        XCTAssertFalse(button.isStashed)
        XCTAssertEqual(button.side, .left)
        XCTAssertEqual(
            button.center,
            LogViewerFloatingButtonLayout(side: .left).center(in: viewController.view.bounds, safeAreaInsets: .zero)
        )
        XCTAssertEqual(openedViewerCount, 0)

        _ = button.accessibilityActivate()

        XCTAssertEqual(openedViewerCount, 1)
    }

    // MARK: - Helpers

    private func makeViewController(layout: LogViewerFloatingButtonLayout) -> LogViewerOverlayViewController {
        let viewController = LogViewerOverlayViewController(layout: layout)
        viewController.view.frame = CGRect(x: 0, y: 0, width: 390, height: 844)
        viewController.view.layoutIfNeeded()
        return viewController
    }

    private func floatingButton(in viewController: LogViewerOverlayViewController) -> LogViewerFloatingButton {
        let button = viewController.view.subviews.lazy.compactMap { $0 as? LogViewerFloatingButton }.first
        XCTAssertNotNil(button)
        return button ?? LogViewerFloatingButton()
    }
}
