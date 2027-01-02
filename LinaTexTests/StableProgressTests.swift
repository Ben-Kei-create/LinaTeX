import Foundation
import XCTest
@testable import LinaTeX

final class StableProgressTests: XCTestCase {
    @MainActor
    func testCurrentCurriculumLessonIDsAreUniqueAndStable() {
        let lessons = comprehensiveAllCourses.flatMap(\.chapters).flatMap(\.lessons)
        XCTAssertFalse(lessons.isEmpty)
        XCTAssertEqual(Set(lessons.map(\.id)).count, lessons.count)
        for lesson in lessons {
            XCTAssertEqual(lesson.id, Lesson.stableID(for: lesson.title))
        }
        XCTAssertEqual(Lesson.stableID(for: "cp"), Lesson.stableID(for: "cp"))
        XCTAssertNotEqual(Lesson.stableID(for: "cp"), Lesson.stableID(for: "mv"))
    }

    @MainActor
    func testReloadRestoresCurrentLessonWithoutDeletingLegacyHistory() throws {
        let suite = "LinaTeX-StableProgressTests-" + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = ProgressStore(defaults: defaults)
        let lesson = try XCTUnwrap(comprehensiveAllCourses.flatMap(\.chapters).flatMap(\.lessons).first)
        let legacy = UUID().uuidString
        store.completedLessonIDs = [lesson.id.uuidString, legacy]
        store.totalXP = 321
        store.streak = 4
        store.lastStudyDate = Date()
        store.unlockedAchievementIDs = ["legacy-achievement"]

        let vm = AppViewModel(store: store)
        XCTAssertTrue(vm.isLessonCompleted(lesson))
        XCTAssertEqual(vm.completedLessons.count, 1)
        XCTAssertEqual(vm.legacyCompletionCount, 1)
        XCTAssertEqual(vm.totalXP, 321)
        XCTAssertEqual(vm.streak, 4)
        XCTAssertTrue(vm.unlockedAchievements.contains("legacy-achievement"))
        XCTAssertEqual(vm.estimatedLearningTime, lesson.estimatedMinutes)
        XCTAssertLessThanOrEqual(vm.totalProgress(), 1)
        XCTAssertEqual(store.completedLessonIDs, [lesson.id.uuidString, legacy])
    }

    @MainActor
    func testStoredGuideStateResumesAndRejectsInvalidChoice() throws {
        let suite = "LinaTeX-GuideProgressTests-" + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = ProgressStore(defaults: defaults)
        let lesson = try XCTUnwrap(basicsCourseLessons.first)
        let turns = LessonDialogue.turns(for: lesson)
        let turn = try XCTUnwrap(turns.first)
        var progress = LessonDialogueProgress()
        progress.selectedChoice = 0
        progress.reveal(turn: turn)
        XCTAssertTrue(progress.isValid(for: turns))
        store.saveGuideProgress(progress, for: lesson.id)
        XCTAssertEqual(store.guideProgress(for: lesson.id), progress)

        progress.index = turns.count + 10
        XCTAssertFalse(progress.isValid(for: turns))
        progress.index = 0
        progress.selectedChoice = 999
        XCTAssertFalse(progress.isValid(for: turns))
        XCTAssertNil(store.guideProgress(for: UUID()))
    }

    @MainActor
    func testLegacyCompletionCountersCannotCreateFakeLearningProfile() throws {
        let suite = "LinaTeX-LearningProfileTests-" + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = ProgressStore(defaults: defaults)
        let lessons = comprehensiveAllCourses.flatMap(\.chapters).flatMap(\.lessons)
        store.completedLessonIDs = Set(lessons.prefix(4).map { $0.id.uuidString })
        store.totalLessonAttempts = 20
        store.correctAnswers = 20
        let vm = AppViewModel(store: store)

        for _ in 0..<5 {
            let profile = LearningPathAnalyzer.analyzeUserProfile(vm)
            XCTAssertEqual(profile.learningStyle, .unmeasured)
            XCTAssertEqual(profile.pace, .unmeasured)
            XCTAssertTrue(profile.successRates.isEmpty)
            XCTAssertTrue(profile.weakTopics.isEmpty)
            XCTAssertTrue(profile.strongTopics.isEmpty)
            XCTAssertTrue(profile.conceptsToReview.isEmpty)
            XCTAssertNil(profile.estimatedCompletionDays)
        }
    }

    @MainActor
    func testRecommendationsAreDeterministicUncompletedLessonsAndStopAtCompletion() throws {
        let suite = "LinaTeX-RecommendationTests-" + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = ProgressStore(defaults: defaults)
        let lessons = comprehensiveAllCourses.flatMap(\.chapters).flatMap(\.lessons)
        XCTAssertGreaterThan(lessons.count, 4)
        store.completedLessonIDs = Set(lessons.prefix(2).map { $0.id.uuidString })
        let vm = AppViewModel(store: store)
        let expectedIDs = Array(lessons.dropFirst(2).prefix(3)).map(\.id)
        XCTAssertEqual(AdaptivePathGenerator.generateNextLessons(vm).map(\.id), expectedIDs)
        XCTAssertEqual(AdaptivePathGenerator.generateNextLessons(vm).map(\.id), expectedIDs)
        XCTAssertTrue(AdaptivePathGenerator.generateNextLessons(vm, count: 0).isEmpty)
        XCTAssertTrue(AdaptivePathGenerator.generateNextLessons(vm, count: -1).isEmpty)
        let recommendation = try XCTUnwrap(RecommendationEngine.getRecommendation(vm))
        XCTAssertEqual(recommendation.lessons.map(\.id), expectedIDs)
        XCTAssertEqual(recommendation.reason, "未完了のレッスンをコース順に表示しています。")

        // Fully completed curriculum is a legitimate empty recommendation.
        vm.completedLessons = Set(lessons.map(\.id))
        XCTAssertNil(RecommendationEngine.getRecommendation(vm))
        XCTAssertTrue(AdaptivePathGenerator.generateNextLessons(vm).isEmpty)
    }

    @MainActor
    func testCourseNextLessonStaysWithinCourseAndDisappearsAtCompletion() throws {
        let course = try XCTUnwrap(comprehensiveAllCourses.first)
        let lessons = course.chapters.flatMap(\.lessons)
        XCTAssertGreaterThan(lessons.count, 2)
        let foreignID = UUID()
        let before = CourseStudyOverview(course: course, completedIDs: [foreignID, lessons[0].id])
        XCTAssertEqual(before.completedCount, 1)
        XCTAssertEqual(before.totalLessons, lessons.count)
        XCTAssertEqual(before.nextLesson?.id, lessons[1].id)

        let allIDs = Set(lessons.map(\.id)).union([foreignID])
        let after = CourseStudyOverview(course: course, completedIDs: allIDs)
        XCTAssertEqual(after.completedCount, lessons.count)
        XCTAssertNil(after.nextLesson)
    }

    func testTerminalPresentationSeparatesOnlyVerifiedFinalFixtureAnnotation() {
        let raw = "user@linux$ ls\nconfig.txt\n[模擬確認] 元と控えの内容は同じです。"
        let verified = TerminalTranscriptPresentation(output: raw, verified: true)
        XCTAssertEqual(verified.transcript, "user@linux$ ls\nconfig.txt")
        XCTAssertEqual(verified.verification, "元と控えの内容は同じです。")
        XCTAssertEqual(verified.transcript + "\n[模擬確認] " + (verified.verification ?? ""), raw)

        let inProgress = TerminalTranscriptPresentation(output: raw, verified: false)
        XCTAssertEqual(inProgress.transcript, raw)
        XCTAssertNil(inProgress.verification)

        // A marker that is not a final annotation cannot hide later output.
        let mixed = raw + "\nmore output"
        let unsplit = TerminalTranscriptPresentation(output: mixed, verified: true)
        XCTAssertEqual(unsplit.transcript, mixed)
        XCTAssertNil(unsplit.verification)
    }

}

extension StableProgressTests {
    /// Quizzes must have actual teaching material rather than a generic
    /// "think about the command" instruction before assessment.
    @MainActor
    func testEveryQuizHasIndependentStudyBriefing() {
        let lessons = comprehensiveAllCourses.flatMap(\.chapters).flatMap(\.lessons)
        let quizzes = lessons.filter { if case .quiz = $0.content { return true }; return false }
        XCTAssertEqual(quizzes.count, 14)
        let materials = quizzes.compactMap { QuizFoundation.material(for: $0) }
        XCTAssertEqual(materials.count, quizzes.count)
        XCTAssertEqual(Set(materials).count, quizzes.count)
        for lesson in quizzes {
            let material = QuizFoundation.material(for: lesson) ?? ""
            XCTAssertGreaterThan(material.count, 150, lesson.title)
            XCTAssertTrue(material.contains("例：") || material.contains("例示"), lesson.title)
            XCTAssertTrue(material.contains("\n\n"), lesson.title)
        }
        for lesson in lessons where !quizzes.contains(lesson) {
            XCTAssertNil(QuizFoundation.material(for: lesson), lesson.title)
        }
    }
}
