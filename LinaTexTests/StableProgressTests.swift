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

}
