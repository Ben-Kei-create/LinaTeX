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
