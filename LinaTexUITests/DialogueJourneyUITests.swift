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
        // Use the content gutter to avoid the nested terminal's own scroll views.
        let low = scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.96, dy: 0.72))
        let high = scroll.coordinate(withNormalizedOffset: CGVector(dx: 0.96, dy: 0.28))
        for _ in 0..<16 {
            if element.exists && element.isHittable { return }
            low.press(forDuration: 0.05, thenDragTo: high)
        }
        for _ in 0..<20 {
            if element.exists && element.isHittable { return }
            high.press(forDuration: 0.05, thenDragTo: low)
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
        let result = app.descendants(matching: .any)["practice-result"].firstMatch
        let predicate = NSPredicate(format: "exists == true AND (label CONTAINS %@ OR value CONTAINS %@)", fragment, fragment)
        let observed = XCTNSPredicateExpectation(predicate: predicate, object: result)
        XCTAssertEqual(XCTWaiter.wait(for: [observed], timeout: 12), .completed, "Expected terminal result: \(fragment)", file: file, line: line)
    }

    @MainActor
    func testGuidePredictRetryAndFinishReturnsToItsCourse() {
        let app = launch()
        finishGuide(in: app, screenshotPrefix: "standard")

        let field = app.textFields["practice-command"]
        tap(field, in: app)
        let wrong = "cp config_backup.txt config.txt"
        field.typeText(wrong)
        capture("standard-command-entry", app: app)
        field.typeText("\n")
        expectResult("コピー元とコピー先が逆", in: app)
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
        let field = app.textFields["practice-command"]
        tap(field, in: app)
        field.typeText("cp")
        capture("large-text-keyboard-entry", app: app)
        field.typeText("\n")
        expectResult("引数が不足", in: app)
        tap(app.buttons["practice-retry"], in: app)
        XCTAssertEqual(field.value as? String, "cp")
        capture("large-text-retry", app: app)
    }
}
