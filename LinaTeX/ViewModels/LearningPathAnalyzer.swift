import Foundation

// MARK: - Learning Profile

enum LearningStyle: Equatable {
    case unmeasured
    case conceptPreferred, questPreferred, scenarioPreferred, quizPreferred, balanced
}

enum LearningPace: Equatable {
    case unmeasured
    case slow, normal, fast
}

struct LearningProfile {
    let learningStyle: LearningStyle
    let pace: LearningPace
    let successRates: [String: Double]
    let weakTopics: [String]
    let strongTopics: [String]
    let conceptsToReview: [String]
    let estimatedCompletionDays: Int?
}

enum LearningPathAnalyzer {
    static func analyzeUserProfile(_ vm: AppViewModel) -> LearningProfile {
        // Current persistence records completions, not per-topic attempts or
        // dated learning events. Completion is not an accuracy measurement.
        // No inferred style, pace, weak areas, or ETA until evidence exists.
        LearningProfile(
            learningStyle: .unmeasured,
            pace: .unmeasured,
            successRates: [:],
            weakTopics: [],
            strongTopics: [],
            conceptsToReview: [],
            estimatedCompletionDays: nil
        )
    }
}

// MARK: - Next lessons

enum AdaptivePathGenerator {
    static func generateNextLessons(_ vm: AppViewModel, count: Int = 3) -> [Lesson] {
        guard count > 0 else { return [] }
        let lessons = vm.courses.flatMap(\.chapters).flatMap(\.lessons)
        return Array(lessons.lazy.filter { !vm.isLessonCompleted($0) }.prefix(count))
    }
}

struct PersonalizedRecommendation {
    let title: String
    let reason: String
    let lessons: [Lesson]
    let priority: Int
}

enum RecommendationEngine {
    static func getRecommendation(_ vm: AppViewModel) -> PersonalizedRecommendation? {
        let lessons = AdaptivePathGenerator.generateNextLessons(vm)
        guard !lessons.isEmpty else { return nil }
        return PersonalizedRecommendation(
            title: "次の学習",
            reason: "未完了のレッスンをコース順に表示しています。",
            lessons: lessons,
            priority: 3
        )
    }
}
