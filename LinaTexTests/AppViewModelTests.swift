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
        let lesson = try XCTUnwrap(basicsCourseLessons.first { $0.title == "cp - ファイル複製クエスト" })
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
        vm.cancelTypedPracticeExecution()
        try await Task.sleep(nanoseconds: 600_000_000)
        XCTAssertTrue(vm.currentLessonState == .waiting)
        XCTAssertEqual(vm.totalXP, 0)
        XCTAssertFalse(vm.isExecuting)

        vm.executeQuest(quest, enteredCommand: quest.answer)
        try await Task.sleep(nanoseconds: 600_000_000)
        XCTAssertTrue(vm.currentLessonState == .correct)
        XCTAssertTrue(vm.terminalOutput.contains("config.txt  config_backup.txt"))
        XCTAssertEqual(vm.totalXP, 50)
        XCTAssertFalse(vm.isLessonCompleted(lesson))
        vm.completeLesson(lesson)
        XCTAssertTrue(vm.isLessonCompleted(lesson))
        vm.resetLesson()
        let legacyLesson = try XCTUnwrap(basicsCourseLessons.first { $0.title == "rm - ファイル削除クエスト" })
        guard case .quest(let legacyQuest) = legacyLesson.content else { return XCTFail("Expected legacy quest") }
        XCTAssertNil(legacyQuest.typedPractice)
        vm.executeQuest(legacyQuest, enteredCommand: "rm")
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
            XCTAssertEqual(vm.totalXP, startingXP + 50, title)
            XCTAssertFalse(vm.isLessonCompleted(lesson), title)
            vm.completeLesson(lesson)
            XCTAssertTrue(vm.isLessonCompleted(lesson), title)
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
        let lesson = try XCTUnwrap(comprehensiveAllCourses.flatMap(\.chapters).flatMap(\.lessons).first { $0.title == "ログ解析の実務シナリオ" })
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
            XCTAssertEqual(vm.totalXP, startXP + 30)
            XCTAssertEqual(vm.terminalOutput, try XCTUnwrap(step.typedPractice).simulatedOutput(for: corrects[index]))
            XCTAssertFalse(vm.isLessonCompleted(lesson))
            if index < scenario.steps.count - 1 { vm.nextStep() }
        }
        vm.completeLesson(lesson)
        XCTAssertTrue(vm.isLessonCompleted(lesson))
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
