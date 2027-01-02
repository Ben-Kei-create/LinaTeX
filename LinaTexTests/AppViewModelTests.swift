import XCTest
@testable import LinaTeX

class AppViewModelTests: XCTestCase {
    @MainActor
    private func withViewModel(_ body: (AppViewModel) -> Void) {
        let suite = "LinaTeX-AppViewModel-" + UUID().uuidString
        guard let defaults = UserDefaults(suiteName: suite) else {
            XCTFail("Could not create test defaults")
            return
        }
        defer { defaults.removePersistentDomain(forName: suite) }
        body(AppViewModel(store: ProgressStore(defaults: defaults)))
    }

    // MARK: - Navigation Tests

    @MainActor
    func testNavigationPathStartsEmpty() {
        withViewModel { sut in
            XCTAssertTrue(sut.navigationPath.isEmpty)
        }
    }

    @MainActor
    func testNavigateToCourse() {
        withViewModel { sut in
            let testCourse = sut.courses.first!
            sut.navigateToCourse(testCourse)
            XCTAssertEqual(sut.navigationPath.count, 1)
        }
    }

    @MainActor
    func testGoBackRemovesLastNavigation() {
        withViewModel { sut in
            let testCourse = sut.courses.first!
            sut.navigationPath = [.courseDetail(testCourse)]
            sut.goBack()
            XCTAssertTrue(sut.navigationPath.isEmpty)
        }
    }

    // MARK: - Progress Tracking Tests

    @MainActor
    func testCompletedLessonsStartEmpty() {
        withViewModel { sut in
            XCTAssertTrue(sut.completedLessons.isEmpty)
        }
    }

    @MainActor
    func testTotalXPStartsAtZero() {
        withViewModel { sut in
            XCTAssertEqual(sut.totalXP, 0)
        }
    }

    @MainActor
    func testSuccessRateCalculation() {
        withViewModel { sut in
            sut.totalLessonAttempts = 10
            sut.correctAnswers = 7
            let expected = 70.0
            XCTAssertEqual(sut.successRate, expected)
        }
    }

    @MainActor
    func testSuccessRateWithZeroAttempts() {
        withViewModel { sut in
            XCTAssertEqual(sut.successRate, 0)
        }
    }

    // MARK: - Course Progress Tests

    @MainActor
    func testProgressInCourseWithoutCompletion() {
        withViewModel { sut in
            let course = sut.courses.first!
            let progress = sut.progressInCourse(course)
            XCTAssertEqual(progress, 0)
        }
    }

    @MainActor
    func testTotalProgressCalculation() {
        withViewModel { sut in
            let initialProgress = sut.totalProgress()
            XCTAssertEqual(initialProgress, 0)
        }
    }
}


extension AppViewModelTests {
    @MainActor
    func testCopyQuestRejectsIncompleteAndReversedInputAndRewardsOnlyValidCommand() async throws {
        let suite = "LinaTeX-CopyQuest-" + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = ProgressStore(defaults: defaults)
        let vm = AppViewModel(store: store)
        let course = try XCTUnwrap(vm.courses.first { course in
            course.chapters.flatMap(\.lessons).contains { $0.title == "cp - ファイル複製クエスト" }
        })
        let lesson = try XCTUnwrap(course.chapters.flatMap(\.lessons).first { $0.title == "cp - ファイル複製クエスト" })
        vm.navigationPath = [.courseDetail(course), .lesson(lesson, course)]
        guard case .quest(let quest) = lesson.content else { return XCTFail("Expected copy quest") }

        // Guide completion persists separately and must not grant XP or mark the quest complete.
        let turns = LessonDialogue.turns(for: lesson)
        var guide = LessonDialogueProgress()
        while !guide.finished {
            let turn = turns[guide.index]
            if !turn.choices.isEmpty { guide.selectedChoice = 0 }
            guide.reveal(turn: turn)
            guide.advance(count: turns.count)
        }
        store.saveGuideProgress(guide, for: lesson.id)
        XCTAssertEqual(store.guideProgress(for: lesson.id)?.resumed(for: turns), guide)
        XCTAssertFalse(vm.isLessonCompleted(lesson))
        XCTAssertEqual(vm.totalXP, 0)

        for (input, expectedFeedback) in [("cp", "引数が不足"), ("cp config_backup.txt config.txt", "逆"), ("mv config.txt config_backup.txt", "元の場所")] {
            vm.executeQuest(quest, enteredCommand: input)
            try await Task.sleep(nanoseconds: 600_000_000)
            XCTAssertTrue(vm.currentLessonState == .wrong)
            XCTAssertTrue(vm.terminalOutput.contains(expectedFeedback))
            XCTAssertEqual(vm.totalXP, 0)
            XCTAssertFalse(vm.isLessonCompleted(lesson))
            vm.retry()
        }
        // Cancel a pending simulation as if leaving the practice screen; it must not award XP.
        vm.executeQuest(quest, enteredCommand: quest.answer)
        vm.cancelPracticeExecution()
        try await Task.sleep(nanoseconds: 600_000_000)
        XCTAssertTrue(vm.currentLessonState == .waiting)
        XCTAssertEqual(vm.totalXP, 0)
        XCTAssertFalse(vm.isExecuting)

        vm.executeQuest(quest, enteredCommand: quest.answer)
        try await Task.sleep(nanoseconds: 600_000_000)
        XCTAssertTrue(vm.currentLessonState == .correct)
        XCTAssertTrue(vm.terminalOutput.contains("config.txt  config_backup.txt"))
        XCTAssertEqual(vm.totalXP, 0)
        XCTAssertFalse(vm.isLessonCompleted(lesson))
        XCTAssertTrue(vm.finishLesson(lesson, in: course))
        XCTAssertTrue(vm.isLessonCompleted(lesson))
        XCTAssertEqual(vm.totalXP, 150)
        vm.resetLesson()
        let legacyLesson = try XCTUnwrap(basicsCourseLessons.first { $0.title == "rm - ファイル削除クエスト" })
        guard case .quest(let legacyQuest) = legacyLesson.content else { return XCTFail("Expected legacy quest") }
        XCTAssertNil(legacyQuest.typedPractice)
        vm.executeQuest(legacyQuest, enteredCommand: "rm old_run.log")
        try await Task.sleep(nanoseconds: 600_000_000)
        XCTAssertTrue(vm.currentLessonState == .correct)
        XCTAssertEqual(vm.terminalOutput, legacyQuest.simulatedOutput)
    }
}


extension AppViewModelTests {
    @MainActor
    func testTypedAdjacentQuestsGradeWrongAndCorrectInputThroughViewModel() async throws {
        let suite = "LinaTeX-TypedQuests-" + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let vm = AppViewModel(store: ProgressStore(defaults: defaults))
        let lessons = comprehensiveAllCourses.flatMap(\.chapters).flatMap(\.lessons)
        let samples = [
            ("mv - ファイル移動クエスト", "cp draft.log records/", "mv draft.log records"),
            ("ls - ファイル一覧クエスト", "ls reports", "ls reports -l"),
            ("bash スクリプト作成クエスト", "mkdir review.sh", "touch review.sh"),
            ("grep - テキスト検索クエスト", "grep -i WARNING service.log", "grep -F WARNING service.log"),
            ("sed - テキスト置換クエスト", "sed 's/staging/production/' routing.conf", "sed s/staging/production/g routing.conf"),
            ("pwd - 現在位置クエスト", "pwd examples", "pwd -P"),
            ("cd - ナビゲーションクエスト", "cd ..", "cd ./examples"),
            ("ユーザー情報の確認", "id -u", "id"),
            ("chmod - 権限設定クエスト", "chmod 777 audit.sh", "chmod 0750 audit.sh"),
            ("SSH - リモート接続クエスト", "ssh lab.example.test", "ssh -l trainee lab.example.test"),
            ("curl - API データ取得クエスト", "curl -I https://api.example.test/status", "curl --include https://api.example.test/status"),
        ]
        for (title, wrong, correct) in samples {
            let lesson = try XCTUnwrap(lessons.first { $0.title == title })
            let course = try XCTUnwrap(vm.courses.first { course in
                course.chapters.flatMap(\.lessons).contains { $0.id == lesson.id }
            })
            vm.navigationPath = [.courseDetail(course), .lesson(lesson, course)]
            guard case .quest(let quest) = lesson.content else { return XCTFail("Expected typed quest") }
            let practice = try XCTUnwrap(quest.typedPractice)
            let startingXP = vm.totalXP
            vm.executeQuest(quest, enteredCommand: wrong)
            try await Task.sleep(nanoseconds: 600_000_000)
            XCTAssertTrue(vm.currentLessonState == .wrong, title)
            XCTAssertEqual(vm.totalXP, startingXP, title)
            vm.retry()
            vm.executeQuest(quest, enteredCommand: correct)
            try await Task.sleep(nanoseconds: 600_000_000)
            XCTAssertTrue(vm.currentLessonState == .correct, title)
            XCTAssertEqual(vm.terminalOutput, practice.simulatedOutput(for: correct), title)
            XCTAssertTrue(vm.terminalOutput.contains("$ " + correct), title)
            XCTAssertEqual(vm.totalXP, startingXP, title)
            XCTAssertFalse(vm.isLessonCompleted(lesson), title)
            XCTAssertTrue(vm.finishLesson(lesson, in: course), title)
            XCTAssertTrue(vm.isLessonCompleted(lesson), title)
            XCTAssertEqual(vm.totalXP, startingXP + 150, title)
            vm.resetLesson()
        }
    }
}


extension AppViewModelTests {
    @MainActor
    func testTypedLogScenarioGradingAdvancesOnlyAfterCompleteValidCommands() async throws {
        let suite = "LinaTeX-LogPipeline-" + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let vm = AppViewModel(store: ProgressStore(defaults: defaults))
        let course = try XCTUnwrap(vm.courses.first { course in
            course.chapters.flatMap(\.lessons).contains { $0.title == "ログ解析の実務シナリオ" }
        })
        let lesson = try XCTUnwrap(course.chapters.flatMap(\.lessons).first { $0.title == "ログ解析の実務シナリオ" })
        vm.navigationPath = [.courseDetail(course), .lesson(lesson, course)]
        guard case .scenario(let scenario) = lesson.content else { return XCTFail("Expected scenario") }
        let wrongs = ["cat", "grep ERROR application.log", "cat application.log | wc -l"]
        let corrects = ["cat application.log", "cat application.log|grep ERROR", "grep ERROR application.log | wc -l"]
        XCTAssertEqual(scenario.steps.count, corrects.count)
        for (index, step) in scenario.steps.enumerated() {
            let startXP = vm.totalXP
            vm.executeScenarioStep(step, enteredCommand: wrongs[index])
            try await Task.sleep(nanoseconds: 600_000_000)
            XCTAssertTrue(vm.currentLessonState == .wrong)
            XCTAssertEqual(vm.totalXP, startXP)
            XCTAssertFalse(vm.isLessonCompleted(lesson))
            vm.retry()
            vm.executeScenarioStep(step, enteredCommand: corrects[index])
            try await Task.sleep(nanoseconds: 600_000_000)
            XCTAssertTrue(vm.currentLessonState == .correct)
            XCTAssertEqual(vm.totalXP, startXP)
            XCTAssertEqual(vm.terminalOutput, try XCTUnwrap(step.typedPractice).simulatedOutput(for: corrects[index]))
            XCTAssertFalse(vm.isLessonCompleted(lesson))
            var reasoning = ScenarioReasoningProgress()
            let earnedXP = vm.totalXP
            if let question = step.reasoningQuestion {
                XCTAssertFalse(reasoning.canAdvance(for: question))
                reasoning.select(0, for: question)
                reasoning.reveal(for: question)
                XCTAssertFalse(reasoning.canAdvance(for: question))
                XCTAssertFalse(vm.isLessonCompleted(lesson))
                reasoning.retry()
                reasoning.select(question.correctIndex, for: question)
                XCTAssertFalse(reasoning.canAdvance(for: question))
                reasoning.reveal(for: question)
            }
            XCTAssertTrue(reasoning.canAdvance(for: step.reasoningQuestion))
            XCTAssertEqual(vm.totalXP, earnedXP)
            if index < scenario.steps.count - 1 { vm.nextStep() }
        }
        XCTAssertTrue(vm.finishLesson(lesson, in: course))
        XCTAssertTrue(vm.isLessonCompleted(lesson))
        XCTAssertEqual(vm.totalXP, 190)
        XCTAssertEqual(vm.navigationPath, [.courseDetail(course)])
        vm.resetLesson()

        let legacySteps = comprehensiveAllCourses.flatMap(\.chapters).flatMap(\.lessons).flatMap { item -> [ScenarioStep] in
            if case .scenario(let legacy) = item.content { return legacy.steps.filter { $0.typedPractice == nil } }
            return []
        }
        let legacy = try XCTUnwrap(legacySteps.first)
        vm.executeScenarioStep(legacy, enteredCommand: legacy.answer)
        try await Task.sleep(nanoseconds: 600_000_000)
        XCTAssertTrue(vm.currentLessonState == .correct)
        XCTAssertEqual(vm.terminalOutput, legacy.simulatedOutput)
    }
}


extension AppViewModelTests {
    @MainActor
    func testConfirmedCompletionPersistsAndPopsOnlyItsOwnRouteImmediately() throws {
        let suite = "LinaTeX-FinishRoute-" + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = ProgressStore(defaults: defaults)
        let vm = AppViewModel(store: store)
        let course = try XCTUnwrap(vm.courses.first)
        let lesson = try XCTUnwrap(course.chapters.flatMap(\.lessons).first {
            if case .quest = $0.content { return true }
            return false
        })
        let parent: AppScreen = .courseDetail(course)
        let route: AppScreen = .lesson(lesson, course)

        vm.navigationPath = [parent, route, .commandDictionary]
        vm.currentLessonState = .correct
        // A stale completion from underneath a new screen must not write or pop.
        XCTAssertFalse(vm.finishLesson(lesson, in: course))
        XCTAssertEqual(vm.navigationPath, [parent, route, .commandDictionary])
        XCTAssertFalse(vm.isLessonCompleted(lesson))
        XCTAssertEqual(vm.totalXP, 0)

        vm.navigationPath = [parent, route]
        vm.resetLesson() // Same route, but the learner switched back to the guide.
        XCTAssertFalse(vm.finishLesson(lesson, in: course))
        XCTAssertEqual(vm.navigationPath, [parent, route])
        XCTAssertFalse(vm.isLessonCompleted(lesson))
        // This method is invoked only after the confirmed completion button.
        // The actual lesson state is the successful result, not an animation timer.
        vm.currentLessonState = .correct
        XCTAssertTrue(vm.finishLesson(lesson, in: course))
        XCTAssertEqual(vm.navigationPath, [parent])
        XCTAssertTrue(vm.isLessonCompleted(lesson))
        XCTAssertEqual(store.completedLessonIDs, [lesson.id.uuidString])
        XCTAssertEqual(vm.totalXP, 150)
        XCTAssertEqual(vm.totalLessonAttempts, 1)
        XCTAssertEqual(vm.todayLessonsCompleted, 1)

        // Repeated event must not pop the parent or award XP or a second completion.
        XCTAssertFalse(vm.finishLesson(lesson, in: course))
        XCTAssertEqual(vm.navigationPath, [parent])
        XCTAssertEqual(vm.totalXP, 150)
        XCTAssertEqual(vm.totalLessonAttempts, 1)
        XCTAssertEqual(vm.todayLessonsCompleted, 1)
        let reopened = AppViewModel(store: store)
        XCTAssertTrue(reopened.isLessonCompleted(lesson))
        XCTAssertEqual(reopened.totalXP, 150)
        XCTAssertEqual(reopened.totalLessonAttempts, 1)
    }

    @MainActor
    func testQuizBonusAndCompletionAreNotReawardedOnReviewOrWrongCourse() async throws {
        let suite = "LinaTeX-FinishQuiz-" + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = ProgressStore(defaults: defaults)
        let vm = AppViewModel(store: store)
        let course = try XCTUnwrap(vm.courses.first(where: { course in
            course.chapters.flatMap(\.lessons).contains { if case .quiz = $0.content { return true }; return false }
        }))
        let quiz = try XCTUnwrap(course.chapters.flatMap(\.lessons).first {
            if case .quiz = $0.content { return true }; return false
        })
        let otherCourse = try XCTUnwrap(vm.courses.first { $0.id != course.id })
        let parent: AppScreen = .courseDetail(course)
        let route: AppScreen = .lesson(quiz, course)
        vm.navigationPath = [parent, route]

        XCTAssertFalse(vm.finishLesson(quiz, in: otherCourse, bonusXP: 150))
        XCTAssertEqual(vm.navigationPath, [parent, route])
        XCTAssertEqual(vm.totalXP, 0)
        XCTAssertEqual(vm.pendingCompletionXP(for: quiz, quizBonusXP: 150), 250)
        XCTAssertTrue(vm.finishLesson(quiz, in: course, bonusXP: 150))
        XCTAssertEqual(vm.navigationPath, [parent])
        XCTAssertEqual(vm.totalXP, 250)
        XCTAssertEqual(vm.totalLessonAttempts, 1)

        // Reopen for review, then immediately navigate elsewhere. No timer may pop
        // the new route, even after the old 2.2 second success-overlay delay.
        vm.navigationPath = [parent, route]
        XCTAssertEqual(vm.pendingCompletionXP(for: quiz, quizBonusXP: 150), 0)
        XCTAssertTrue(vm.finishLesson(quiz, in: course, bonusXP: 150))
        XCTAssertEqual(vm.navigationPath, [parent])
        vm.navigationPath = [parent, .commandDictionary]
        try await Task.sleep(nanoseconds: 2_500_000_000)
        XCTAssertEqual(vm.navigationPath, [parent, .commandDictionary])
        XCTAssertEqual(vm.totalXP, 250)
        XCTAssertEqual(vm.todayLessonsCompleted, 1)
        XCTAssertEqual(vm.totalLessonAttempts, 1)
        XCTAssertEqual(store.totalXP, 250)
        XCTAssertEqual(store.completedLessonIDs, [quiz.id.uuidString])
    }
}


extension AppViewModelTests {
    @MainActor
    func testFileTransferScenarioGradingRejectsWrongIntentAndPreservesProgress() async throws {
        let suite = "LinaTeX-FileTransfer-" + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = ProgressStore(defaults: defaults)
        let vm = AppViewModel(store: store)
        let course = try XCTUnwrap(vm.courses.first(where: { course in
            course.chapters.flatMap(\.lessons).contains { $0.title == "ファイル操作の複合シナリオ" }
        }))
        let lesson = try XCTUnwrap(course.chapters.flatMap(\.lessons).first { $0.title == "ファイル操作の複合シナリオ" })
        guard case .scenario(let scenario) = lesson.content else { return XCTFail("Expected scenario") }
        vm.navigationPath = [.courseDetail(course), .lesson(lesson, course)]
        let incorrect = ["mv settings.ini snapshot.ini", "cp session.tmp archive/", "rm *.log"]
        let correct = ["cp settings.ini snapshot.ini", "mv session.tmp archive", "rm -- scratch.log"]
        XCTAssertEqual(scenario.steps.count, correct.count)
        for (index, step) in scenario.steps.enumerated() {
            let startXP = vm.totalXP
            vm.executeScenarioStep(step, enteredCommand: incorrect[index])
            try await Task.sleep(nanoseconds: 600_000_000)
            XCTAssertTrue(vm.currentLessonState == .wrong)
            XCTAssertEqual(vm.totalXP, startXP)
            XCTAssertFalse(vm.isLessonCompleted(lesson))
            vm.retry()
            vm.executeScenarioStep(step, enteredCommand: correct[index])
            try await Task.sleep(nanoseconds: 600_000_000)
            XCTAssertTrue(vm.currentLessonState == .correct)
            XCTAssertEqual(vm.totalXP, startXP)
            XCTAssertEqual(vm.terminalOutput, try XCTUnwrap(step.typedPractice).simulatedOutput(for: correct[index]))
            XCTAssertFalse(vm.isLessonCompleted(lesson))
            let earnedXP = vm.totalXP
            var reasoning = ScenarioReasoningProgress()
            if let question = step.reasoningQuestion {
                XCTAssertFalse(reasoning.canAdvance(for: question))
                XCTAssertNil(reasoning.feedback(for: question))
                reasoning.select(0, for: question)
                reasoning.reveal(for: question)
                XCTAssertFalse(reasoning.canAdvance(for: question))
                XCTAssertFalse(vm.isLessonCompleted(lesson))
                reasoning.retry()
                reasoning.select(question.correctIndex, for: question)
                XCTAssertFalse(reasoning.canAdvance(for: question))
                reasoning.reveal(for: question)
            }
            XCTAssertTrue(reasoning.canAdvance(for: step.reasoningQuestion))
            XCTAssertEqual(vm.totalXP, earnedXP)
            if index < scenario.steps.count - 1 { vm.nextStep() }
        }
        XCTAssertTrue(vm.finishLesson(lesson, in: course))
        XCTAssertEqual(vm.navigationPath, [.courseDetail(course)])
        XCTAssertTrue(vm.isLessonCompleted(lesson))
        XCTAssertEqual(store.completedLessonIDs, [lesson.id.uuidString])
        XCTAssertEqual(vm.totalXP, 190)
    }
}


extension AppViewModelTests {
    @MainActor
    func testPermissionTransferGradingRequiresTargetModeAndExplicitFinish() async throws {
        let suite = "LinaTeX-PermissionTransfer-" + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = ProgressStore(defaults: defaults)
        let vm = AppViewModel(store: store)
        let course = try XCTUnwrap(vm.courses.first(where: { course in
            course.chapters.flatMap(\.lessons).contains { $0.title == "chmod 実践シナリオ" }
        }))
        let lesson = try XCTUnwrap(course.chapters.flatMap(\.lessons).first { $0.title == "chmod 実践シナリオ" })
        guard case .scenario(let scenario) = lesson.content else { return XCTFail("Expected scenario") }
        vm.navigationPath = [.courseDetail(course), .lesson(lesson, course)]
        let incorrect = ["chmod 777 publish.sh", "chmod 644 access-note.txt", "chmod 770 review-notes.txt"]
        let correct = ["chmod 0755 publish.sh", "chmod 400 access-note.txt", "chmod u=rw,g=rw,o= review-notes.txt"]
        XCTAssertEqual(scenario.steps.count, correct.count)
        for (index, step) in scenario.steps.enumerated() {
            let startXP = vm.totalXP
            vm.executeScenarioStep(step, enteredCommand: incorrect[index])
            try await Task.sleep(nanoseconds: 600_000_000)
            XCTAssertTrue(vm.currentLessonState == .wrong)
            XCTAssertEqual(vm.totalXP, startXP)
            XCTAssertFalse(vm.isLessonCompleted(lesson))
            vm.retry()
            vm.executeScenarioStep(step, enteredCommand: correct[index])
            try await Task.sleep(nanoseconds: 600_000_000)
            XCTAssertTrue(vm.currentLessonState == .correct)
            XCTAssertEqual(vm.totalXP, startXP)
            XCTAssertEqual(vm.terminalOutput, try XCTUnwrap(step.typedPractice).simulatedOutput(for: correct[index]))
            XCTAssertFalse(vm.isLessonCompleted(lesson))
            let earnedXP = vm.totalXP
            var reasoning = ScenarioReasoningProgress()
            if let question = step.reasoningQuestion {
                XCTAssertFalse(reasoning.canAdvance(for: question))
                XCTAssertNil(reasoning.feedback(for: question))
                reasoning.select(0, for: question)
                reasoning.reveal(for: question)
                XCTAssertFalse(reasoning.canAdvance(for: question))
                XCTAssertFalse(vm.isLessonCompleted(lesson))
                reasoning.retry()
                reasoning.select(question.correctIndex, for: question)
                XCTAssertFalse(reasoning.canAdvance(for: question))
                reasoning.reveal(for: question)
            }
            XCTAssertTrue(reasoning.canAdvance(for: step.reasoningQuestion))
            XCTAssertEqual(vm.totalXP, earnedXP)
            if index < scenario.steps.count - 1 { vm.nextStep() }
        }
        XCTAssertTrue(vm.finishLesson(lesson, in: course))
        XCTAssertEqual(vm.navigationPath, [.courseDetail(course)])
        XCTAssertTrue(vm.isLessonCompleted(lesson))
        XCTAssertEqual(store.completedLessonIDs, [lesson.id.uuidString])
        XCTAssertEqual(vm.totalXP, 190)
    }
}


extension AppViewModelTests {
    @MainActor
    func testScriptLifecycleGradingRejectsIncompleteOrWrongOperations() async throws {
        let suite = "LinaTeX-ScriptLifecycle-" + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = ProgressStore(defaults: defaults)
        let vm = AppViewModel(store: store)
        let course = try XCTUnwrap(vm.courses.first(where: { course in
            course.chapters.flatMap(\.lessons).contains { $0.title == "スクリプト作成の実践" }
        }))
        let lesson = try XCTUnwrap(course.chapters.flatMap(\.lessons).first { $0.title == "スクリプト作成の実践" })
        guard case .scenario(let scenario) = lesson.content else { return XCTFail("Expected scenario") }
        vm.navigationPath = [.courseDetail(course), .lesson(lesson, course)]
        let incorrect = ["touch", "chmod +x report.sh", "bash report.sh"]
        let correct = ["touch report.sh", "chmod 700 report.sh", "./report.sh"]
        XCTAssertEqual(scenario.steps.count, correct.count)
        for (index, step) in scenario.steps.enumerated() {
            let startXP = vm.totalXP
            vm.executeScenarioStep(step, enteredCommand: incorrect[index])
            try await Task.sleep(nanoseconds: 600_000_000)
            XCTAssertTrue(vm.currentLessonState == .wrong)
            XCTAssertEqual(vm.totalXP, startXP)
            XCTAssertFalse(vm.isLessonCompleted(lesson))
            vm.retry()
            vm.executeScenarioStep(step, enteredCommand: correct[index])
            try await Task.sleep(nanoseconds: 600_000_000)
            XCTAssertTrue(vm.currentLessonState == .correct)
            XCTAssertEqual(vm.totalXP, startXP)
            XCTAssertEqual(vm.terminalOutput, try XCTUnwrap(step.typedPractice).simulatedOutput(for: correct[index]))
            XCTAssertFalse(vm.isLessonCompleted(lesson))
            if index < scenario.steps.count - 1 { vm.nextStep() }
        }
        XCTAssertTrue(vm.finishLesson(lesson, in: course))
        XCTAssertEqual(vm.navigationPath, [.courseDetail(course)])
        XCTAssertTrue(vm.isLessonCompleted(lesson))
        XCTAssertEqual(store.completedLessonIDs, [lesson.id.uuidString])
        XCTAssertEqual(vm.totalXP, 190)
    }
}


extension AppViewModelTests {
    @MainActor
    func testNetworkTransferRequiresSafeIntentAndFullJSONPipeline() async throws {
        let suite = "LinaTeX-NetworkTransfer-" + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = ProgressStore(defaults: defaults)
        let vm = AppViewModel(store: store)
        let course = try XCTUnwrap(vm.courses.first(where: { course in
            course.chapters.flatMap(\.lessons).contains { $0.title == "ネットワークコマンド実践" }
        }))
        let lesson = try XCTUnwrap(course.chapters.flatMap(\.lessons).first { $0.title == "ネットワークコマンド実践" })
        guard case .scenario(let scenario) = lesson.content else { return XCTFail("Expected scenario") }
        vm.navigationPath = [.courseDetail(course), .lesson(lesson, course)]
        let incorrect = ["ssh root@review.example.test", "curl -i https://api.example.test/review", "curl -sS https://api.example.test/review | jq '.summary.completed'"]
        let correct = ["ssh -l analyst review.example.test", "curl https://api.example.test/review", "curl https://api.example.test/review|jq -r .summary.failed"]
        XCTAssertEqual(scenario.steps.count, correct.count)
        for (index, step) in scenario.steps.enumerated() {
            let startXP = vm.totalXP
            vm.executeScenarioStep(step, enteredCommand: incorrect[index])
            try await Task.sleep(nanoseconds: 600_000_000)
            XCTAssertTrue(vm.currentLessonState == .wrong)
            XCTAssertEqual(vm.totalXP, startXP)
            XCTAssertFalse(vm.isLessonCompleted(lesson))
            vm.retry()
            vm.executeScenarioStep(step, enteredCommand: correct[index])
            try await Task.sleep(nanoseconds: 600_000_000)
            XCTAssertTrue(vm.currentLessonState == .correct)
            XCTAssertEqual(vm.totalXP, startXP)
            XCTAssertEqual(vm.terminalOutput, try XCTUnwrap(step.typedPractice).simulatedOutput(for: correct[index]))
            XCTAssertFalse(vm.isLessonCompleted(lesson))
            if index < scenario.steps.count - 1 { vm.nextStep() }
        }
        XCTAssertTrue(vm.finishLesson(lesson, in: course))
        XCTAssertEqual(vm.navigationPath, [.courseDetail(course)])
        XCTAssertTrue(vm.isLessonCompleted(lesson))
        XCTAssertEqual(store.completedLessonIDs, [lesson.id.uuidString])
        XCTAssertEqual(vm.totalXP, 190)
    }
}


extension AppViewModelTests {
    @MainActor
    func testStorageTriageGradesReadOnlyStagesAndRequiresExplicitFinish() async throws {
        let suite = "LinaTeX-StorageTriage-" + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = ProgressStore(defaults: defaults)
        let vm = AppViewModel(store: store)
        let course = try XCTUnwrap(vm.courses.first(where: { course in
            course.chapters.flatMap(\.lessons).contains { $0.title == "ディスク容量の管理" }
        }))
        let lesson = try XCTUnwrap(course.chapters.flatMap(\.lessons).first { $0.title == "ディスク容量の管理" })
        guard case .scenario(let scenario) = lesson.content else { return XCTFail("Expected scenario") }
        vm.navigationPath = [.courseDetail(course), .lesson(lesson, course)]
        let incorrect = ["du -sh /home/learner", "df -h", "find archive -type f -name '*.log' -mtime +30 -delete"]
        let correct = ["df -h /home/learner", "du -s -h downloads projects archive", "find archive -mtime +30 -name '*.log' -type f -print"]
        XCTAssertEqual(scenario.steps.count, correct.count)
        for (index, step) in scenario.steps.enumerated() {
            let startXP = vm.totalXP
            vm.executeScenarioStep(step, enteredCommand: incorrect[index])
            try await Task.sleep(nanoseconds: 600_000_000)
            XCTAssertTrue(vm.currentLessonState == .wrong)
            XCTAssertEqual(vm.totalXP, startXP)
            XCTAssertFalse(vm.isLessonCompleted(lesson))
            vm.retry()
            vm.executeScenarioStep(step, enteredCommand: correct[index])
            try await Task.sleep(nanoseconds: 600_000_000)
            XCTAssertTrue(vm.currentLessonState == .correct)
            XCTAssertEqual(vm.totalXP, startXP)
            XCTAssertEqual(vm.terminalOutput, try XCTUnwrap(step.typedPractice).simulatedOutput(for: correct[index]))
            XCTAssertFalse(vm.isLessonCompleted(lesson))
            // Same gate as the scenario view: command success alone does not
            // advance a checkpoint, and reasoning never adds practice XP.
            var reasoning = ScenarioReasoningProgress()
            let earnedXP = vm.totalXP
            if let question = step.reasoningQuestion {
                XCTAssertFalse(reasoning.canAdvance(for: question))
                let wrong = (question.correctIndex + 1) % question.choices.count
                reasoning.select(wrong, for: question)
                reasoning.reveal(for: question)
                XCTAssertFalse(reasoning.canAdvance(for: question))
                XCTAssertEqual(vm.totalXP, earnedXP)
                reasoning.retry()
                reasoning.select(question.correctIndex, for: question)
                XCTAssertFalse(reasoning.canAdvance(for: question))
                reasoning.reveal(for: question)
            }
            XCTAssertTrue(reasoning.canAdvance(for: step.reasoningQuestion))
            XCTAssertEqual(vm.totalXP, earnedXP)
            if index < scenario.steps.count - 1 { vm.nextStep() }
        }
        XCTAssertTrue(vm.finishLesson(lesson, in: course))
        XCTAssertEqual(vm.navigationPath, [.courseDetail(course)])
        XCTAssertTrue(vm.isLessonCompleted(lesson))
        XCTAssertEqual(store.completedLessonIDs, [lesson.id.uuidString])
        XCTAssertEqual(vm.totalXP, 190)
    }
}

extension AppViewModelTests {
    @MainActor
    func testQuestXPCommitsOnlyOnFirstFinishAndLegacyHistorySurvives() async throws {
        let suite = "LinaTeX-QuestXP-" + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = ProgressStore(defaults: defaults)
        let legacyID = UUID().uuidString
        store.completedLessonIDs = [legacyID]
        store.totalXP = 321
        store.unlockedAchievementIDs = ["accuracy_expert"]
        let vm = AppViewModel(store: store)
        let course = try XCTUnwrap(vm.courses.first { $0.chapters.flatMap(\.lessons).contains { $0.title == "cp - ファイル複製クエスト" } })
        let lesson = try XCTUnwrap(course.chapters.flatMap(\.lessons).first { $0.title == "cp - ファイル複製クエスト" })
        guard case .quest(let quest) = lesson.content else { return XCTFail("Expected quest") }
        let parent: AppScreen = .courseDetail(course)
        let route: AppScreen = .lesson(lesson, course)
        XCTAssertEqual(vm.pendingCompletionXP(for: lesson), 150)
        XCTAssertEqual(vm.totalXP, 321)
        // Complete the command, leave without confirmation, and repeat.
        for _ in 0..<2 {
            vm.navigationPath = [parent, route]
            vm.executeQuest(quest, enteredCommand: quest.answer)
            try await Task.sleep(nanoseconds: 600_000_000)
            XCTAssertTrue(vm.currentLessonState == .correct)
            XCTAssertEqual(vm.totalXP, 321)
            XCTAssertEqual(vm.pendingCompletionXP(for: lesson), 150)
            XCTAssertEqual(store.totalXP, 321)
            vm.navigationPath = [parent]
            XCTAssertFalse(vm.isLessonCompleted(lesson))
            XCTAssertFalse(vm.finishLesson(lesson, in: course))
        }
        vm.navigationPath = [parent, route]
        vm.executeQuest(quest, enteredCommand: quest.answer)
        try await Task.sleep(nanoseconds: 600_000_000)
        XCTAssertTrue(vm.finishLesson(lesson, in: course))
        XCTAssertEqual(vm.totalXP, 471)
        XCTAssertEqual(vm.pendingCompletionXP(for: lesson), 0)
        XCTAssertEqual(store.totalXP, 471)
        XCTAssertEqual(store.completedLessonIDs, [legacyID, lesson.id.uuidString])
        XCTAssertTrue(store.unlockedAchievementIDs.contains("accuracy_expert"))
        XCTAssertFalse(vm.finishLesson(lesson, in: course))
        // A full review still produces correct output but awards no XP.
        vm.navigationPath = [parent, route]
        vm.isReviewMode = true
        vm.executeQuest(quest, enteredCommand: quest.answer)
        try await Task.sleep(nanoseconds: 600_000_000)
        XCTAssertTrue(vm.currentLessonState == .correct)
        XCTAssertEqual(vm.pendingCompletionXP(for: lesson), 0)
        XCTAssertTrue(vm.finishLesson(lesson, in: course))
        XCTAssertEqual(vm.totalXP, 471)
        XCTAssertEqual(vm.totalLessonAttempts, 1)
        XCTAssertEqual(AppViewModel(store: store).totalXP, 471)
    }

    @MainActor
    func testScenarioPartialDepartureAndReviewNeverAwardRepeatedXP() async throws {
        let suite = "LinaTeX-ScenarioXP-" + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = ProgressStore(defaults: defaults)
        let vm = AppViewModel(store: store)
        let course = try XCTUnwrap(vm.courses.first { $0.chapters.flatMap(\.lessons).contains { $0.title == "ディスク容量の管理" } })
        let lesson = try XCTUnwrap(course.chapters.flatMap(\.lessons).first { $0.title == "ディスク容量の管理" })
        guard case .scenario(let scenario) = lesson.content else { return XCTFail("Expected scenario") }
        let parent: AppScreen = .courseDetail(course)
        let route: AppScreen = .lesson(lesson, course)
        let first = try XCTUnwrap(scenario.steps.first)
        vm.navigationPath = [parent, route]
        vm.executeScenarioStep(first, enteredCommand: first.answer)
        try await Task.sleep(nanoseconds: 600_000_000)
        XCTAssertEqual(vm.totalXP, 0)
        XCTAssertEqual(vm.pendingCompletionXP(for: lesson), 190)
        XCTAssertFalse(vm.finishLesson(lesson, in: course), "A partial scenario cannot claim full completion")
        vm.nextStep()
        vm.navigationPath = [parent]
        XCTAssertEqual(store.totalXP, 0)
        // Re-enter, then solve a single stage again: the prior partial count must be gone.
        vm.navigationPath = [parent, route]
        vm.executeScenarioStep(first, enteredCommand: first.answer)
        try await Task.sleep(nanoseconds: 600_000_000)
        XCTAssertFalse(vm.finishLesson(lesson, in: course))
        vm.resetLesson()
        for pass in 0..<2 {
            vm.navigationPath = [parent, route]
            vm.isReviewMode = pass == 1
            for (index, step) in scenario.steps.enumerated() {
                vm.executeScenarioStep(step, enteredCommand: step.answer)
                try await Task.sleep(nanoseconds: 600_000_000)
                XCTAssertTrue(vm.currentLessonState == .correct)
                XCTAssertEqual(vm.totalXP, pass == 0 ? 0 : 190)
                XCTAssertEqual(vm.pendingCompletionXP(for: lesson), pass == 0 ? 190 : 0)
                if index < scenario.steps.count - 1 { vm.nextStep() }
            }
            XCTAssertTrue(vm.finishLesson(lesson, in: course))
            XCTAssertEqual(vm.totalXP, 190)
        }
        XCTAssertEqual(store.totalXP, 190)
        XCTAssertEqual(vm.totalLessonAttempts, 1)
        XCTAssertEqual(store.completedLessonIDs, [lesson.id.uuidString])
    }

    @MainActor
    func testLeavingLegacyPracticeCancelsDelayedResultAndAllowsNewExecution() async throws {
        let suite = "LinaTeX-LegacyCancellation-" + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let vm = AppViewModel(store: ProgressStore(defaults: defaults))
        let course = try XCTUnwrap(vm.courses.first { $0.chapters.flatMap(\.lessons).contains { $0.title == "rm - ファイル削除クエスト" } })
        let lesson = try XCTUnwrap(course.chapters.flatMap(\.lessons).first { $0.title == "rm - ファイル削除クエスト" })
        guard case .quest(let quest) = lesson.content else { return XCTFail("Expected legacy quest") }
        XCTAssertNil(quest.typedPractice)
        let parent: AppScreen = .courseDetail(course)
        let route: AppScreen = .lesson(lesson, course)
        vm.navigationPath = [parent, route]
        vm.executeQuest(quest, enteredCommand: quest.answer)
        vm.navigationPath = [parent]
        vm.navigationPath = [parent, route]
        try await Task.sleep(nanoseconds: 600_000_000)
        XCTAssertTrue(vm.currentLessonState == .waiting)
        XCTAssertTrue(vm.terminalOutput.isEmpty)
        XCTAssertFalse(vm.isExecuting)
        XCTAssertEqual(vm.totalXP, 0)
        vm.executeQuest(quest, enteredCommand: quest.answer)
        try await Task.sleep(nanoseconds: 600_000_000)
        XCTAssertTrue(vm.currentLessonState == .correct)
        XCTAssertTrue(vm.finishLesson(lesson, in: course))
        XCTAssertEqual(vm.totalXP, 150)
    }

    @MainActor
    func testCompletionRatioDoesNotAwardUnmeasuredAccuracyBadge() {
        withViewModel { vm in
            vm.totalLessonAttempts = 10
            vm.correctAnswers = 10
            vm.checkAndUnlockAchievements()
            XCTAssertFalse(vm.unlockedAchievements.contains("accuracy_expert"))
        }
    }
}

extension AppViewModelTests {
    @MainActor
    func testReasoningEvidenceRecordsFirstRevealAndLaterCorrectOnlyAcrossReload() async throws {
        let suite = "LinaTeX-ReasoningEvidence-" + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = ProgressStore(defaults: defaults)
        let legacy = UUID().uuidString
        store.completedLessonIDs = [legacy]
        store.totalXP = 321
        store.totalLessonAttempts = 20
        store.correctAnswers = 20
        store.unlockedAchievementIDs = ["accuracy_expert"]
        store.recordReasoningReveal(checkpointID: "old-revision", correct: true)

        let vm = AppViewModel(store: store)
        let course = try XCTUnwrap(vm.courses.first { $0.chapters.flatMap(\.lessons).contains { $0.title == "ログ解析の実務シナリオ" } })
        let lesson = try XCTUnwrap(course.chapters.flatMap(\.lessons).first { $0.title == "ログ解析の実務シナリオ" })
        guard case .scenario(let scenario) = lesson.content else { return XCTFail("Expected scenario") }
        let first = try XCTUnwrap(scenario.steps.first)
        let question = try XCTUnwrap(first.reasoningQuestion)
        XCTAssertGreaterThan(vm.reasoningEvidenceSummary.eligible, 0)
        XCTAssertEqual(vm.reasoningEvidenceSummary.measured, 0, "Legacy counters and retired revisions cannot fabricate current evidence")

        let parent: AppScreen = .courseDetail(course)
        let route: AppScreen = .lesson(lesson, course)
        vm.navigationPath = [parent, route]
        vm.executeScenarioStep(first, enteredCommand: first.answer)
        try await Task.sleep(nanoseconds: 600_000_000)
        XCTAssertTrue(vm.currentLessonState == .correct)
        var progress = ScenarioReasoningProgress()
        progress.select(0, for: question)
        vm.recordScenarioReasoningReveal(lesson: lesson, in: course, stepIndex: 0, progress: progress)
        XCTAssertEqual(vm.reasoningEvidenceSummary.measured, 0, "Selection alone is not a response")
        progress.reveal(for: question)
        vm.recordScenarioReasoningReveal(lesson: lesson, in: course, stepIndex: 2, progress: progress)
        XCTAssertEqual(vm.reasoningEvidenceSummary.measured, 0, "A future-step event must not record evidence")
        for _ in 0..<3 {
            vm.recordScenarioReasoningReveal(lesson: lesson, in: course, stepIndex: 0, progress: progress)
        }
        XCTAssertEqual(vm.reasoningEvidenceSummary.measured, 1)
        XCTAssertEqual(vm.reasoningEvidenceSummary.firstCorrect, 0)
        XCTAssertEqual(vm.reasoningEvidenceSummary.initialIncorrect, 1)
        XCTAssertEqual(vm.reasoningEvidenceSummary.unresolved, 1)
        XCTAssertEqual(vm.reasoningEvidenceSummary.unresolvedLessons, [lesson.title])
        XCTAssertEqual(vm.totalXP, 321)
        XCTAssertFalse(vm.isLessonCompleted(lesson))

        vm.navigationPath = [parent]
        progress.retry()
        progress.select(question.correctIndex, for: question)
        progress.reveal(for: question)
        vm.recordScenarioReasoningReveal(lesson: lesson, in: course, stepIndex: 0, progress: progress)
        XCTAssertEqual(vm.reasoningEvidenceSummary.laterCorrect, 0, "Off-route responses do not record evidence")

        let reopened = AppViewModel(store: store)
        XCTAssertEqual(reopened.reasoningEvidenceSummary.unresolved, 1)
        reopened.navigationPath = [parent, route]
        reopened.executeScenarioStep(first, enteredCommand: first.answer)
        try await Task.sleep(nanoseconds: 600_000_000)
        for _ in 0..<3 {
            reopened.recordScenarioReasoningReveal(lesson: lesson, in: course, stepIndex: 0, progress: progress)
        }
        let resolved = reopened.reasoningEvidenceSummary
        XCTAssertEqual(resolved.measured, 1)
        XCTAssertEqual(resolved.firstCorrect, 0)
        XCTAssertEqual(resolved.initialIncorrect, 1)
        XCTAssertEqual(resolved.laterCorrect, 1)
        XCTAssertEqual(resolved.unresolved, 0)
        XCTAssertTrue(resolved.unresolvedLessons.isEmpty)
        XCTAssertEqual(store.totalXP, 321)
        XCTAssertEqual(store.completedLessonIDs, [legacy])
        XCTAssertEqual(store.totalLessonAttempts, 20)
        XCTAssertTrue(store.unlockedAchievementIDs.contains("accuracy_expert"))
        XCTAssertEqual(store.reasoningEvidence["old-revision"], .firstCorrect)

        // Move through the real subsequent stages. A correct first response
        // contributes only once even if a later review gets it wrong.
        reopened.nextStep()
        let filter = scenario.steps[1]
        reopened.executeScenarioStep(filter, enteredCommand: filter.answer)
        try await Task.sleep(nanoseconds: 600_000_000)
        reopened.nextStep()
        let count = scenario.steps[2]
        let report = try XCTUnwrap(count.reasoningQuestion)
        reopened.executeScenarioStep(count, enteredCommand: count.answer)
        try await Task.sleep(nanoseconds: 600_000_000)
        progress.retry()
        progress.select(report.correctIndex, for: report)
        progress.reveal(for: report)
        reopened.recordScenarioReasoningReveal(lesson: lesson, in: course, stepIndex: 2, progress: progress)
        progress.retry()
        progress.select(0, for: report)
        progress.reveal(for: report)
        reopened.recordScenarioReasoningReveal(lesson: lesson, in: course, stepIndex: 2, progress: progress)
        let final = AppViewModel(store: store).reasoningEvidenceSummary
        XCTAssertEqual(final.measured, 2)
        XCTAssertEqual(final.firstCorrect, 1)
        XCTAssertEqual(final.initialIncorrect, 1)
        XCTAssertEqual(final.laterCorrect, 1)
        let raw = try XCTUnwrap(defaults.dictionary(forKey: "lt_reasoningEvidence_v1"))
        XCTAssertEqual(raw.count, 3)
        XCTAssertTrue(raw.values.allSatisfy { $0 is String })
        let currentKeys = raw.keys.filter { $0 != "old-revision" }
        XCTAssertTrue(currentKeys.allSatisfy { UUID(uuidString: $0) != nil })
        XCTAssertEqual(store.totalXP, 321, "Evidence is independent of completion and XP")
    }
}
