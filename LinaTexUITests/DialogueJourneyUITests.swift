import XCTest

final class DialogueJourneyUITests: XCTestCase {
    private var maximumTextJourney = false
    @MainActor
    private func launch(largeText: Bool = false, storage: Bool = false, maximumText: Bool = false, log: Bool = false, permission: Bool = false, files: Bool = false, home: Bool = false) -> XCUIApplication {
        continueAfterFailure = false
        maximumTextJourney = maximumText
        let app = XCUIApplication()
        app.launchEnvironment["LINATEX_UI_TEST_SUITE"] = "LinaTeX-UITest-" + UUID().uuidString
        if maximumText { app.launchEnvironment["LINATEX_UI_TEST_LARGE_TEXT"] = "maximum" }
        else if largeText { app.launchEnvironment["LINATEX_UI_TEST_LARGE_TEXT"] = "1" }
        if storage { app.launchEnvironment["LINATEX_UI_TEST_SCENARIO"] = "storage" }
        else if log { app.launchEnvironment["LINATEX_UI_TEST_SCENARIO"] = "log" }
        else if permission { app.launchEnvironment["LINATEX_UI_TEST_SCENARIO"] = "permission" }
        else if files { app.launchEnvironment["LINATEX_UI_TEST_SCENARIO"] = "files" }
        else if home { app.launchEnvironment["LINATEX_UI_TEST_SCENARIO"] = "home" }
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
            let frame = scroll.frame
            // UIAccessibility reports the ScrollView's geometric frame, which
            // can include the pinned safe-area controls. Drag inside the actual
            // exposed content instead of starting the gesture on the footer.
            var bottom = frame.maxY
            if maximumTextJourney {
                for id in ["guide-choice-jump", "guide-action-理由を確認する",
                           "guide-action-考えたので解説を見る", "guide-action-次の会話へ",
                           "guide-action-ガイドを終える", "guide-action-実践へ進む",
                           "scenario-jump"] {
                    let pinned = app.buttons[id]
                    if pinned.exists, pinned.frame.minY > frame.minY {
                        bottom = min(bottom, pinned.frame.minY)
                    }
                }
            }
            let usableHeight = bottom - frame.minY
            XCTAssertGreaterThan(usableHeight, 50, "Lesson content must have usable scroll area", file: file, line: line)
            let center = frame.minY + usableHeight / 2
            let moveDown = before.map { $0 >= center } ?? true
            let x = lanes[lane]
            let low = scroll.coordinate(withNormalizedOffset: CGVector(dx: x, dy: (usableHeight * 0.80) / frame.height))
            let high = scroll.coordinate(withNormalizedOffset: CGVector(dx: x, dy: (usableHeight * 0.20) / frame.height))
            if moveDown {
                low.press(forDuration: 0.05, thenDragTo: high)
            } else {
                high.press(forDuration: 0.05, thenDragTo: low)
            }
            let after = element.exists ? element.frame.midY : nil
            print("Scroll reachability attempt \(attempt + 1): lane=\(x), before=\(String(describing: before)), after=\(String(describing: after)), viewport=\(scroll.frame), usableBottom=\(bottom)")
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
        // A novice must receive the actual pre-teaching and worked example
        // before being asked to infer the purpose of cp.
        let teaching = app.staticTexts["guide-teaching-text"]
        let exampleBefore = app.staticTexts["guide-example-before"]
        let exampleCommand = app.staticTexts["guide-example-command"]
        let exampleAfter = app.staticTexts["guide-example-after"]
        let question = app.staticTexts["guide-question-text"]
        XCTAssertTrue(teaching.waitForExistence(timeout: 15))
        XCTAssertTrue(teaching.label.contains("cp"), "The prerequisite must explain the command")
        XCTAssertTrue(exampleBefore.exists && exampleCommand.exists && exampleAfter.exists)
        XCTAssertTrue(exampleBefore.label.contains("lesson.txt"))
        XCTAssertTrue(exampleCommand.label.contains("cp lesson.txt lesson.bak"))
        XCTAssertTrue(exampleAfter.label.contains("lesson.txt  lesson.bak"))
        XCTAssertTrue(exampleAfter.label.contains("color=blue"))
        XCTAssertFalse(exampleCommand.label.contains("notes.bak"), "The worked example must differ from the upcoming question")
        XCTAssertFalse(exampleCommand.label.contains("config_backup.txt"), "Teach using a different example than the practical test")
        XCTAssertTrue(question.exists)
        XCTAssertLessThan(teaching.frame.minY, question.frame.minY, "Teaching must precede the question in reading order")
        scrollTo(teaching, in: app)
        capture(screenshotPrefix + "-lesson-teaching-first", app: app)
        scrollTo(exampleCommand, in: app)
        capture(screenshotPrefix + "-lesson-worked-example", app: app)
        let reason = action("理由を確認する", in: app)
        XCTAssertTrue(reason.waitForExistence(timeout: 12))
        XCTAssertFalse(reason.isEnabled, "Answer feedback must stay locked until a prediction is made")
        let wrongPrediction = app.buttons["guide-choice-0"]
        tap(wrongPrediction, in: app)
        // Verify the chosen answer, not just that some answer unlocked reveal.
        // A scroll gesture must not silently change the learner's choice.
        let selected = XCTNSPredicateExpectation(predicate: NSPredicate(format: "selected == true OR value == %@", "選択中"), object: wrongPrediction)
        XCTAssertEqual(XCTWaiter.wait(for: [selected], timeout: 15), .completed,
                       "The intended wrong prediction must be selected")
        scrollTo(reason, in: app)
        XCTAssertTrue(wrongPrediction.isSelected || wrongPrediction.value as? String == "選択中", "Scrolling to explanation must preserve the choice")
        XCTAssertTrue(reason.isEnabled)
        reason.tap()
        let next = action("次の会話へ", in: app)
        if !next.waitForExistence(timeout: 12) {
            // The hosted standard simulator previously left the selected
            // answer intact with the reveal button still visible after a tap.
            // Retry the same deliberate action once only if it did not advance.
            capture(screenshotPrefix + "-guide-reveal-not-activated", app: app)
            XCTAssertTrue(reason.exists && reason.isEnabled,
                          "Reveal must either advance or still offer the same action")
            XCTAssertTrue(wrongPrediction.isSelected || wrongPrediction.value as? String == "選択中")
            tap(reason, in: app)
            XCTAssertTrue(next.waitForExistence(timeout: 12),
                          "Reveal must advance to the explanation")
        }
        let feedback = app.staticTexts["guide-feedback-text"]
        let expected = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true AND label CONTAINS %@", "元の名前がなくなります"), object: feedback)
        let observed = XCTWaiter.wait(for: [expected], timeout: 25)
        if observed != .completed {
            capture(screenshotPrefix + "-guide-feedback-mismatch", app: app)
            print("Expected chosen-answer feedback; actual guide: \(app.debugDescription)")
        }
        XCTAssertEqual(observed, .completed, "The explanation must address the selected mv prediction")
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
        let prompt = app.descendants(matching: .any)["guide-conversation-prompt"].firstMatch
        XCTAssertTrue(prompt.waitForExistence(timeout: 15), "Situation and question should form one readable guide panel")
        capture("standard-guide-combined-prompt", app: app)
        finishGuide(in: app, screenshotPrefix: "standard")

        // Before the command, the visual fixture shows only the initial files.
        let oldSource = app.descendants(matching: .any)["file-before-0"].firstMatch
        let oldCopy = app.descendants(matching: .any)["file-before-1"].firstMatch
        let newCopy = app.descendants(matching: .any)["file-after-1"].firstMatch
        XCTAssertTrue(oldSource.waitForExistence(timeout: 15))
        XCTAssertTrue(oldSource.label.contains("config.txt"))
        XCTAssertTrue((oldSource.value as? String ?? "").contains("mode=development"))
        XCTAssertEqual(oldCopy.value as? String, "ファイルなし")
        XCTAssertFalse(newCopy.exists, "Do not preview successful output before the command")
        // Deliberately make the move-like prediction, then compare with verified copy.
        let predictsMove = app.buttons["file-predict-moves"]
        tap(predictsMove, in: app)
        let chosen = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", "選択中"), object: predictsMove)
        XCTAssertEqual(XCTWaiter.wait(for: [chosen], timeout: 15), .completed)
        capture("standard-copy-before-diagram", app: app)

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
        XCTAssertFalse(newCopy.exists, "An invalid command must not reveal a successful after diagram")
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
        // Refer back to the actual teaching without resetting a validated
        // command, prediction or result by switching lesson tabs.
        let reference = app.buttons["practice-teaching-reference"]
        tap(reference, in: app)
        let closeReference = app.buttons["practice-reference-close"]
        XCTAssertTrue(closeReference.waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["guide-teaching-text"].firstMatch.exists)
        capture("standard-practice-reference", app: app)
        closeReference.tap()
        expectResult("元と控えの内容は同じ", in: app)
        XCTAssertEqual(field.value as? String, "cp config.txt config_backup.txt")
        // The old guide tab is now a safe reference entrance as well.
        tap(app.buttons["lesson-footer-guide"], in: app)
        XCTAssertTrue(closeReference.waitForExistence(timeout: 15))
        closeReference.tap()
        expectResult("元と控えの内容は同じ", in: app)
        XCTAssertEqual(field.value as? String, "cp config.txt config_backup.txt")
        let newSource = app.descendants(matching: .any)["file-after-0"].firstMatch
        XCTAssertTrue(newCopy.waitForExistence(timeout: 15))
        XCTAssertTrue(newSource.label.contains("config.txt"))
        XCTAssertTrue(newCopy.label.contains("config_backup.txt"))
        XCTAssertEqual(newSource.value as? String, "ファイルあり、内容 mode=development")
        XCTAssertEqual(newCopy.value as? String, newSource.value as? String)
        let comparison = app.descendants(matching: .any)["file-diagram-prediction-result"].firstMatch
        XCTAssertTrue(comparison.waitForExistence(timeout: 15))
        XCTAssertTrue(comparison.label.contains("予想と違いました"))
        scrollTo(comparison, in: app)
        capture("standard-copy-after-diagram", app: app)
        let rewardStatus = app.descendants(matching: .any)["lesson-reward-status"].firstMatch
        XCTAssertTrue(rewardStatus.waitForExistence(timeout: 15))
        XCTAssertTrue(rewardStatus.label.contains("150 XP"))
        XCTAssertTrue(rewardStatus.label.contains("未確定"))
        scrollTo(rewardStatus, in: app)
        capture("standard-copy-pending-xp", app: app)
        let finish = app.buttons["practice-finish"]
        let courseBack = app.buttons["コース一覧に戻る"]
        tap(finish, in: app)

        // On the hosted compact simulator a delayed tap previously left the
        // correct transcript and enabled finish button on screen. Capture
        // that state, then retry only the same still-uncommitted action.
        if !courseBack.waitForExistence(timeout: 12) {
            capture("standard-copy-finish-not-activated", app: app)
            XCTAssertTrue(finish.exists && finish.isEnabled,
                          "Completion must either return to the course or still offer the same enabled finish")
            expectResult("元と控えの内容は同じ", in: app)
            scrollTo(finish, in: app)
            if !courseBack.exists {
                XCTAssertTrue(finish.exists && finish.isEnabled)
                finish.tap()
            }
            XCTAssertTrue(courseBack.waitForExistence(timeout: 12),
                          "Confirmed completion should return to the course after one deliberate retry")
        }
        XCTAssertTrue(courseBack.exists, "Confirmed completion should return to the course")
        // Wait past the removed 2.2-second overlay callback. The course must
        // remain visible rather than being popped by stale navigation.
        RunLoop.current.run(until: Date().addingTimeInterval(2.6))
        XCTAssertTrue(courseBack.exists)
        XCTAssertFalse(app.buttons["practice-finish"].exists)
        capture("standard-returned-course", app: app)
        let nextLesson = app.buttons["course-next-lesson"]
        XCTAssertTrue(nextLesson.waitForExistence(timeout: 15))
        XCTAssertTrue(nextLesson.label.contains("カーネル・ディストリビューション・GNU"),
                      "Course recommendation must point to the first unfinished lesson")

        // A repeated UI confirmation must not duplicate either the one-time
        // 50 XP command reward or the 100 XP lesson completion.
        courseBack.tap()
        let xp = app.descendants(matching: .any)["home-xp-stat"].firstMatch
        let exactXP = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true AND (label CONTAINS %@ OR value == %@)", "150 XP", "150 XP"), object: xp)
        XCTAssertEqual(XCTWaiter.wait(for: [exactXP], timeout: 20), .completed,
                       "Copy completion must award exactly 150 XP, including any repeated confirmation")
        let unmeasured = app.descendants(matching: .any)["home-accuracy-stat"].firstMatch
        let honest = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true AND (label CONTAINS %@ OR value CONTAINS %@)", "未計測", "未計測"), object: unmeasured)
        XCTAssertEqual(XCTWaiter.wait(for: [honest], timeout: 20), .completed,
                       "A lesson completed after wrong attempts must not be presented as 100% accuracy")
        capture("standard-copy-completed-home-xp", app: app)

        // Relaunch the same isolated suite, not a fresh/seeded profile.
        // Completed progress and guide state are restored from actual prior work.
        app.terminate()
        app.launch()
        tap(action("実践へ進む", in: app), in: app)
        let reviewField = app.textFields["practice-command"]
        tap(reviewField, in: app)
        reviewField.typeText("cp config.txt config_backup.txt")
        reviewField.typeText("\n")
        expectResult("元と控えの内容は同じ", in: app)
        XCTAssertTrue(rewardStatus.waitForExistence(timeout: 15))
        XCTAssertTrue(rewardStatus.label.contains("復習"))
        XCTAssertTrue(rewardStatus.label.contains("追加XPなし"))
        XCTAssertFalse(rewardStatus.label.contains("150 XP"))
        scrollTo(rewardStatus, in: app)
        capture("standard-copy-review-no-xp", app: app)
        tap(finish, in: app)
        XCTAssertTrue(courseBack.waitForExistence(timeout: 12))
        courseBack.tap()
        let reviewXP = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true AND (label CONTAINS %@ OR value == %@)", "150 XP", "150 XP"), object: xp)
        XCTAssertEqual(XCTWaiter.wait(for: [reviewXP], timeout: 20), .completed,
                       "A successful review must not increase the first completion reward")
        capture("standard-copy-reviewed-home-xp", app: app)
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

    @MainActor
    private func jumpToScenarioControl(_ target: XCUIElement, in app: XCUIApplication) {
        let jump = app.buttons["scenario-jump"]
        XCTAssertTrue(jump.waitForExistence(timeout: 12))
        XCTAssertTrue(jump.isHittable)
        jump.tap()
        let reachable = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true AND hittable == true"), object: target)
        let outcome = XCTWaiter.wait(for: [reachable], timeout: 20)
        if outcome != .completed { capture("maximum-text-storage-unreachable-jump", app: app) }
        XCTAssertEqual(outcome, .completed, "Maximum-text shortcut must reveal the actual control")
    }

    @MainActor
    private func expectRevealedChoice(_ index: Int, value: String, in app: XCUIApplication) {
        let row = app.descendants(matching: .any)["scenario-reasoning-choice-\(index)"].firstMatch
        let expected = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true AND value == %@", value), object: row)
        XCTAssertEqual(XCTWaiter.wait(for: [expected], timeout: 15), .completed,
                       "Revealed choice must expose its result in text to VoiceOver")
        XCTAssertFalse(app.buttons["scenario-reasoning-choice-\(index)"].exists,
                       "Revealed answers are reference rows, not tappable controls")
    }

    @MainActor
    private func enterScenarioCommand(_ command: String, in app: XCUIApplication, maximumText: Bool, screenshotPrefix: String) {
        let field = app.textFields["scenario-command"]
        if maximumText { jumpToScenarioControl(field, in: app) }
        tap(field, in: app)
        let keyboard = app.keyboards.firstMatch
        if !keyboard.waitForExistence(timeout: 8) {
            // A compact-device scroll/tap previously left the field visible
            // but unfocused. Capture that state and retry exactly once before
            // sending any keystrokes, rather than typing into another control.
            capture(screenshotPrefix + "-input-not-focused", app: app)
            tap(field, in: app)
        }
        guard keyboard.waitForExistence(timeout: 12) else {
            capture(screenshotPrefix + "-keyboard-missing", app: app)
            XCTFail("Scenario command must receive keyboard focus before typing")
            return
        }
        let initialValue = field.value as? String ?? ""
        XCTAssertTrue(initialValue.isEmpty || initialValue == "コマンドを入力",
                      "Each step must start with an empty command, got \(initialValue)")
        field.typeText(command)
        XCTAssertEqual(field.value as? String, command, "The intended command must be entered before submission")
        if maximumText && command.hasPrefix("df ") {
            XCTAssertTrue(app.keyboards.firstMatch.exists)
            capture(screenshotPrefix + "-keyboard", app: app)
        }
        field.typeText("\n")
    }

    @MainActor
    private func finishScenarioGuide(in app: XCUIApplication, maximumText: Bool, correctChoices: [Int]) {
        tap(action("考えたので解説を見る", in: app), in: app)
        tap(action("次の会話へ", in: app), in: app)
        // Each turn teaches the command on a different example target.
        for (index, correct) in correctChoices.enumerated() {
            let reveal = action("理由を確認する", in: app)
            XCTAssertTrue(reveal.waitForExistence(timeout: 12))
            XCTAssertFalse(reveal.isEnabled)
            if maximumText {
                let jump = app.buttons["guide-choice-jump"]
                XCTAssertTrue(jump.waitForExistence(timeout: 12))
                XCTAssertTrue(jump.isHittable)
                jump.tap()
                let firstChoice = app.buttons["guide-choice-0"]
                let reachable = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true AND hittable == true"), object: firstChoice)
                let outcome = XCTWaiter.wait(for: [reachable], timeout: 20)
                if outcome != .completed { capture("maximum-text-storage-guide-unreachable-choice", app: app) }
                XCTAssertEqual(outcome, .completed, "The choice shortcut must make the actual first choice reachable")
            }
            let choice = app.buttons["guide-choice-\(correct)"]
            tap(choice, in: app)
            if maximumText {
                let selected = XCTNSPredicateExpectation(predicate: NSPredicate(format: "selected == true OR value == %@", "選択中"), object: choice)
                XCTAssertEqual(XCTWaiter.wait(for: [selected], timeout: 15), .completed,
                               "The actual intended guide choice must be selected")
            }
            tap(reveal, in: app)
            tap(action(index == correctChoices.count - 1 ? "ガイドを終える" : "次の会話へ", in: app), in: app)
        }
        tap(action("実践へ進む", in: app), in: app)
    }

    @MainActor
    private func assertReasoningLocked(in app: XCUIApplication) {
        let reveal = app.buttons["scenario-reasoning-reveal"]
        let next = app.buttons["scenario-next-step"]
        XCTAssertTrue(reveal.waitForExistence(timeout: 12))
        XCTAssertFalse(reveal.isEnabled, "A judgment is required before explanation")
        XCTAssertTrue(next.exists)
        XCTAssertFalse(next.isEnabled, "Command success alone cannot advance this checkpoint")
        XCTAssertFalse(app.descendants(matching: .any)["scenario-reasoning-feedback"].firstMatch.exists,
                       "The explanation must not appear before a judgment")
    }

    @MainActor
    private func expectReasoningFeedback(_ fragment: String, in app: XCUIApplication) {
        let feedback = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", fragment)).firstMatch
        XCTAssertTrue(feedback.waitForExistence(timeout: 20), "Missing explanation: \(fragment)")
        scrollTo(feedback, in: app)
    }

    @MainActor
    func testStorageScenarioRequiresEvidenceBeforeFinishing() {
        runStorageJourney(maximumText: false)
    }

    @MainActor
    func testMaximumTextStorageScenarioRequiresEvidenceBeforeFinishing() {
        runStorageJourney(maximumText: true)
    }

    @MainActor
    private func runStorageJourney(maximumText: Bool) {
        let app = launch(storage: true, maximumText: maximumText)
        let screenshotPrefix = maximumText ? "maximum-text-storage" : "storage"
        finishScenarioGuide(in: app, maximumText: maximumText, correctChoices: [0, 1, 2])
        let reveal = app.buttons["scenario-reasoning-reveal"]
        let next = app.buttons["scenario-next-step"]

        enterScenarioCommand("df -h /home/learner", in: app, maximumText: maximumText, screenshotPrefix: screenshotPrefix)
        expectResult("100G 92G 8G 92%", in: app)
        assertReasoningLocked(in: app)
        if maximumText { jumpToScenarioControl(app.buttons["scenario-reasoning-choice-0"], in: app) }
        XCTAssertFalse(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "2 GiB の不足です")).firstMatch.exists)
        tap(app.buttons["scenario-reasoning-choice-0"], in: app)
        XCTAssertFalse(next.isEnabled)
        tap(reveal, in: app)
        expectReasoningFeedback("使用率だけでは必要な容量との差は分かりません", in: app)
        expectRevealedChoice(0, value: "選んだ選択肢、今回は不正解", in: app)
        expectRevealedChoice(1, value: "正しい選択肢", in: app)
        XCTAssertFalse(next.isEnabled, "Incorrect reasoning cannot advance")
        capture(screenshotPrefix + "-df-reconsider", app: app)
        if maximumText { jumpToScenarioControl(app.buttons["scenario-reasoning-retry"], in: app) }
        tap(app.buttons["scenario-reasoning-retry"], in: app)
        assertReasoningLocked(in: app)
        tap(app.buttons["scenario-reasoning-choice-1"], in: app)
        XCTAssertFalse(next.isEnabled, "A correct selection must still be explained")
        tap(reveal, in: app)
        expectReasoningFeedback("10 GiB − 空き 8 GiB = 2 GiB", in: app)
        capture(screenshotPrefix + "-df-evidence", app: app)
        if maximumText { jumpToScenarioControl(next, in: app) }
        tap(next, in: app)

        enterScenarioCommand("du -sh downloads projects archive", in: app, maximumText: maximumText, screenshotPrefix: screenshotPrefix)
        expectResult("archive が最大", in: app)
        XCTAssertFalse(reveal.exists, "The directory comparison has no additional reasoning gate")
        if maximumText { jumpToScenarioControl(next, in: app) }
        tap(next, in: app)

        enterScenarioCommand("find archive -type f -name '*.log' -mtime +30", in: app, maximumText: maximumText, screenshotPrefix: screenshotPrefix)
        expectResult("archive/old/review.log", in: app)
        expectResult("archive/session.log", in: app)
        expectResult("削除はしていません", in: app)
        assertReasoningLocked(in: app)
        if maximumText { jumpToScenarioControl(app.buttons["scenario-reasoning-choice-0"], in: app) }
        tap(app.buttons["scenario-reasoning-choice-1"], in: app)
        tap(reveal, in: app)
        expectReasoningFeedback("更新時刻は保存義務や削除の許可を示しません", in: app)
        XCTAssertFalse(next.isEnabled)
        tap(app.buttons["scenario-reasoning-retry"], in: app)
        assertReasoningLocked(in: app)
        tap(app.buttons["scenario-reasoning-choice-2"], in: app)
        XCTAssertFalse(next.isEnabled)
        tap(reveal, in: app)
        expectReasoningFeedback("2件の容量も保持方針も不明", in: app)
        capture(screenshotPrefix + "-final-evidence", app: app)
        tap(next, in: app)

        let courseBack = app.buttons["コース一覧に戻る"]
        XCTAssertTrue(courseBack.waitForExistence(timeout: 12))
        RunLoop.current.run(until: Date().addingTimeInterval(2.6))
        XCTAssertTrue(courseBack.exists)
        XCTAssertFalse(next.exists)
        courseBack.tap()
        let xp = app.descendants(matching: .any)["home-xp-stat"].firstMatch
        let exactXP = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true AND (label CONTAINS %@ OR value == %@)", "190 XP", "190 XP"), object: xp)
        XCTAssertEqual(XCTWaiter.wait(for: [exactXP], timeout: 20), .completed,
                       "Only three command successes (90 XP) and the completion (100 XP) should earn XP")
        capture(screenshotPrefix + "-completed-home-xp", app: app)
        if maximumText {
            // The score must not merely exist far below the initial viewport.
            let visibleXP = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true AND hittable == true"), object: xp)
            XCTAssertEqual(XCTWaiter.wait(for: [visibleXP], timeout: 10), .completed,
                           "Maximum-text home should expose the actual score without a scroll after completion")
        }
    }

    @MainActor
    func testLogScenarioPredictsMatchesAndReportsEvidenceNotIncidents() throws {
        let app = launch(log: true)
        finishScenarioGuide(in: app, maximumText: false, correctChoices: [1, 0, 2])
        let reveal = app.buttons["scenario-reasoning-reveal"]
        let next = app.buttons["scenario-next-step"]

        enterScenarioCommand("cat application.log", in: app, maximumText: false, screenshotPrefix: "log")
        expectResult("INFO: Server started", in: app)
        expectResult("WARNING: Memory low", in: app)
        expectResult("INFO: Recovered", in: app)
        XCTAssertFalse(app.buttons["pipeline-diagram-toggle"].exists, "The read stage must not reveal a filtering prediction")
        assertReasoningLocked(in: app)
        tap(app.buttons["scenario-reasoning-choice-2"], in: app)
        XCTAssertFalse(next.isEnabled)
        tap(reveal, in: app)
        expectReasoningFeedback("今回は文字列 ERROR に一致する行だけ", in: app)
        expectRevealedChoice(2, value: "選んだ選択肢、今回は不正解", in: app)
        expectRevealedChoice(1, value: "正しい選択肢", in: app)
        XCTAssertFalse(next.isEnabled)
        capture("log-prediction-reconsider", app: app)
        tap(app.buttons["scenario-reasoning-retry"], in: app)
        assertReasoningLocked(in: app)
        tap(app.buttons["scenario-reasoning-choice-1"], in: app)
        XCTAssertFalse(next.isEnabled, "Even the correct prediction requires the reason")
        tap(reveal, in: app)
        expectReasoningFeedback("INFO と WARNING は一致しない", in: app)
        tap(next, in: app)

        enterScenarioCommand("cat application.log | grep ERROR", in: app, maximumText: false, screenshotPrefix: "log")
        expectResult("ERROR: Connection timeout", in: app)
        expectResult("ERROR: Database failed", in: app)
        let filterResult = app.otherElements["practice-result"].firstMatch
        let filterOutput = try XCTUnwrap(filterResult.value as? String)
        XCTAssertTrue(filterOutput.contains("ERROR: Connection timeout"))
        XCTAssertTrue(filterOutput.contains("ERROR: Database failed"))
        XCTAssertFalse(filterOutput.contains("INFO:"))
        XCTAssertFalse(filterOutput.contains("WARNING:"))
        XCTAssertFalse(reveal.exists, "The filter is the experiment verifying the prior prediction")
        capture("log-filter-evidence", app: app)
        let pipelineDiagram = app.buttons["pipeline-diagram-toggle"]
        tap(pipelineDiagram, in: app)
        let sourceStage = app.descendants(matching: .any)["pipeline-source"].firstMatch
        let filterStage = app.descendants(matching: .any)["pipeline-filter"].firstMatch
        XCTAssertTrue(sourceStage.waitForExistence(timeout: 12))
        XCTAssertEqual(sourceStage.value as? String, "5 行")
        XCTAssertEqual(filterStage.value as? String, "2 行")
        XCTAssertFalse(app.descendants(matching: .any)["pipeline-count"].firstMatch.exists)
        scrollTo(filterStage, in: app)
        capture("log-filter-diagram", app: app)
        tap(pipelineDiagram, in: app)
        tap(next, in: app)

        // The compact alternative grep ... | wc -l is also a valid exact count.
        enterScenarioCommand("grep ERROR application.log | wc -l", in: app, maximumText: false, screenshotPrefix: "log")
        expectResult("全 5 行のうち、ERROR は 2 行", in: app)
        tap(pipelineDiagram, in: app)
        let countStage = app.descendants(matching: .any)["pipeline-count"].firstMatch
        XCTAssertTrue(countStage.waitForExistence(timeout: 12))
        XCTAssertEqual(countStage.value as? String, "2")
        scrollTo(countStage, in: app)
        capture("log-count-diagram", app: app)
        tap(pipelineDiagram, in: app)
        assertReasoningLocked(in: app)
        tap(app.buttons["scenario-reasoning-choice-0"], in: app)
        tap(reveal, in: app)
        expectReasoningFeedback("行数は障害の件数と同じとは限りません", in: app)
        XCTAssertFalse(next.isEnabled, "The incident-count misconception must not finish the lesson")
        capture("log-report-reconsider", app: app)
        tap(app.buttons["scenario-reasoning-retry"], in: app)
        assertReasoningLocked(in: app)
        tap(app.buttons["scenario-reasoning-choice-2"], in: app)
        XCTAssertFalse(next.isEnabled)
        tap(reveal, in: app)
        expectReasoningFeedback("対象ログの一致行数", in: app)
        capture("log-report-evidence", app: app)
        let rewardStatus = app.descendants(matching: .any)["lesson-reward-status"].firstMatch
        XCTAssertTrue(rewardStatus.waitForExistence(timeout: 15))
        XCTAssertTrue(rewardStatus.label.contains("190 XP"))
        XCTAssertTrue(rewardStatus.label.contains("未確定"))
        scrollTo(rewardStatus, in: app)
        capture("log-pending-completion-xp", app: app)
        tap(next, in: app)

        let courseBack = app.buttons["コース一覧に戻る"]
        XCTAssertTrue(courseBack.waitForExistence(timeout: 12))
        RunLoop.current.run(until: Date().addingTimeInterval(2.6))
        XCTAssertTrue(courseBack.exists)
        XCTAssertFalse(next.exists)
        courseBack.tap()
        let xp = app.descendants(matching: .any)["home-xp-stat"].firstMatch
        let exactXP = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true AND (label CONTAINS %@ OR value == %@)", "190 XP", "190 XP"), object: xp)
        XCTAssertEqual(XCTWaiter.wait(for: [exactXP], timeout: 20), .completed,
                       "Reasoning retries must not award XP beyond 3 command successes and completion")
        capture("log-completed-home-xp", app: app)

        // This isolated suite answered both log judgments incorrectly first,
        // then correctly on reconsideration. No other exercise is measured.
        let statistics = app.buttons["home-statistics"]
        let homeScroll = app.scrollViews.firstMatch
        XCTAssertTrue(homeScroll.waitForExistence(timeout: 15))
        for _ in 0..<8 {
            if statistics.exists && statistics.isHittable { break }
            homeScroll.swipeUp()
        }
        XCTAssertTrue(statistics.exists && statistics.isHittable, "Statistics must be reachable from home")
        statistics.tap()
        let expected = [
            ("reasoning-evidence-coverage", "2 /"),
            ("reasoning-evidence-first", "0 / 2 問"),
            ("reasoning-evidence-reconsidered", "2 / 2 問")
        ]
        for (id, label) in expected {
            let stat = app.descendants(matching: .any)[id].firstMatch
            let evidence = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true AND label CONTAINS %@", label), object: stat)
            XCTAssertEqual(XCTWaiter.wait(for: [evidence], timeout: 20), .completed,
                           "Measured scenario reasoning must stay separate from XP and lesson completion")
        }
        let reconsidered = app.descendants(matching: .any)["reasoning-evidence-reconsidered"].firstMatch
        for _ in 0..<8 {
            if reconsidered.isHittable { break }
            app.scrollViews.firstMatch.swipeUp()
        }
        XCTAssertTrue(reconsidered.isHittable)
        capture("log-measured-reasoning-statistics", app: app)
    }

    @MainActor
    func testPermissionScenarioInterpretsModesAndInvestigatesAccess() {
        let app = launch(permission: true)
        finishScenarioGuide(in: app, maximumText: false, correctChoices: [0])
        let reveal = app.buttons["scenario-reasoning-reveal"]
        let next = app.buttons["scenario-next-step"]

        let permissionDiagram = app.buttons["permission-diagram-toggle"]
        XCTAssertFalse(permissionDiagram.exists, "The target permissions must not be shown before execution")
        enterScenarioCommand("chmod 755 publish.sh", in: app, maximumText: false, screenshotPrefix: "permission")
        expectResult("-rw-r--r-- 1 learner qa", in: app)
        expectResult("-rwxr-xr-x 1 learner qa", in: app)
        tap(permissionDiagram, in: app)
        let ownerRow = app.descendants(matching: .any)["permission-diagram-row-0"].firstMatch
        let groupRow = app.descendants(matching: .any)["permission-diagram-row-1"].firstMatch
        let otherRow = app.descendants(matching: .any)["permission-diagram-row-2"].firstMatch
        XCTAssertTrue(ownerRow.waitForExistence(timeout: 12))
        XCTAssertEqual(ownerRow.value as? String, "変更前 rw-、変更後 rwx")
        XCTAssertEqual(groupRow.value as? String, "変更前 r--、変更後 r-x")
        XCTAssertEqual(otherRow.value as? String, "変更前 r--、変更後 r-x")
        scrollTo(groupRow, in: app)
        capture("permission-mode-diagram", app: app)
        tap(permissionDiagram, in: app)
        assertReasoningLocked(in: app)
        tap(app.buttons["scenario-reasoning-choice-0"], in: app)
        XCTAssertFalse(next.isEnabled)
        tap(reveal, in: app)
        expectReasoningFeedback("x は実行、w は書き込みの別の権限", in: app)
        expectRevealedChoice(0, value: "選んだ選択肢、今回は不正解", in: app)
        expectRevealedChoice(1, value: "正しい選択肢", in: app)
        XCTAssertFalse(next.isEnabled, "Confusing execution and write bits must not advance")
        capture("permission-publish-reconsider", app: app)
        tap(app.buttons["scenario-reasoning-retry"], in: app)
        assertReasoningLocked(in: app)
        tap(app.buttons["scenario-reasoning-choice-1"], in: app)
        XCTAssertFalse(next.isEnabled)
        tap(reveal, in: app)
        expectReasoningFeedback("親ディレクトリの通過権限", in: app)
        capture("permission-publish-evidence", app: app)
        tap(next, in: app)

        enterScenarioCommand("chmod 400 access-note.txt", in: app, maximumText: false, screenshotPrefix: "permission")
        expectResult("-rw-r----- 1 learner qa", in: app)
        expectResult("-r-------- 1 learner qa", in: app)
        XCTAssertFalse(reveal.exists, "The private-reference step does not have an additional judgment gate")
        capture("permission-private-note", app: app)
        tap(next, in: app)

        // Exercise the equivalent symbolic mode instead of repeating the numeric form.
        enterScenarioCommand("chmod u=rw,g=rw,o= review-notes.txt", in: app, maximumText: false, screenshotPrefix: "permission")
        expectResult("-rw-rw---- 1 learner qa", in: app)
        expectResult("所有者・内容は変更していません", in: app)
        assertReasoningLocked(in: app)
        tap(app.buttons["scenario-reasoning-choice-1"], in: app)
        tap(reveal, in: app)
        expectReasoningFeedback("新しい利用者自身が qa に所属することは", in: app)
        XCTAssertFalse(next.isEnabled, "File group name alone cannot establish a user's membership")
        capture("permission-shared-reconsider", app: app)
        tap(app.buttons["scenario-reasoning-retry"], in: app)
        assertReasoningLocked(in: app)
        tap(app.buttons["scenario-reasoning-choice-2"], in: app)
        XCTAssertFalse(next.isEnabled)
        tap(reveal, in: app)
        expectReasoningFeedback("利用者の所属は id で確認します", in: app)
        expectRevealedChoice(2, value: "正しい選択肢", in: app)
        capture("permission-shared-evidence", app: app)
        tap(next, in: app)

        let courseBack = app.buttons["コース一覧に戻る"]
        XCTAssertTrue(courseBack.waitForExistence(timeout: 12))
        RunLoop.current.run(until: Date().addingTimeInterval(2.6))
        XCTAssertTrue(courseBack.exists)
        XCTAssertFalse(next.exists)
        courseBack.tap()
        let xp = app.descendants(matching: .any)["home-xp-stat"].firstMatch
        let exactXP = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true AND (label CONTAINS %@ OR value == %@)", "190 XP", "190 XP"), object: xp)
        XCTAssertEqual(XCTWaiter.wait(for: [exactXP], timeout: 20), .completed,
                       "Only three valid simulated commands and lesson completion award XP")
        capture("permission-completed-home-xp", app: app)
    }

    @MainActor
    func testFileOrganizationVerifiesBackupAndDeletionScopeBeforeCleanup() throws {
        let app = launch(files: true)
        finishScenarioGuide(in: app, maximumText: false, correctChoices: [1, 0, 1])
        let reveal = app.buttons["scenario-reasoning-reveal"]
        let next = app.buttons["scenario-next-step"]

        enterScenarioCommand("cp settings.ini snapshot.ini", in: app, maximumText: false, screenshotPrefix: "files")
        expectResult("settings.ini  snapshot.ini", in: app)
        expectResult("内容は mode=review で同じ", in: app)
        assertReasoningLocked(in: app)
        tap(app.buttons["scenario-reasoning-choice-0"], in: app)
        XCTAssertFalse(next.isEnabled)
        tap(reveal, in: app)
        expectReasoningFeedback("名前一覧だけでは同じ内容が保存されたかは分かりません", in: app)
        expectRevealedChoice(0, value: "選んだ選択肢、今回は不正解", in: app)
        XCTAssertFalse(next.isEnabled)
        capture("files-backup-reconsider", app: app)
        tap(app.buttons["scenario-reasoning-retry"], in: app)
        assertReasoningLocked(in: app)
        tap(app.buttons["scenario-reasoning-choice-1"], in: app)
        XCTAssertFalse(next.isEnabled)
        tap(reveal, in: app)
        expectReasoningFeedback("同じ場所の控えだけで完全なバックアップとは言えません", in: app)
        capture("files-backup-evidence", app: app)
        tap(next, in: app)

        enterScenarioCommand("mv session.tmp archive/", in: app, maximumText: false, screenshotPrefix: "files")
        expectResult("$ ls archive/\nsession.tmp", in: app)
        expectResult("必要なログだけが保管先へ移りました", in: app)
        assertReasoningLocked(in: app)
        XCTAssertFalse(app.textFields["scenario-command"].exists, "The next cleanup command must not be available before scope reasoning")
        tap(app.buttons["scenario-reasoning-choice-0"], in: app)
        tap(reveal, in: app)
        expectReasoningFeedback("拡張子だけでは不要と判断できません", in: app)
        XCTAssertFalse(next.isEnabled, "A needed archived log must not be mistaken as disposable")
        capture("files-cleanup-scope-reconsider", app: app)
        tap(app.buttons["scenario-reasoning-retry"], in: app)
        assertReasoningLocked(in: app)
        tap(app.buttons["scenario-reasoning-choice-2"], in: app)
        XCTAssertFalse(next.isEnabled)
        tap(reveal, in: app)
        expectReasoningFeedback("削除してよいのは確認済みの scratch.log 一件", in: app)
        capture("files-cleanup-scope-evidence", app: app)
        tap(next, in: app)

        // The exercise authorizes only this one simulated, preconfirmed file.
        enterScenarioCommand("rm -- scratch.log", in: app, maximumText: false, screenshotPrefix: "files")
        expectResult("$ ls\nREADME.md  archive/  settings.ini  snapshot.ini", in: app)
        expectResult("$ ls archive/\nsession.tmp", in: app)
        let transcript = try XCTUnwrap(app.otherElements["practice-result"].firstMatch.value as? String)
        let snapshots = transcript.components(separatedBy: "$ rm -- scratch.log\n")
        XCTAssertEqual(snapshots.count, 2, "Transcript must contain the exact accepted simulated command")
        let after = try XCTUnwrap(snapshots.last)
        XCTAssertFalse(after.contains("scratch.log"), "Only the confirmed disposable file should disappear from the post-command output")
        XCTAssertFalse(reveal.exists, "The final step verifies the already-reasoned cleanup")
        capture("files-cleanup-verified", app: app)
        tap(next, in: app)

        let courseBack = app.buttons["コース一覧に戻る"]
        XCTAssertTrue(courseBack.waitForExistence(timeout: 12))
        RunLoop.current.run(until: Date().addingTimeInterval(2.6))
        XCTAssertTrue(courseBack.exists)
        XCTAssertFalse(next.exists)
        courseBack.tap()
        let xp = app.descendants(matching: .any)["home-xp-stat"].firstMatch
        let exactXP = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true AND (label CONTAINS %@ OR value == %@)", "190 XP", "190 XP"), object: xp)
        XCTAssertEqual(XCTWaiter.wait(for: [exactXP], timeout: 20), .completed,
                       "Reasoning retries must not award extra XP")
        capture("files-completed-home-xp", app: app)
    }
    @MainActor
    func testFirstPracticalLessonFromHome() {
        runFirstPracticalLessonFromHome(maximumText: false)
    }

    @MainActor
    func testMaximumTextFirstPracticalLessonFromHome() {
        runFirstPracticalLessonFromHome(maximumText: true)
    }

    @MainActor
    private func runFirstPracticalLessonFromHome(maximumText: Bool) {
        let app = launch(maximumText: maximumText, home: true)
        let home = app.scrollViews["home-scroll"]
        XCTAssertTrue(home.waitForExistence(timeout: 12))
        let first = app.buttons["home-first-practical"]
        for _ in 0..<10 where !first.isHittable { home.swipeUp() }
        XCTAssertTrue(first.isHittable, "A new learner must find the practical entry")
        capture("first-use-home", app: app)
        first.tap()
        let teaching = app.staticTexts["guide-teaching-text"]
        XCTAssertTrue(teaching.waitForExistence(timeout: 15))
        XCTAssertTrue(teaching.label.contains("pwd"))
        let question = app.staticTexts["guide-question-text"]
        XCTAssertTrue(question.exists)
        XCTAssertLessThan(teaching.frame.minY, question.frame.minY)
        scrollTo(teaching, in: app)
        capture("first-use-pwd-teaching", app: app)
        if maximumText {
            let jump = app.buttons["guide-choice-jump"]
            if jump.exists && jump.isHittable { jump.tap() }
        }
        tap(app.buttons["guide-choice-0"], in: app)
        tap(action("理由を確認する", in: app), in: app)
        tap(action("次の会話へ", in: app), in: app)
        tap(action("考えたので解説を見る", in: app), in: app)
        tap(action("ガイドを終える", in: app), in: app)
        tap(action("実践へ進む", in: app), in: app)
        let field = app.textFields["practice-command"]
        tap(field, in: app)
        let keyboard = app.keyboards.firstMatch
        if !keyboard.waitForExistence(timeout: 8) { tap(field, in: app) }
        XCTAssertTrue(keyboard.waitForExistence(timeout: 12))
        field.typeText("pwd")
        XCTAssertEqual(field.value as? String, "pwd")
        field.typeText("\n")
        expectResult("/home/learner/workshop", in: app)
        scrollTo(app.otherElements["practice-result"].firstMatch, in: app)
        capture("first-use-pwd-result", app: app)
        tap(app.buttons["practice-finish"], in: app)
        XCTAssertTrue(home.waitForExistence(timeout: 15))
        XCTAssertFalse(first.exists, "Continuing learners keep the ordinary curriculum route")
    }

    // Exercise the user's actual Home → Dictionary entry point. The
    // isolated launch only skips the other test fixtures, not navigation.
    @MainActor
    func testDictionarySearchPrioritizesExactCommandAndClearsEmptyResult() {
        let app = launch(home: true)
        let home = app.scrollViews["home-scroll"]
        XCTAssertTrue(home.waitForExistence(timeout: 12))
        let dictionary = app.buttons["home-dictionary"]
        for _ in 0..<10 where !dictionary.isHittable { home.swipeUp() }
        XCTAssertTrue(dictionary.isHittable)
        dictionary.tap()
        let scroll = app.scrollViews["dictionary-scroll"]
        XCTAssertTrue(scroll.waitForExistence(timeout: 12))
        let search = app.textFields["dictionary-search"]
        let reference = app.buttons["dictionary-quick-reference"]
        XCTAssertTrue(search.isHittable)
        XCTAssertTrue(reference.isHittable)
        XCTAssertEqual(reference.value as? String, "折りたたみ中")
        capture("dictionary-before-search", app: app)

        search.tap()
        search.typeText("grep\n")
        let grep = app.buttons["dictionary-entry-grep"]
        XCTAssertTrue(grep.waitForExistence(timeout: 12))
        XCTAssertFalse(reference.exists, "Search must not be obstructed by reference examples")
        let visibleResult = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hittable == true"), object: grep)
        XCTAssertEqual(XCTWaiter.wait(for: [visibleResult], timeout: 10), .completed,
                       "The exact command should be visible without scrolling")
        capture("dictionary-exact-hit", app: app)
        grep.tap()
        let expanded = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", "展開中"), object: grep)
        XCTAssertEqual(XCTWaiter.wait(for: [expanded], timeout: 10), .completed)
        capture("dictionary-expanded-hit", app: app)

        let clear = app.buttons["検索文字を消去"]
        XCTAssertTrue(clear.isHittable)
        clear.tap()
        search.tap()
        search.typeText("zzlinatexnotfoundzz\n")
        let reset = app.buttons["dictionary-reset"]
        XCTAssertTrue(reset.waitForExistence(timeout: 12))
        for _ in 0..<6 where !reset.isHittable { scroll.swipeUp() }
        XCTAssertTrue(reset.isHittable)
        capture("dictionary-empty-result", app: app)
        reset.tap()
        XCTAssertTrue(reference.waitForExistence(timeout: 12))
        XCTAssertFalse(reset.exists)
        capture("dictionary-reset-result", app: app)
    }

}
