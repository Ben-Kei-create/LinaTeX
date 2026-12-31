import XCTest

final class DialogueJourneyUITests: XCTestCase {
    @MainActor
    private func launch(largeText: Bool = false) -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["LINATEX_UI_TEST_SUITE"] = "LinaTeX-UITest-" + UUID().uuidString
        if largeText { app.launchEnvironment["LINATEX_UI_TEST_LARGE_TEXT"] = "1" }
        app.launch()
        return app
    }

    @MainActor
    private func action(_ label: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons["guide-action-" + label]
    }

    @MainActor
    private func scrollTo(_ element: XCUIElement, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let scroll = app.scrollViews["lesson-scroll"]
        XCTAssertTrue(scroll.waitForExistence(timeout: 12), "Lesson scroll view not found", file: file, line: line)
        // Drag within actual content, not the empty outer gutter. Choose the
        // direction from the element frame and log movement; change lanes if a
        // nested control consumes a drag instead of blindly reversing at the end.
        var lane = 0
        let lanes: [CGFloat] = [0.85, 0.15, 0.50]
        for attempt in 0..<24 {
            if element.exists && element.isHittable { return }
            let before = element.exists ? element.frame.midY : nil
            let center = scroll.frame.midY
            let moveDown = before.map { $0 >= center } ?? true
            let x = lanes[lane]
            let low = scroll.coordinate(withNormalizedOffset: CGVector(dx: x, dy: 0.80))
            let high = scroll.coordinate(withNormalizedOffset: CGVector(dx: x, dy: 0.20))
            if moveDown {
                low.press(forDuration: 0.05, thenDragTo: high)
            } else {
                high.press(forDuration: 0.05, thenDragTo: low)
            }
            let after = element.exists ? element.frame.midY : nil
            print("Scroll reachability attempt \(attempt + 1): lane=\(x), before=\(String(describing: before)), after=\(String(describing: after)), viewport=\(scroll.frame)")
            if let before, let after, abs(after - before) < 8 {
                lane = (lane + 1) % lanes.count
            }
        }
        if !(element.exists && element.isHittable) {
            capture("unreachable-control", app: app)
        }
        XCTAssertTrue(element.exists && element.isHittable, "Element is not reachable: \(element.debugDescription)", file: file, line: line)
    }

    @MainActor
    private func tap(_ element: XCUIElement, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        scrollTo(element, in: app, file: file, line: line)
        XCTAssertTrue(element.isEnabled, "Control is disabled", file: file, line: line)
        element.tap()
    }

    @MainActor
    private func capture(_ name: String, app: XCUIApplication) {
        let artifact = XCTAttachment(screenshot: app.screenshot())
        artifact.name = name
        artifact.lifetime = .keepAlways
        add(artifact)
    }

    @MainActor
    private func finishGuide(in app: XCUIApplication, screenshotPrefix: String) {
        let reason = action("理由を確認する", in: app)
        XCTAssertTrue(reason.waitForExistence(timeout: 12))
        XCTAssertFalse(reason.isEnabled, "Explanation must stay locked until a prediction is made")
        let wrongPrediction = app.buttons["guide-choice-0"]
        tap(wrongPrediction, in: app)
        tap(reason, in: app)
        let feedback = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "元の名前がなくなります")).firstMatch
        scrollTo(feedback, in: app)
        capture(screenshotPrefix + "-guide-feedback", app: app)
        tap(action("次の会話へ", in: app), in: app)
        tap(action("考えたので解説を見る", in: app), in: app)
        tap(action("ガイドを終える", in: app), in: app)
        tap(action("実践へ進む", in: app), in: app)
    }

    @MainActor
    private func expectResult(_ fragment: String, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        // TerminalPanel exposes the result as a single accessibility element
        // (XCUI Other). Avoid querying every descendant of the application.
        let result = app.otherElements["practice-result"].firstMatch
        let predicate = NSPredicate(format: "exists == true AND (label CONTAINS %@ OR value CONTAINS %@)", fragment, fragment)
        let observed = XCTNSPredicateExpectation(predicate: predicate, object: result)
        // Runs on the hosted iPhone simulators have stalled individual
        // accessibility queries for >20 s even when the result is on screen.
        // Keep the exact content assertion, but allow queries to settle.
        let outcome = XCTWaiter.wait(for: [observed], timeout: 45)
        if outcome != .completed {
            capture("terminal-result-timeout", app: app)
            print("Expected result: \(fragment); AX result: \(result.debugDescription)")
        }
        XCTAssertEqual(outcome, .completed, "Expected terminal result: \(fragment)", file: file, line: line)
    }

    @MainActor
    func testGuidePredictRetryAndFinishReturnsToItsCourse() {
        let app = launch()
        finishGuide(in: app, screenshotPrefix: "standard")

        let field = app.textFields["practice-command"]
        tap(field, in: app)
        let wrong = "cp config_backup.txt config.txt"
        field.typeText(wrong)
        let guideFooter = app.buttons["lesson-footer-guide"]
        let adPreview = app.staticTexts["広告プレビュー"]
        XCTAssertTrue(app.keyboards.firstMatch.exists, "The software keyboard must be active while editing")
        let hidden = [guideFooter, adPreview].map {
            XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: $0)
        }
        XCTAssertEqual(XCTWaiter.wait(for: hidden, timeout: 20), .completed, "Tabs and ad should not occupy the keyboard viewport")
        capture("standard-command-entry", app: app)
        field.typeText("\n")
        expectResult("コピー元とコピー先が逆", in: app)
        XCTAssertTrue(guideFooter.waitForExistence(timeout: 20), "Tabs must return after keyboard dismissal")
        XCTAssertTrue(adPreview.waitForExistence(timeout: 20), "Ad preview must return after keyboard dismissal")
        capture("standard-reversed-arguments", app: app)

        tap(app.buttons["practice-retry"], in: app)
        XCTAssertEqual(field.value as? String, wrong, "Retry should preserve the command for correction")
        // Retry restores focus; tap the trailing side so deletion starts at the
        // end even if the insertion point was changed by the previous tap.
        scrollTo(field, in: app)
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: wrong.count))
        field.typeText("cp config.txt config_backup.txt")
        field.typeText("\n")
        expectResult("config.txt  config_backup.txt", in: app)
        expectResult("元と控えの内容は同じ", in: app)
        capture("standard-verified-copy", app: app)
        tap(app.buttons["practice-finish"], in: app)

        let courseBack = app.buttons["コース一覧に戻る"]
        XCTAssertTrue(courseBack.waitForExistence(timeout: 12), "Confirmed completion should return to the course")
        // Wait past the removed 2.2-second overlay callback. The course must
        // remain visible rather than being popped by stale navigation.
        RunLoop.current.run(until: Date().addingTimeInterval(2.6))
        XCTAssertTrue(courseBack.exists)
        XCTAssertFalse(app.buttons["practice-finish"].exists)
        capture("standard-returned-course", app: app)
    }

    @MainActor
    func testLargeTextGuideAndKeyboardEntryRemainReachable() {
        let app = launch(largeText: true)
        finishGuide(in: app, screenshotPrefix: "large-text")
        // Exercise the actual accessibility shortcut; the field must be on screen
        // without relying on a multi-screen swipe sequence after the jump.
        let jump = app.buttons["practice-jump"]
        XCTAssertTrue(jump.waitForExistence(timeout: 12))
        XCTAssertTrue(jump.isHittable)
        jump.tap()
        let field = app.textFields["practice-command"]
        let reachable = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true AND hittable == true"), object: field)
        // The compact simulator's first-run system notification can stall
        // accessibility queries; keep the same strict hittability predicate
        // while allowing it sufficient time to finish.
        let reachability = XCTWaiter.wait(for: [reachable], timeout: 20)
        if reachability != .completed {
            capture("large-text-unreachable-input-after-jump", app: app)
            print("Input shortcut diagnostics: \(field.debugDescription)")
        }
        XCTAssertEqual(reachability, .completed, "Input shortcut must reveal the actual field")
        field.tap()
        field.typeText("cp")
        capture("large-text-keyboard-entry", app: app)
        field.typeText("\n")
        expectResult("引数が不足", in: app)
        XCTAssertTrue(jump.waitForExistence(timeout: 12))
        jump.tap()
        tap(app.buttons["practice-retry"], in: app)
        XCTAssertEqual(field.value as? String, "cp")
        capture("large-text-retry", app: app)
    }
}
