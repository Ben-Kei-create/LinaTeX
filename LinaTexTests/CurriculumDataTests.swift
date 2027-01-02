import XCTest
@testable import LinaTeX

class CurriculumDataTests: XCTestCase {

    // MARK: - Curriculum Structure Tests

    @MainActor
    func testComprehensiveAllCoursesIsNotEmpty() {
        XCTAssertFalse(comprehensiveAllCourses.isEmpty)
    }

    @MainActor
    func testCourseCountIsSeven() {
        XCTAssertEqual(comprehensiveAllCourses.count, 7)
    }

    @MainActor
    func testAllFourDifficultyLevelsAreAvailable() {
        let levels = comprehensiveAllCourses.map { $0.level }
        XCTAssertEqual(Set(levels.map(\.rawValue)).count, 4)
        XCTAssertEqual(levels.filter { $0 == .expert }.count, 4)
        XCTAssertTrue(levels.contains(.basics))
        XCTAssertTrue(levels.contains(.standard))
        XCTAssertTrue(levels.contains(.advanced))
        XCTAssertTrue(levels.contains(.expert))
    }

    // MARK: - Basics Course Tests

    @MainActor
    func testBasicsCourseLessons() {
        let basicsCourse = comprehensiveAllCourses.first(where: { $0.level == .basics })!
        XCTAssertGreaterThan(basicsCourse.chapters.count, 0)
        XCTAssertGreaterThan(basicsCourse.totalLessons, 0)
    }

    // MARK: - Standard Course Tests

    @MainActor
    func testStandardCourseLessons() {
        let standardCourse = comprehensiveAllCourses.first(where: { $0.level == .standard })!
        XCTAssertGreaterThan(standardCourse.chapters.count, 0)
        XCTAssertGreaterThan(standardCourse.totalLessons, 0)
    }

    // MARK: - Advanced Course Tests

    @MainActor
    func testAdvancedCourseLessons() {
        let advancedCourse = comprehensiveAllCourses.first(where: { $0.level == .advanced })!
        XCTAssertGreaterThan(advancedCourse.chapters.count, 0)
        XCTAssertGreaterThan(advancedCourse.totalLessons, 0)
    }

    // MARK: - Lesson Content Tests

    @MainActor
    func testAllLessonsHaveContent() {
        for course in comprehensiveAllCourses {
            for chapter in course.chapters {
                for lesson in chapter.lessons {
                    XCTAssertNotNil(lesson.content)
                }
            }
        }
    }

    @MainActor
    func testLessonContentTypes() {
        var hasConceptLessons = false
        var hasQuestLessons = false
        var hasScenarioLessons = false
        var hasQuizLessons = false

        for course in comprehensiveAllCourses {
            for chapter in course.chapters {
                for lesson in chapter.lessons {
                    switch lesson.content {
                    case .concept:
                        hasConceptLessons = true
                    case .quest:
                        hasQuestLessons = true
                    case .scenario:
                        hasScenarioLessons = true
                    case .quiz:
                        hasQuizLessons = true
                    }
                }
            }
        }

        XCTAssertTrue(hasConceptLessons)
        XCTAssertTrue(hasQuestLessons)
        XCTAssertTrue(hasScenarioLessons)
        XCTAssertTrue(hasQuizLessons)
    }

    // MARK: - Lesson Properties Tests

    @MainActor
    func testAllLessonsHaveEmojis() {
        for course in comprehensiveAllCourses {
            for chapter in course.chapters {
                for lesson in chapter.lessons {
                    XCTAssertFalse(lesson.emoji.isEmpty)
                }
            }
        }
    }

    @MainActor
    func testAllLessonsHaveTitles() {
        for course in comprehensiveAllCourses {
            for chapter in course.chapters {
                for lesson in chapter.lessons {
                    XCTAssertFalse(lesson.title.isEmpty)
                }
            }
        }
    }

    @MainActor
    func testAllLessonsHaveValidDuration() {
        for course in comprehensiveAllCourses {
            for chapter in course.chapters {
                for lesson in chapter.lessons {
                    XCTAssertGreaterThan(lesson.estimatedMinutes, 0)
                }
            }
        }
    }
}

extension CurriculumDataTests {
    @MainActor
    func testDialogueCoveragePreservesEveryConceptSection() {
        for lesson in comprehensiveAllCourses.flatMap({ $0.chapters }).flatMap({ $0.lessons }) {
            let turns = LessonDialogue.turns(for: lesson)
            XCTAssertFalse(turns.isEmpty, lesson.title)
            XCTAssertEqual(turns.map(\.id), Array(turns.indices))
            for turn in turns {
                XCTAssertFalse(turn.explanation.isEmpty)
                if let correct = turn.correctChoice {
                    XCTAssertTrue(turn.choices.indices.contains(correct), lesson.title)
                    XCTAssertEqual(turn.choices.count, 3, lesson.title)
                    XCTAssertEqual(Set(turn.choices).count, turn.choices.count, lesson.title)
                    XCTAssertEqual(turn.choiceFeedback.count, turn.choices.count, lesson.title)
                    XCTAssertEqual(Set(turn.choiceFeedback).count, turn.choices.count, lesson.title)
                    for choice in turn.choices.indices {
                        XCTAssertFalse(turn.feedback(for: choice)?.isEmpty ?? true, lesson.title)
                    }
                    XCTAssertNil(turn.feedback(for: -1))
                    XCTAssertNil(turn.feedback(for: turn.choices.count))
                } else {
                    XCTAssertTrue(turn.choices.isEmpty)
                    XCTAssertTrue(turn.choiceFeedback.isEmpty)
                }
            }
            if case .concept(let concept) = lesson.content {
                for section in concept.sections {
                    XCTAssertTrue(turns.contains { $0.explanation == section.body &&
                        $0.example == section.codeSample && $0.caution == section.tip }, section.heading)
                }
            }
        }
    }

    @MainActor
    func testDialogueChoiceFeedbackRespondsToTheActualSelection() throws {
        let lesson = try XCTUnwrap(basicsCourseLessons.first { $0.title.hasPrefix("cp -") })
        let turn = try XCTUnwrap(LessonDialogue.turns(for: lesson).first)
        let wrongMove = try XCTUnwrap(turn.choices.firstIndex { $0.hasPrefix("mv ") })
        let wrongTouch = try XCTUnwrap(turn.choices.firstIndex { $0.hasPrefix("touch ") })
        XCTAssertTrue(try XCTUnwrap(turn.feedback(for: wrongMove)).contains("元の名前"))
        XCTAssertTrue(try XCTUnwrap(turn.feedback(for: wrongTouch)).contains("空のファイル"))
        XCTAssertNotEqual(turn.feedback(for: wrongMove), turn.feedback(for: wrongTouch))
    }

    @MainActor
    func testDialogueMigratesUnfinishedLegacySelectionWithoutLosingEarlierTurns() throws {
        let turns = LessonDialogue.turns(for: basicsCourseLessons[0])
        let legacyJSON = Data(#"{"index":0,"selectedChoice":1,"revealed":true,"finished":false}"#.utf8)
        let legacy = try JSONDecoder().decode(LessonDialogueProgress.self, from: legacyJSON)
        XCTAssertNil(legacy.revision)
        let resumed = try XCTUnwrap(legacy.resumed(for: turns))
        XCTAssertEqual(resumed.index, 0)
        XCTAssertNil(resumed.selectedChoice)
        XCTAssertFalse(resumed.revealed)
        XCTAssertEqual(resumed.revision, LessonDialogueProgress().revision)

        // Earlier turns and finished guides remain valid; only the changed active choice is reset.
        var old = LessonDialogueProgress()
        old.revision = nil
        old.index = turns.count - 1
        old.revealed = true
        old.finished = true
        let finished = try XCTUnwrap(old.resumed(for: turns))
        XCTAssertTrue(finished.finished)
        XCTAssertEqual(finished.index, turns.count - 1)

        old.finished = false
        let reflection = try XCTUnwrap(old.resumed(for: turns))
        XCTAssertEqual(reflection.index, turns.count - 1)
        XCTAssertTrue(reflection.revealed)

        var current = LessonDialogueProgress()
        current.selectedChoice = 1
        current.revealed = true
        XCTAssertEqual(current.resumed(for: turns), current)
    }

    @MainActor
    func testQuizPreparationDoesNotExposeGradedQuestionsOrAnswers() {
        for lesson in comprehensiveAllCourses.flatMap({ $0.chapters }).flatMap({ $0.lessons }) {
            if case .quiz = lesson.content {
                let turns = LessonDialogue.turns(for: lesson)
                XCTAssertEqual(turns.count, 1)
                XCTAssertTrue(turns.allSatisfy { $0.correctChoice == nil && $0.example == nil })
                XCTAssertEqual(turns.first?.explanation, QuizFoundation.material(for: lesson), lesson.title)
            }
        }
    }

    @MainActor
    func testDialogueRequiresPredictionBeforeRevealAndCannotPrematurelyFinish() {
        let lesson = basicsCourseLessons[0]
        let turns = LessonDialogue.turns(for: lesson)
        let first = turns[0]
        XCTAssertFalse(first.choices.isEmpty)
        var progress = LessonDialogueProgress()
        progress.advance(count: turns.count)
        XCTAssertEqual(progress.index, 0)
        progress.reveal(turn: first)
        XCTAssertFalse(progress.revealed)
        progress.selectedChoice = 0
        progress.reveal(turn: first)
        XCTAssertTrue(progress.revealed)
        progress.advance(count: turns.count)
        XCTAssertEqual(progress.index, 1)
        XCTAssertFalse(progress.finished)
        XCTAssertNil(progress.selectedChoice)
        XCTAssertFalse(progress.revealed)
        while !progress.finished {
            let turn = turns[progress.index]
            if !turn.choices.isEmpty { progress.selectedChoice = 0 }
            progress.reveal(turn: turn)
            progress.advance(count: turns.count)
        }
        XCTAssertTrue(progress.finished)
    }
}


extension CurriculumDataTests {
    @MainActor
    func testCopyAndMoveDiagramsShareTheirTerminalFixtures() {
        let copy = CopyPractice(source: "config.txt", destination: "config_backup.txt")
        let moved = MovePractice(source: "draft.log", directory: "records")
        let copyDiagram = copy.transferDiagram
        XCTAssertEqual(copyDiagram.before.map(\.exists), [true, false])
        XCTAssertEqual(copyDiagram.after.map(\.exists), [true, true])
        XCTAssertTrue(copyDiagram.sourceRemains)
        XCTAssertEqual(copyDiagram.after[0].content, copyDiagram.after[1].content)
        XCTAssertEqual(copyDiagram.after[1].content, "mode=development")
        XCTAssertTrue(copy.simulatedOutput.contains(copyDiagram.after[1].path))
        XCTAssertTrue(copy.simulatedOutput.contains(copyDiagram.after[1].content ?? "missing"))
        let moveDiagram = moved.transferDiagram
        XCTAssertEqual(moveDiagram.before.map(\.exists), [true, false])
        XCTAssertEqual(moveDiagram.after.map(\.exists), [false, true])
        XCTAssertFalse(moveDiagram.sourceRemains)
        XCTAssertEqual(moveDiagram.after[1].path, "records/draft.log")
        XCTAssertNil(moveDiagram.after[1].content, "The move fixture verifies location, not file bytes")
        XCTAssertTrue(moved.simulatedOutput.contains("$ ls records/\ndraft.log"))
    }

    @MainActor
    func testCopyPracticeRequiresBothArgumentsInCorrectOrder() throws {
        let lessons = comprehensiveAllCourses.flatMap(\.chapters).flatMap(\.lessons)
        let typed = lessons.compactMap { lesson -> (Lesson, QuestLesson)? in
            guard case .quest(let quest) = lesson.content, quest.copyPractice != nil else { return nil }
            return (lesson, quest)
        }
        XCTAssertEqual(typed.count, 1)
        let (lesson, quest) = try XCTUnwrap(typed.first)
        let practice = try XCTUnwrap(quest.copyPractice)
        XCTAssertEqual(lesson.id, Lesson.stableID(for: "cp - ファイル複製クエスト"))
        XCTAssertEqual(quest.answer, practice.command)
        XCTAssertNil(practice.errorMessage(for: practice.command))
        XCTAssertNil(practice.errorMessage(for: "  cp   config.txt   config_backup.txt "))
        XCTAssertTrue(try XCTUnwrap(practice.errorMessage(for: "cp")).contains("引数が不足"))
        XCTAssertTrue(try XCTUnwrap(practice.errorMessage(for: "cp config.txt")).contains("引数が不足"))
        XCTAssertTrue(try XCTUnwrap(practice.errorMessage(for: "cp config_backup.txt config.txt")).contains("逆"))
        XCTAssertTrue(try XCTUnwrap(practice.errorMessage(for: "mv config.txt config_backup.txt")).contains("元の場所"))
        XCTAssertTrue(try XCTUnwrap(practice.errorMessage(for: "touch config_backup.txt")).contains("空のファイル"))
        XCTAssertNotNil(practice.errorMessage(for: "cp config.txt config.txt"))
        XCTAssertNotNil(practice.errorMessage(for: "cp missing.txt config_backup.txt"))
        XCTAssertNotNil(practice.errorMessage(for: practice.command + " extra.txt"))
        XCTAssertNotNil(practice.errorMessage(for: practice.command + "; ls"))
        XCTAssertEqual(practice.simulatedOutput.components(separatedBy: "mode=development").count, 3)
        XCTAssertTrue(practice.simulatedOutput.contains("config.txt  config_backup.txt"))
        XCTAssertFalse(LessonDialogue.turns(for: lesson).contains { $0.example?.contains(quest.answer) == true })
    }
}


extension CurriculumDataTests {
    @MainActor
    func testTypedAdjacentQuestFixturesAndFeedback() throws {
        let lessons = comprehensiveAllCourses.flatMap(\.chapters).flatMap(\.lessons)
        let typed = lessons.compactMap { lesson -> (Lesson, QuestLesson)? in
            guard case .quest(let quest) = lesson.content, quest.typedPractice != nil else { return nil }
            return (lesson, quest)
        }
        XCTAssertEqual(typed.count, 12)
        for (lesson, quest) in typed {
            let practice = try XCTUnwrap(quest.typedPractice)
            XCTAssertEqual(quest.answer, practice.command)
            XCTAssertTrue(quest.options.isEmpty)
            XCTAssertEqual(lesson.id, Lesson.stableID(for: lesson.title))
            if quest.answer.contains(" ") {
                XCTAssertFalse(LessonDialogue.turns(for: lesson).contains { $0.example?.contains(quest.answer) == true })
            } else {
                // pwd and id genuinely have no required arguments; their fixture output
                // is revealed after correct input, never in the guide.
                XCTAssertTrue(["pwd", "id"].contains(quest.answer))
                let hidden = quest.answer == "pwd" ? "/home/learner/workshop" : "uid=1001(learner)"
                XCTAssertFalse(LessonDialogue.turns(for: lesson).contains { turn in
                    turn.explanation.contains(hidden) || turn.example?.contains(hidden) == true
                })
            }
            XCTAssertNil(practice.errorMessage(for: quest.answer))
            XCTAssertNotNil(practice.errorMessage(for: quest.answer + " extra"))
            XCTAssertNotNil(practice.errorMessage(for: quest.answer + "; ls"))
            XCTAssertTrue(practice.simulatedOutput.contains("[模擬確認]"))
        }
        let move = MovePractice(source: "draft.log", directory: "records")
        XCTAssertNil(move.errorMessage(for: "mv draft.log records"))
        XCTAssertTrue(try XCTUnwrap(move.errorMessage(for: "mv records/ draft.log")).contains("逆"))
        XCTAssertTrue(try XCTUnwrap(move.errorMessage(for: "cp draft.log records/")).contains("元にも"))
        XCTAssertTrue(move.simulatedOutput.contains("$ ls\nrecords/\n"))
        XCTAssertTrue(move.simulatedOutput.contains("$ ls records/\ndraft.log"))

        let list = ListDetailsPractice(directory: "reports")
        XCTAssertNil(list.errorMessage(for: "ls reports -l"))
        XCTAssertTrue(try XCTUnwrap(list.errorMessage(for: "ls reports")).contains("-l"))
        XCTAssertTrue(try XCTUnwrap(list.errorMessage(for: "ls -l other")).contains("reports/"))
        XCTAssertTrue(list.simulatedOutput.contains("-rw-r--r--"))
        XCTAssertTrue(list.simulatedOutput(for: "ls reports -l").contains("$ ls reports -l"))

        let touch = TouchPractice(filename: "review.sh")
        XCTAssertTrue(try XCTUnwrap(touch.errorMessage(for: "mkdir review.sh")).contains("ディレクトリ"))
        XCTAssertNotNil(touch.errorMessage(for: "touch"))
        XCTAssertNotNil(touch.errorMessage(for: "touch other.sh"))
        XCTAssertTrue(touch.simulatedOutput.contains("0 review.sh"))
    }
}


extension CurriculumDataTests {
    @MainActor
    func testReadOnlyTextPracticeFiltersAndPreviewsWithoutMutatingSource() throws {
        let grep = GrepPractice(pattern: "WARNING", filename: "service.log")
        XCTAssertNil(grep.errorMessage(for: "grep WARNING service.log"))
        XCTAssertNil(grep.errorMessage(for: #"grep -F "WARNING" service.log"#))
        XCTAssertTrue(try XCTUnwrap(grep.errorMessage(for: "cat service.log")).contains("すべての行"))
        XCTAssertTrue(try XCTUnwrap(grep.errorMessage(for: "grep -i WARNING service.log")).contains("区別"))
        XCTAssertTrue(try XCTUnwrap(grep.errorMessage(for: "grep -v WARNING service.log")).contains("一致しない"))
        XCTAssertTrue(try XCTUnwrap(grep.errorMessage(for: "grep service.log WARNING")).contains("逆"))
        XCTAssertNotNil(grep.errorMessage(for: "grep warning service.log"))
        XCTAssertNotNil(grep.errorMessage(for: "grep WARNING other.log"))
        let grepResult = try XCTUnwrap(grep.simulatedOutput.components(separatedBy: "$ " + grep.command + "\n").last)
        XCTAssertTrue(grepResult.contains("WARNING cache slow"))
        XCTAssertTrue(grepResult.contains("WARNING timeout"))
        XCTAssertFalse(grepResult.contains("INFO"))
        XCTAssertFalse(grepResult.contains("warning note only"))
        XCTAssertTrue(grep.simulatedOutput(for: "grep WARNING service.log").contains("$ grep WARNING service.log"))

        let sed = SedPreviewPractice(oldValue: "staging", newValue: "production", filename: "routing.conf")
        XCTAssertNil(sed.errorMessage(for: "sed s/staging/production/g routing.conf"))
        XCTAssertNil(sed.errorMessage(for: #"sed "s/staging/production/g" routing.conf"#))
        XCTAssertTrue(try XCTUnwrap(sed.errorMessage(for: "sed 's/staging/production/' routing.conf")).contains("最初"))
        XCTAssertTrue(try XCTUnwrap(sed.errorMessage(for: "sed 's/production/staging/g' routing.conf")).contains("逆"))
        XCTAssertTrue(try XCTUnwrap(sed.errorMessage(for: "sed -i 's/staging/production/g' routing.conf")).contains("直接編集"))
        XCTAssertTrue(try XCTUnwrap(sed.errorMessage(for: "sed 's/staging/production/g' routing.conf > routing.conf")).contains("保存"))
        XCTAssertNotNil(sed.errorMessage(for: "sed 's/staging/production/g' other.conf"))
        XCTAssertTrue(sed.simulatedOutput.contains("routes=production,production"))
        XCTAssertEqual(sed.simulatedOutput.components(separatedBy: "routes=staging,staging").count, 3)
        XCTAssertTrue(sed.simulatedOutput.contains("timeout=30"))
        XCTAssertTrue(sed.simulatedOutput(for: "sed s/staging/production/g routing.conf").contains("$ sed s/staging/production/g routing.conf"))
    }
}


extension CurriculumDataTests {
    @MainActor
    func testNavigationPracticeChecksLocationAndRelativeOrAbsoluteDestination() throws {
        let pwd = WorkingDirectoryPractice(currentPath: "/home/learner/workshop")
        XCTAssertNil(pwd.errorMessage(for: "pwd"))
        XCTAssertNil(pwd.errorMessage(for: "pwd -P"))
        XCTAssertNil(pwd.errorMessage(for: "pwd -L"))
        XCTAssertTrue(try XCTUnwrap(pwd.errorMessage(for: "ls")).contains("絶対パス"))
        XCTAssertTrue(try XCTUnwrap(pwd.errorMessage(for: "cd ..")).contains("移動"))
        XCTAssertTrue(try XCTUnwrap(pwd.errorMessage(for: "pwd examples")).contains("引数"))
        XCTAssertNotNil(pwd.errorMessage(for: "pwd; ls"))
        XCTAssertTrue(pwd.simulatedOutput.contains("$ pwd\n/home/learner/workshop"))
        XCTAssertTrue(pwd.simulatedOutput(for: "pwd -P").contains("$ pwd -P"))

        let cd = ChangeDirectoryPractice(currentPath: "/home/learner/workshop", directory: "examples")
        for accepted in ["cd examples", "cd examples/", "cd ./examples", "cd /home/learner/workshop/examples", "cd /home/learner/workshop/examples/"] {
            XCTAssertNil(cd.errorMessage(for: accepted), accepted)
        }
        XCTAssertTrue(try XCTUnwrap(cd.errorMessage(for: "ls examples")).contains("現在地"))
        XCTAssertTrue(try XCTUnwrap(cd.errorMessage(for: "mv examples")).contains("ファイル"))
        XCTAssertTrue(try XCTUnwrap(cd.errorMessage(for: "cd")).contains("ホーム"))
        XCTAssertTrue(try XCTUnwrap(cd.errorMessage(for: "cd ..")).contains("親"))
        XCTAssertNotNil(cd.errorMessage(for: "cd /examples"))
        XCTAssertNotNil(cd.errorMessage(for: "cd examples; ls"))
        XCTAssertTrue(cd.simulatedOutput.contains("$ pwd\n/home/learner/workshop\n"))
        XCTAssertTrue(cd.simulatedOutput.contains("$ pwd\n/home/learner/workshop/examples"))
        XCTAssertTrue(cd.simulatedOutput.contains("README.md  demo.txt"))
        XCTAssertTrue(cd.simulatedOutput(for: "cd ./examples").contains("$ cd ./examples"))
    }
}


extension CurriculumDataTests {
    @MainActor
    func testLogPredictionAndReportingReasoningDistinguishMatchesFromIncidents() throws {
        let lesson = try XCTUnwrap(comprehensiveAllCourses.flatMap(\.chapters).flatMap(\.lessons)
            .first { $0.title == "ログ解析の実務シナリオ" })
        guard case .scenario(let scenario) = lesson.content else { return XCTFail("Expected log scenario") }
        let prediction = try XCTUnwrap(scenario.steps[0].reasoningQuestion)
        let report = try XCTUnwrap(scenario.steps[2].reasoningQuestion)
        XCTAssertNil(scenario.steps[1].reasoningQuestion)
        XCTAssertEqual(prediction.correctIndex, 1)
        XCTAssertTrue(prediction.choices[1].text.contains("2 行"))
        XCTAssertTrue(prediction.choices[0].text.contains("5 行"))
        XCTAssertTrue(prediction.choices[2].feedback.contains("文字列 ERROR"))
        XCTAssertEqual(report.correctIndex, 2)
        XCTAssertTrue(report.choices[0].feedback.contains("同じ原因"))
        XCTAssertTrue(report.choices[1].feedback.contains("完全") || report.choices[1].feedback.contains("すべての機能"))
        XCTAssertTrue(report.choices[2].feedback.contains("一致行数"))
        for question in [prediction, report] {
            var state = ScenarioReasoningProgress()
            XCTAssertFalse(state.canAdvance(for: question))
            XCTAssertNil(state.feedback(for: question))
            for wrong in question.choices.indices where wrong != question.correctIndex {
                state.select(wrong, for: question)
                XCTAssertNil(state.feedback(for: question))
                state.reveal(for: question)
                XCTAssertEqual(state.feedback(for: question), question.choices[wrong].feedback)
                XCTAssertFalse(state.canAdvance(for: question))
                state.retry()
            }
            state.select(question.correctIndex, for: question)
            XCTAssertFalse(state.canAdvance(for: question))
            state.reveal(for: question)
            XCTAssertTrue(state.canAdvance(for: question))
        }
    }

    func testLogScenarioRequiresCompleteReadFilterAndCountPipelines() throws {
        let all = comprehensiveAllCourses.flatMap(\.chapters).flatMap(\.lessons)
        let lesson = try XCTUnwrap(all.first { $0.title == "ログ解析の実務シナリオ" })
        guard case .scenario(let scenario) = lesson.content else { return XCTFail("Expected log scenario") }
        XCTAssertEqual(lesson.id, Lesson.stableID(for: lesson.title))
        XCTAssertEqual(scenario.steps.count, 3)
        let typedSteps = all.flatMap { item -> [ScenarioStep] in
            if case .scenario(let scenario) = item.content { return scenario.steps.filter { $0.typedPractice != nil } }
            return []
        }
        XCTAssertEqual(typedSteps.count, 18)
        let practices = try scenario.steps.map { try XCTUnwrap($0.typedPractice) }
        for (step, practice) in zip(scenario.steps, practices) {
            XCTAssertEqual(step.answer, practice.command)
            XCTAssertTrue(step.options.isEmpty)
            XCTAssertNil(practice.errorMessage(for: practice.command))
            XCTAssertNotNil(practice.errorMessage(for: practice.command + "; ls"))
            XCTAssertNotNil(practice.errorMessage(for: practice.command + " > application.log"))
        }
        // The earlier guide already contained these three commands; keep its four turns.
        let guide = LessonDialogue.turns(for: lesson)
        XCTAssertEqual(guide.count, 4)
        XCTAssertTrue(guide[0].explanation.contains("パイプ"))
        for practice in practices {
            XCTAssertFalse(guide.contains { $0.example?.contains(practice.command) == true })
        }

        XCTAssertTrue(try XCTUnwrap(practices[0].errorMessage(for: "cat")).contains("標準入力"))
        XCTAssertTrue(try XCTUnwrap(practices[0].errorMessage(for: "tail application.log")).contains("一部"))
        XCTAssertTrue(practices[0].simulatedOutput.contains("INFO: Recovered"))

        XCTAssertNil(practices[1].errorMessage(for: "cat application.log|grep 'ERROR'"))
        XCTAssertTrue(try XCTUnwrap(practices[1].errorMessage(for: "grep ERROR application.log")).contains("同じ結果"))
        XCTAssertTrue(try XCTUnwrap(practices[1].errorMessage(for: "cat application.log")).contains("まだ絞り込んでいません"))
        XCTAssertFalse(practices[1].simulatedOutput.contains("INFO"))
        XCTAssertFalse(practices[1].simulatedOutput.contains("WARNING"))
        XCTAssertTrue(practices[1].simulatedOutput.contains("ERROR: Connection timeout"))

        XCTAssertNil(practices[2].errorMessage(for: "grep ERROR application.log | wc -l"))
        XCTAssertTrue(try XCTUnwrap(practices[2].errorMessage(for: "cat application.log | wc -l")).contains("全ログ"))
        XCTAssertTrue(try XCTUnwrap(practices[2].errorMessage(for: "cat application.log | grep ERROR | wc -w")).contains("単語数"))
        XCTAssertTrue(practices[2].simulatedOutput.contains("\n2\n"))
        XCTAssertTrue(practices[2].simulatedOutput.contains("全 5 行"))
        XCTAssertTrue(practices[2].simulatedOutput(for: "grep ERROR application.log | wc -l").contains("$ grep ERROR application.log | wc -l"))
    }
}


extension CurriculumDataTests {
    @MainActor
    func testIdentityAndLeastPrivilegePracticeFeedbackAndPermissionBits() throws {
        let identity = IdentityPractice(username: "learner", uid: 1001, group: "qa", groupID: 1200)
        XCTAssertNil(identity.errorMessage(for: "id"))
        XCTAssertTrue(try XCTUnwrap(identity.errorMessage(for: "whoami")).contains("UID"))
        XCTAssertTrue(try XCTUnwrap(identity.errorMessage(for: "groups")).contains("GID"))
        XCTAssertTrue(try XCTUnwrap(identity.errorMessage(for: "id -u")).contains("UID だけ"))
        XCTAssertNotNil(identity.errorMessage(for: "id -G"))
        XCTAssertNotNil(identity.errorMessage(for: "sudo id"))
        XCTAssertTrue(identity.simulatedOutput.contains("uid=1001(learner) gid=1001(learner)"))
        XCTAssertTrue(identity.simulatedOutput.contains("groups=1001(learner),1200(qa)"))
        XCTAssertTrue(identity.reflectionExplanation.contains("ACL"))

        let permission = PermissionPractice(filename: "audit.sh")
        for input in ["chmod 750 audit.sh", "chmod 0750 audit.sh", "chmod u=rwx,g=rx,o= audit.sh"] {
            XCTAssertNil(permission.errorMessage(for: input), input)
            XCTAssertTrue(permission.simulatedOutput(for: input).contains("$ " + input))
        }
        XCTAssertTrue(try XCTUnwrap(permission.errorMessage(for: "chmod 777 audit.sh")).contains("rwxrwxrwx"))
        XCTAssertTrue(try XCTUnwrap(permission.errorMessage(for: "chmod 755 audit.sh")).contains("rwxr-xr-x"))
        XCTAssertTrue(try XCTUnwrap(permission.errorMessage(for: "chmod 700 audit.sh")).contains("rwx------"))
        XCTAssertTrue(try XCTUnwrap(permission.errorMessage(for: "chmod 640 audit.sh")).contains("rw-r-----"))
        XCTAssertTrue(try XCTUnwrap(permission.errorMessage(for: "chmod u+x audit.sh")).contains("追加するだけ"))
        XCTAssertTrue(try XCTUnwrap(permission.errorMessage(for: "chmod audit.sh 750")).contains("逆"))
        XCTAssertNotNil(permission.errorMessage(for: "chmod 888 audit.sh"))
        XCTAssertNotNil(permission.errorMessage(for: "chmod 750 other.sh"))
        XCTAssertNotNil(permission.errorMessage(for: "chmod -R 750 audit.sh"))
        XCTAssertNotNil(permission.errorMessage(for: "chmod 750 audit.sh; ls"))
        XCTAssertTrue(permission.simulatedOutput.contains("-rw-r----- 1 learner qa 128"))
        XCTAssertTrue(permission.simulatedOutput.contains("-rwxr-x--- 1 learner qa 128"))
    }
}


extension CurriculumDataTests {
    @MainActor
    func testMockRemoteAccessAndHTTPStatusPractice() throws {
        let ssh = SSHLoginPractice(username: "trainee", hostname: "lab.example.test")
        for input in ["ssh trainee@lab.example.test", "ssh -l trainee lab.example.test", "ssh -p 22 trainee@lab.example.test"] {
            XCTAssertNil(ssh.errorMessage(for: input), input)
            XCTAssertTrue(ssh.simulatedOutput(for: input).contains("$ " + input))
        }
        XCTAssertTrue(try XCTUnwrap(ssh.errorMessage(for: "telnet lab.example.test")).contains("暗号化"))
        XCTAssertTrue(try XCTUnwrap(ssh.errorMessage(for: "ssh lab.example.test")).contains("利用者名"))
        XCTAssertTrue(try XCTUnwrap(ssh.errorMessage(for: "ssh root@lab.example.test")).contains("認可"))
        XCTAssertTrue(try XCTUnwrap(ssh.errorMessage(for: "ssh trainee@other.test")).contains("接続先"))
        XCTAssertTrue(try XCTUnwrap(ssh.errorMessage(for: "ssh -o StrictHostKeyChecking=no trainee@lab.example.test")).contains("検証"))
        XCTAssertNotNil(ssh.errorMessage(for: "ssh trainee@lab.example.test ls"))
        XCTAssertTrue(ssh.simulatedOutput.contains("登録済みホスト鍵と一致"))
        XCTAssertTrue(ssh.simulatedOutput.contains("認証情報は入力していません"))
        XCTAssertTrue(ssh.simulatedOutput.contains("trainee@lab.example.test:~$"))

        let http = HTTPStatusPractice(endpoint: "https://api.example.test/status")
        for input in ["curl -i https://api.example.test/status", "curl --include https://api.example.test/status",
                      "curl https://api.example.test/status -i", "curl -i -X GET https://api.example.test/status"] {
            XCTAssertNil(http.errorMessage(for: input), input)
            XCTAssertTrue(http.simulatedOutput(for: input).contains("$ " + input))
        }
        XCTAssertTrue(try XCTUnwrap(http.errorMessage(for: "curl https://api.example.test/status")).contains("ステータス"))
        XCTAssertTrue(try XCTUnwrap(http.errorMessage(for: "curl -I https://api.example.test/status")).contains("HEAD"))
        XCTAssertTrue(try XCTUnwrap(http.errorMessage(for: "curl -o out.json https://api.example.test/status")).contains("保存"))
        XCTAssertTrue(try XCTUnwrap(http.errorMessage(for: "curl -X POST https://api.example.test/status")).contains("GET"))
        XCTAssertNotNil(http.errorMessage(for: "curl -i https://other.test/status"))
        XCTAssertNotNil(http.errorMessage(for: "curl -i https://api.example.test/status; ls"))
        XCTAssertTrue(http.simulatedOutput.contains("HTTP/1.1 200 OK"))
        XCTAssertTrue(http.simulatedOutput.contains("Content-Type: application/json"))
        XCTAssertTrue(http.simulatedOutput.contains(#"{"state":"ready","items":3}"#))
        XCTAssertTrue(http.simulatedOutput.contains("実際のネットワーク通信"))
    }
}


extension CurriculumDataTests {
    @MainActor
    func testFileOrganizationReasoningVerifiesBackupAndScopesDeletionBeforeCleanup() throws {
        let lesson = try XCTUnwrap(comprehensiveAllCourses.flatMap(\.chapters).flatMap(\.lessons)
            .first { $0.title == "ファイル操作の複合シナリオ" })
        guard case .scenario(let scenario) = lesson.content else { return XCTFail("Expected file organization scenario") }
        let copy = try XCTUnwrap(scenario.steps[0].reasoningQuestion)
        let beforeCleanup = try XCTUnwrap(scenario.steps[1].reasoningQuestion)
        XCTAssertNil(scenario.steps[2].reasoningQuestion)
        XCTAssertEqual(copy.correctIndex, 1)
        XCTAssertTrue(copy.prompt.contains("settings.ini"))
        XCTAssertTrue(copy.prompt.contains("snapshot.ini"))
        XCTAssertTrue(copy.choices[0].feedback.contains("内容の一致"))
        XCTAssertTrue(copy.choices[1].feedback.contains("別媒体"))
        XCTAssertTrue(copy.choices[2].feedback.contains("削除や置き換え"))
        XCTAssertEqual(beforeCleanup.correctIndex, 2)
        XCTAssertTrue(beforeCleanup.choices[0].text.contains("archive/session.tmp"))
        XCTAssertTrue(beforeCleanup.choices[0].feedback.contains("拡張子だけ"))
        XCTAssertTrue(beforeCleanup.choices[1].feedback.contains("復元"))
        XCTAssertTrue(beforeCleanup.choices[2].text.contains("scratch.log"))
        XCTAssertTrue(beforeCleanup.choices[2].feedback.contains("削除してよい"))
        XCTAssertTrue(beforeCleanup.choices[2].feedback.contains("許可"))
        for question in [copy, beforeCleanup] {
            var progress = ScenarioReasoningProgress()
            XCTAssertFalse(progress.canAdvance(for: question))
            XCTAssertNil(progress.feedback(for: question))
            for wrong in question.choices.indices where wrong != question.correctIndex {
                progress.select(wrong, for: question)
                XCTAssertNil(progress.feedback(for: question))
                progress.reveal(for: question)
                XCTAssertEqual(progress.feedback(for: question), question.choices[wrong].feedback)
                XCTAssertFalse(progress.canAdvance(for: question))
                progress.retry()
            }
            progress.select(question.correctIndex, for: question)
            XCTAssertFalse(progress.canAdvance(for: question))
            progress.reveal(for: question)
            XCTAssertTrue(progress.canAdvance(for: question))
        }
    }

    func testFileOrganizationTransferPreservesAndMovesOnlyIntendedFiles() throws {
        let all = comprehensiveAllCourses.flatMap(\.chapters).flatMap(\.lessons)
        let lesson = try XCTUnwrap(all.first { $0.title == "ファイル操作の複合シナリオ" })
        guard case .scenario(let scenario) = lesson.content else { return XCTFail("Expected file organization scenario") }
        XCTAssertEqual(lesson.id, Lesson.stableID(for: lesson.title))
        XCTAssertEqual(scenario.steps.count, 3)
        let guide = LessonDialogue.turns(for: lesson)
        XCTAssertEqual(guide.count, 4)
        let practices = try scenario.steps.map { try XCTUnwrap($0.typedPractice) }
        for (step, practice) in zip(scenario.steps, practices) {
            XCTAssertTrue(step.options.isEmpty)
            XCTAssertEqual(step.answer, practice.command)
            XCTAssertNil(practice.errorMessage(for: practice.command))
            XCTAssertNotNil(practice.errorMessage(for: practice.command + "; ls"))
            XCTAssertFalse(guide.contains { $0.example?.contains(practice.command) == true })
        }
        XCTAssertTrue(try XCTUnwrap(practices[0].errorMessage(for: "mv settings.ini snapshot.ini")).contains("元の場所"))
        XCTAssertTrue(try XCTUnwrap(practices[0].errorMessage(for: "cp snapshot.ini settings.ini")).contains("逆"))
        XCTAssertTrue(practices[0].simulatedOutput.contains("settings.ini  snapshot.ini"))
        XCTAssertTrue(practices[0].simulatedOutput.contains("mode=review"))

        XCTAssertNil(practices[1].errorMessage(for: "mv session.tmp archive"))
        XCTAssertTrue(try XCTUnwrap(practices[1].errorMessage(for: "cp session.tmp archive/")).contains("元にも"))
        XCTAssertTrue(practices[1].simulatedOutput.contains("$ ls archive/\nsession.tmp"))
        XCTAssertTrue(practices[1].simulatedOutput.contains("settings.ini  snapshot.ini"))

        XCTAssertNil(practices[2].errorMessage(for: "rm -- scratch.log"))
        XCTAssertTrue(try XCTUnwrap(practices[2].errorMessage(for: "rm *.log")).contains("ワイルドカード"))
        XCTAssertTrue(try XCTUnwrap(practices[2].errorMessage(for: "rm -rf archive/")).contains("再帰削除"))
        XCTAssertTrue(try XCTUnwrap(practices[2].errorMessage(for: "rm settings.ini")).contains("一件だけ"))
        XCTAssertTrue(try XCTUnwrap(practices[2].errorMessage(for: "rm -i scratch.log")).contains("自動応答は行いません"))
        let final = try XCTUnwrap(practices[2].simulatedOutput.components(separatedBy: "$ rm scratch.log\n").last)
        XCTAssertTrue(final.contains("$ ls\nREADME.md  archive/  settings.ini  snapshot.ini"))
        XCTAssertTrue(final.contains("$ ls archive/\nsession.tmp"))
        XCTAssertFalse(final.contains("scratch.log"))
        XCTAssertTrue(practices[2].simulatedOutput(for: "rm -- scratch.log").contains("$ rm -- scratch.log"))
    }
}


extension CurriculumDataTests {
    @MainActor
    func testPermissionReasoningSeparatesBitsFromActualAccess() throws {
        let lesson = try XCTUnwrap(comprehensiveAllCourses.flatMap(\.chapters).flatMap(\.lessons)
            .first { $0.title == "chmod 実践シナリオ" })
        guard case .scenario(let scenario) = lesson.content else { return XCTFail("Expected permission scenario") }
        let publish = try XCTUnwrap(scenario.steps[0].reasoningQuestion)
        let shared = try XCTUnwrap(scenario.steps[2].reasoningQuestion)
        XCTAssertNil(scenario.steps[1].reasoningQuestion)
        XCTAssertNil(PermissionPractice(filename: "audit.sh").reasoningQuestion)
        XCTAssertTrue(publish.prompt.contains("-rwxr-xr-x"))
        XCTAssertEqual(publish.correctIndex, 1)
        XCTAssertTrue(publish.choices[0].feedback.contains("x は実行、w は書き込み"))
        XCTAssertTrue(publish.choices[2].feedback.contains("左の rwx は所有者"))
        XCTAssertTrue(publish.choices[1].feedback.contains("親ディレクトリ"))
        XCTAssertTrue(shared.prompt.contains("-rw-rw----"))
        XCTAssertEqual(shared.correctIndex, 2)
        XCTAssertTrue(shared.choices[0].feedback.contains("チーム外"))
        XCTAssertTrue(shared.choices[1].feedback.contains("所属"))
        XCTAssertTrue(shared.choices[2].feedback.contains("id"))
        XCTAssertTrue(shared.choices[2].feedback.contains("ACL"))
        for question in [publish, shared] {
            var progress = ScenarioReasoningProgress()
            XCTAssertFalse(progress.canAdvance(for: question))
            XCTAssertNil(progress.feedback(for: question))
            for wrong in question.choices.indices where wrong != question.correctIndex {
                progress.select(wrong, for: question)
                XCTAssertNil(progress.feedback(for: question))
                progress.reveal(for: question)
                XCTAssertEqual(progress.feedback(for: question), question.choices[wrong].feedback)
                XCTAssertFalse(progress.canAdvance(for: question))
                progress.retry()
            }
            progress.select(question.correctIndex, for: question)
            XCTAssertFalse(progress.canAdvance(for: question))
            progress.reveal(for: question)
            XCTAssertTrue(progress.canAdvance(for: question))
        }
    }

    func testPermissionTransferRequiresDifferentModesForDifferentWork() throws {
        let lessons = comprehensiveAllCourses.flatMap(\.chapters).flatMap(\.lessons)
        let lesson = try XCTUnwrap(lessons.first { $0.title == "chmod 実践シナリオ" })
        guard case .scenario(let scenario) = lesson.content else { return XCTFail("Expected permission scenario") }
        XCTAssertEqual(lesson.id, Lesson.stableID(for: lesson.title))
        XCTAssertEqual(scenario.steps.count, 3)
        let guide = LessonDialogue.turns(for: lesson)
        XCTAssertEqual(guide.count, 2) // Existing general scenario + one chmod guide.
        let practices = try scenario.steps.map { try XCTUnwrap($0.typedPractice) }
        let expected = ["chmod 755 publish.sh", "chmod 400 access-note.txt", "chmod 660 review-notes.txt"]
        let symbolic = ["chmod u=rwx,g=rx,o=rx publish.sh", "chmod u=r,g=,o= access-note.txt", "chmod u=rw,g=rw,o= review-notes.txt"]
        let before = ["-rw-r--r--", "-rw-r-----", "-rw-r--r--"]
        let after = ["-rwxr-xr-x", "-r--------", "-rw-rw----"]
        for (index, step) in scenario.steps.enumerated() {
            let practice = practices[index]
            XCTAssertTrue(step.options.isEmpty)
            XCTAssertEqual(practice.command, expected[index])
            XCTAssertEqual(step.answer, expected[index])
            XCTAssertNil(practice.errorMessage(for: expected[index]))
            XCTAssertNil(practice.errorMessage(for: symbolic[index]))
            XCTAssertNotNil(practice.errorMessage(for: expected[index] + "; ls"))
            XCTAssertNotNil(practice.errorMessage(for: expected[(index + 1) % expected.count]))
            XCTAssertTrue(practice.simulatedOutput.contains(before[index] + " 1 learner qa 128"))
            XCTAssertTrue(practice.simulatedOutput.contains(after[index] + " 1 learner qa 128"))
            XCTAssertTrue(practice.simulatedOutput.contains("所有者・内容は変更していません"))
            XCTAssertFalse(guide.contains { $0.example?.contains(step.answer) == true })
        }
        XCTAssertTrue(try XCTUnwrap(practices[0].errorMessage(for: "chmod 777 publish.sh")).contains("rwxrwxrwx"))
        let privateError = try XCTUnwrap(practices[1].errorMessage(for: "chmod 644 access-note.txt"))
        XCTAssertTrue(privateError.contains("rw-r--r--"))
        XCTAssertTrue(privateError.contains("所有者が r--"))
        XCTAssertTrue(privateError.contains("その他が ---"))
        let sharedError = try XCTUnwrap(practices[2].errorMessage(for: "chmod 770 review-notes.txt"))
        XCTAssertTrue(sharedError.contains("rwxrwx---"))
        XCTAssertTrue(sharedError.contains("グループが rw-"))
        XCTAssertTrue(try XCTUnwrap(practices[2].errorMessage(for: "umask 007")).contains("新規作成"))
    }
}


extension CurriculumDataTests {
    @MainActor
    func testScriptLifecycleDistinguishesEmptyFileSavedContentsPermissionAndDirectRun() throws {
        let lessons = comprehensiveAllCourses.flatMap(\.chapters).flatMap(\.lessons)
        let lesson = try XCTUnwrap(lessons.first { $0.title == "スクリプト作成の実践" })
        guard case .scenario(let scenario) = lesson.content else { return XCTFail("Expected script scenario") }
        XCTAssertEqual(lesson.id, Lesson.stableID(for: lesson.title))
        XCTAssertEqual(scenario.steps.count, 3)
        let guide = LessonDialogue.turns(for: lesson)
        XCTAssertEqual(guide.count, 4) // Existing scenario + touch, chmod, ./script.
        let practices = try scenario.steps.map { try XCTUnwrap($0.typedPractice) }
        let expected = ["touch report.sh", "chmod u+x report.sh", "./report.sh"]
        for (index, step) in scenario.steps.enumerated() {
            let practice = practices[index]
            XCTAssertTrue(step.options.isEmpty)
            XCTAssertEqual(practice.command, expected[index])
            XCTAssertEqual(step.answer, expected[index])
            XCTAssertNil(practice.errorMessage(for: expected[index]))
            XCTAssertNotNil(practice.errorMessage(for: expected[index] + "; ls"))
            XCTAssertFalse(guide.contains { $0.example?.contains(step.answer) == true })
        }

        XCTAssertNotNil(practices[0].errorMessage(for: "touch"))
        XCTAssertNotNil(practices[0].errorMessage(for: "touch other.sh"))
        XCTAssertTrue(practices[0].simulatedOutput.contains("0 report.sh"))
        XCTAssertTrue(practices[0].simulatedOutput.contains("まだ処理内容はありません"))
        XCTAssertFalse(practices[0].simulatedOutput.contains("Review ready"))

        XCTAssertNil(practices[1].errorMessage(for: "chmod 700 report.sh"))
        XCTAssertNil(practices[1].errorMessage(for: "chmod u=rwx,g=,o= report.sh"))
        XCTAssertTrue(try XCTUnwrap(practices[1].errorMessage(for: "chmod +x report.sh")).contains("所有者 u"))
        XCTAssertTrue(try XCTUnwrap(practices[1].errorMessage(for: "chmod 777 report.sh")).contains("rwxrwxrwx"))
        XCTAssertTrue(practices[1].simulatedOutput.contains("教材の2行を保存済み"))
        XCTAssertTrue(practices[1].simulatedOutput.contains("#!/bin/bash\necho 'Review ready'"))
        XCTAssertTrue(practices[1].simulatedOutput.contains("-rw-------"))
        XCTAssertTrue(practices[1].simulatedOutput.contains("-rwx------"))
        XCTAssertTrue(practices[1].simulatedOutput(for: "chmod 700 report.sh").contains("$ chmod 700 report.sh"))

        XCTAssertTrue(try XCTUnwrap(practices[2].errorMessage(for: "bash report.sh")).contains("方法もあります"))
        XCTAssertTrue(try XCTUnwrap(practices[2].errorMessage(for: "report.sh")).contains("PATH"))
        XCTAssertNotNil(practices[2].errorMessage(for: "./other.sh"))
        XCTAssertTrue(practices[2].simulatedOutput.contains("$ ./report.sh\nReview ready"))
        XCTAssertTrue(practices[2].simulatedOutput.contains("$ echo $?\n0"))
        XCTAssertTrue(practices[2].simulatedOutput.contains("実際のシェルは起動していません"))
    }
}


extension CurriculumDataTests {
    @MainActor
    func testNetworkTransferSeparatesAuthorizedLoginBodyAndNestedJSONValue() throws {
        let lessons = comprehensiveAllCourses.flatMap(\.chapters).flatMap(\.lessons)
        let lesson = try XCTUnwrap(lessons.first { $0.title == "ネットワークコマンド実践" })
        guard case .scenario(let scenario) = lesson.content else { return XCTFail("Expected remote inspection scenario") }
        XCTAssertEqual(lesson.id, Lesson.stableID(for: lesson.title))
        XCTAssertEqual(scenario.steps.count, 3)
        let guide = LessonDialogue.turns(for: lesson)
        XCTAssertEqual(guide.count, 4)
        let practices = try scenario.steps.map { try XCTUnwrap($0.typedPractice) }
        for (step, practice) in zip(scenario.steps, practices) {
            XCTAssertTrue(step.options.isEmpty)
            XCTAssertEqual(step.answer, practice.command)
            XCTAssertNil(practice.errorMessage(for: practice.command))
            XCTAssertNotNil(practice.errorMessage(for: practice.command + "; ls"))
            XCTAssertFalse(guide.contains { $0.example?.contains(practice.command) == true })
        }

        XCTAssertNil(practices[0].errorMessage(for: "ssh -l analyst review.example.test"))
        XCTAssertTrue(try XCTUnwrap(practices[0].errorMessage(for: "ssh root@review.example.test")).contains("認可"))
        XCTAssertTrue(try XCTUnwrap(practices[0].errorMessage(for: "ssh -o StrictHostKeyChecking=no analyst@review.example.test")).contains("検証"))
        XCTAssertTrue(practices[0].simulatedOutput.contains("登録済みホスト鍵と一致"))
        XCTAssertTrue(practices[0].simulatedOutput.contains("認証情報は入力していません"))

        XCTAssertNil(practices[1].errorMessage(for: "curl https://api.example.test/review"))
        XCTAssertTrue(try XCTUnwrap(practices[1].errorMessage(for: "curl -i https://api.example.test/review")).contains("本文だけ"))
        XCTAssertTrue(try XCTUnwrap(practices[1].errorMessage(for: "curl -I https://api.example.test/review")).contains("HEAD"))
        XCTAssertTrue(try XCTUnwrap(practices[1].errorMessage(for: "curl -X POST https://api.example.test/review")).contains("更新"))
        let json = try XCTUnwrap(practices[1].simulatedOutput.split(separator: "\n").first { $0.hasPrefix("{") })
        let decoded = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any])
        let summary = try XCTUnwrap(decoded["summary"] as? [String: Int])
        let failed = try XCTUnwrap(summary["failed"])

        XCTAssertNil(practices[2].errorMessage(for: "curl https://api.example.test/review|jq -r .summary.failed"))
        XCTAssertTrue(try XCTUnwrap(practices[2].errorMessage(for: "curl -sS https://api.example.test/review | jq '.failed'")).contains("最上位"))
        XCTAssertTrue(try XCTUnwrap(practices[2].errorMessage(for: "curl -sS https://api.example.test/review | jq '.summary.completed'")).contains("完了数"))
        XCTAssertTrue(try XCTUnwrap(practices[2].errorMessage(for: "curl -sS https://api.example.test/review | grep failed")).contains("構造"))
        XCTAssertTrue(try XCTUnwrap(practices[2].errorMessage(for: "curl -i https://api.example.test/review | jq '.summary.failed'")).contains("本文だけ"))
        XCTAssertTrue(practices[2].simulatedOutput.contains("\n" + String(failed) + "\n"))
        XCTAssertTrue(practices[2].simulatedOutput(for: "curl https://api.example.test/review|jq -r .summary.failed").contains("$ curl https://api.example.test/review|jq -r .summary.failed"))
        let quiz = try XCTUnwrap(lessons.first { $0.title == "ネットワーク・セキュリティクイズ" })
        guard case .quiz(let content) = quiz.content else { return XCTFail("Expected network quiz") }
        let hostKey = try XCTUnwrap(content.questions.first { $0.question.contains("Host key verification failed") })
        XCTAssertTrue(hostKey.explanation.contains("信頼できる別経路"))
        XCTAssertTrue(hostKey.explanation.contains("確認できた場合だけ"))
    }
}


extension CurriculumDataTests {
    @MainActor
    func testStorageTriageDistinguishesFilesystemDirectoryAndOldLogCandidates() throws {
        let lessons = comprehensiveAllCourses.flatMap(\.chapters).flatMap(\.lessons)
        let lesson = try XCTUnwrap(lessons.first { $0.title == "ディスク容量の管理" })
        guard case .scenario(let scenario) = lesson.content else { return XCTFail("Expected storage scenario") }
        XCTAssertEqual(lesson.id, Lesson.stableID(for: lesson.title))
        XCTAssertEqual(scenario.steps.count, 3)
        let guide = LessonDialogue.turns(for: lesson)
        XCTAssertEqual(guide.count, 4)
        let practices = try scenario.steps.map { try XCTUnwrap($0.typedPractice) }
        for (step, practice) in zip(scenario.steps, practices) {
            XCTAssertTrue(step.options.isEmpty)
            XCTAssertEqual(step.answer, practice.command)
            XCTAssertNil(practice.errorMessage(for: practice.command))
            XCTAssertNotNil(practice.errorMessage(for: practice.command + "; ls"))
            XCTAssertFalse(guide.contains { $0.example?.contains(practice.command) == true })
        }
        XCTAssertNil(practices[0].errorMessage(for: "df --human-readable /home/learner"))
        XCTAssertTrue(try XCTUnwrap(practices[0].errorMessage(for: "du -sh /home/learner")).contains("全体"))
        XCTAssertTrue(try XCTUnwrap(practices[0].errorMessage(for: "df -h")).contains("問題のある"))
        XCTAssertTrue(practices[0].simulatedOutput.contains("100G 92G 8G 92% /home"))

        XCTAssertNil(practices[1].errorMessage(for: "du -s -h downloads projects archive"))
        XCTAssertTrue(try XCTUnwrap(practices[1].errorMessage(for: "df -h")).contains("フォルダごと"))
        XCTAssertTrue(try XCTUnwrap(practices[1].errorMessage(for: "du -sh *")).contains("ワイルドカード"))
        XCTAssertTrue(practices[1].simulatedOutput.contains("35G\tarchive"))
        XCTAssertTrue(practices[1].simulatedOutput.contains("archive が最大"))

        XCTAssertNil(practices[2].errorMessage(for: "find archive -mtime +30 -name '*.log' -type f -print"))
        XCTAssertTrue(try XCTUnwrap(practices[2].errorMessage(for: "find archive -type f -name *.log -mtime +30")).contains("引用符"))
        XCTAssertTrue(try XCTUnwrap(practices[2].errorMessage(for: "find archive -type f -name '*.log' -mtime 30")).contains("31日以上"))
        XCTAssertTrue(try XCTUnwrap(practices[2].errorMessage(for: "find archive -type d -name '*.log' -mtime +30")).contains("通常ファイル"))
        XCTAssertTrue(try XCTUnwrap(practices[2].errorMessage(for: "find archive -type f -name '*.log' -mtime +30 -delete")).contains("削除"))
        XCTAssertTrue(practices[2].simulatedOutput.contains("archive/old/review.log"))
        XCTAssertTrue(practices[2].simulatedOutput.contains("archive/session.log"))
        for absent in ["archive/current.log", "archive/boundary.log", "archive/README.txt", "archive/folder.log"] {
            XCTAssertFalse(practices[2].simulatedOutput.contains(absent), absent)
        }
        XCTAssertTrue(practices[2].simulatedOutput.contains("2 件"))
        XCTAssertTrue(practices[2].simulatedOutput.contains("削除はしていません"))

        let quiz = try XCTUnwrap(lessons.first { $0.title == "ストレージ・ログ管理の深掘りテスト" })
        guard case .quiz(let content) = quiz.content else { return XCTFail("Expected storage quiz") }
        let vacuum = try XCTUnwrap(content.questions.first { $0.choices.first?.contains("--vacuum-size") == true })
        XCTAssertTrue(vacuum.explanation.contains("圧縮する操作ではなく"))
        XCTAssertTrue(vacuum.explanation.contains("アクティブなジャーナルは対象外"))
        XCTAssertTrue(vacuum.question.contains("許可"))
    }
}


extension CurriculumDataTests {
    @MainActor
    func testStorageResultReasoningIsRevealedOnlyAfterChoiceAndRequiresCorrectJudgment() throws {
        let lesson = try XCTUnwrap(comprehensiveAllCourses.flatMap(\.chapters).flatMap(\.lessons).first { $0.title == "ディスク容量の管理" })
        guard case .scenario(let scenario) = lesson.content else { return XCTFail("Expected storage scenario") }
        XCTAssertTrue(scenario.setup.contains("10 GiB"))
        XCTAssertEqual(scenario.steps.count, 3)
        let first = try XCTUnwrap(scenario.steps[0].reasoningQuestion)
        XCTAssertNil(scenario.steps[1].reasoningQuestion)
        let final = try XCTUnwrap(scenario.steps[2].reasoningQuestion)
        XCTAssertEqual(first.choices.count, 3)
        XCTAssertEqual(final.choices.count, 3)
        XCTAssertTrue(first.prompt.contains("10 GiB"))
        XCTAssertTrue(first.choices[first.correctIndex].feedback.contains("10 GiB − 空き 8 GiB = 2 GiB"))
        XCTAssertTrue(first.choices[0].feedback.contains("使用率だけでは"))
        XCTAssertTrue(final.prompt.contains("2件"))
        XCTAssertTrue(final.choices[0].feedback.contains("ディレクトリ全体"))
        XCTAssertTrue(final.choices[1].feedback.contains("削除の許可"))
        XCTAssertTrue(final.choices[final.correctIndex].feedback.contains("容量も保持方針も不明"))
        XCTAssertTrue(final.choices[final.correctIndex].feedback.contains("証拠と許可"))
        // The terminal supplies the observations; the reasoning explanation
        // must not be pre-disclosed in the simulated command result.
        XCTAssertFalse(scenario.steps[0].simulatedOutput.contains("2 GiB の不足"))
        XCTAssertFalse(scenario.steps[2].simulatedOutput.contains("容量も保持方針も不明"))

        for question in [first, final] {
            var progress = ScenarioReasoningProgress()
            XCTAssertFalse(progress.canAdvance(for: question))
            XCTAssertNil(progress.feedback(for: question))
            progress.reveal(for: question)
            XCTAssertFalse(progress.revealed)
            progress.select(-1, for: question)
            XCTAssertNil(progress.selectedIndex)
            let wrong = (question.correctIndex + 1) % question.choices.count
            progress.select(wrong, for: question)
            XCTAssertNil(progress.feedback(for: question))
            XCTAssertFalse(progress.canAdvance(for: question))
            progress.reveal(for: question)
            XCTAssertEqual(progress.feedback(for: question), question.choices[wrong].feedback)
            XCTAssertFalse(progress.canAdvance(for: question))
            progress.select(question.correctIndex, for: question)
            XCTAssertEqual(progress.selectedIndex, wrong, "Revealed answer cannot be changed without reconsidering")
            progress.retry()
            XCTAssertNil(progress.feedback(for: question))
            progress.select(question.correctIndex, for: question)
            XCTAssertFalse(progress.canAdvance(for: question), "Correct choice still needs explanation reveal")
            progress.reveal(for: question)
            XCTAssertTrue(progress.canAdvance(for: question))
            XCTAssertEqual(progress.feedback(for: question), question.choices[question.correctIndex].feedback)
        }
        XCTAssertTrue(ScenarioReasoningProgress().canAdvance(for: nil), "Other scenario stages remain unchanged")
    }
}


extension CurriculumDataTests {
    @MainActor
    func testInstructorExamplesCoverAllCommandsAndRealPracticeFixtures() throws {
        let keys = ["pwd", "ls", "cd", "cp", "mv", "rm", "mkdir", "touch", "cat", "grep", "sed", "wc", "chmod", "bash", "./script", "ssh", "curl", "jq", "df", "du", "ps", "pgrep", "kill", "find", "journalctl", "id", "ip", "ping", "apt", "traceroute", "netstat", "useradd", "usermod", "passwd", "systemctl"]
        XCTAssertEqual(keys.count, 35)
        for key in keys {
            let example = try XCTUnwrap(TeachingCurriculum.workedExample(for: key), key)
            XCTAssertFalse(example.explanation.isEmpty, key)
            XCTAssertFalse(example.before.isEmpty, key)
            XCTAssertFalse(example.command.isEmpty, key)
            XCTAssertFalse(example.after.isEmpty, key)
            XCTAssertFalse(example.interpretation.isEmpty, key)
        }
        let all = comprehensiveAllCourses.flatMap(\.chapters).flatMap(\.lessons)
        var standalone = 0
        var typedStages = 0
        var scenarioCount = 0
        for lesson in all {
            switch lesson.content {
            case .quest(let quest):
                if let practice = quest.typedPractice {
                    standalone += 1
                    let worked = try XCTUnwrap(TeachingCurriculum.practiceWorkedExample(for: practice), lesson.title)
                    if !["pwd", "id"].contains(practice.command) {
                        XCTAssertFalse(worked.command.components(separatedBy: "\n").contains(practice.command), lesson.title)
                    }
                } else {
                    XCTAssertGreaterThan(quest.answer.split(separator: " ").count, 1, lesson.title)
                    XCTAssertTrue(quest.options.contains { $0.command == quest.answer }, lesson.title)
                }
            case .scenario(let scenario):
                scenarioCount += 1
                XCTAssertNotNil(TeachingCurriculum.scenarioOverview(for: lesson), lesson.title)
                for step in scenario.steps {
                    if let practice = step.typedPractice {
                        typedStages += 1
                        XCTAssertNotNil(TeachingCurriculum.practiceWorkedExample(for: practice), step.prompt)
                    } else {
                        XCTAssertGreaterThan(step.answer.split(separator: " ").count, 1, step.prompt)
                        XCTAssertTrue(step.options.contains { $0.command == step.answer }, step.prompt)
                        let key = step.answer.split(separator: " ").first.map(String.init) ?? ""
                        XCTAssertNotNil(TeachingCurriculum.workedExample(for: key), step.prompt)
                    }
                }
            default: break
            }
            for turn in LessonDialogue.turns(for: lesson) where !turn.choices.isEmpty {
                XCTAssertNotNil(turn.workedExample, lesson.title)
            }
        }
        XCTAssertEqual(standalone, 12)
        XCTAssertEqual(typedStages, 18)
        XCTAssertEqual(scenarioCount, 12)
    }
}
