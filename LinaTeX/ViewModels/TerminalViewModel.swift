import SwiftUI
import Combine
import UIKit

// MARK: - Navigation States

enum AppScreen: Hashable {
    case home
    case commandDictionary
    case courseDetail(Course)
    case chapter(Chapter, Course)
    case lesson(Lesson, Course)
}

enum LessonState {
    case waiting
    case correct
    case wrong
    case completed
}

// MARK: - App ViewModel

class AppViewModel: ObservableObject {
    private let store: ProgressStore

    @Published var navigationPath: [AppScreen] = [] {
        didSet {
            // NavigationStack can mutate the path directly (including back/swipe).
            // Invalidate pending command callbacks and partial work on route changes.
            if oldValue.last != navigationPath.last { resetLesson() }
        }
    }

    // Dictionary search query (for error context)
    @Published var dictionarySearchQuery: String = ""
    @Published var completedLessons: Set<UUID> = []
    /// Older app versions generated random IDs each launch. The original entries
    /// remain in storage, but cannot truthfully be assigned to a current lesson.
    @Published private(set) var legacyCompletionCount = 0
    @Published var totalXP: Int = 0
    @Published var streak: Int = 0
    @Published var totalLessonAttempts: Int = 0
    @Published var correctAnswers: Int = 0
    @Published private(set) var reasoningEvidence: [String: ReasoningEvidence] = [:]
    @Published var unlockedAchievements: Set<String> = []
    @Published var learningProfile: LearningProfile?
    @Published var personalizedRecommendation: PersonalizedRecommendation?

    // Today's learning stats
    @Published var todayLessonsCompleted: Int = 0
    @Published var todayEstimatedMinutes: Int = 0
    @Published var lastResetDate: Date = Date()

    // Lesson state
    @Published var currentLessonState: LessonState = .waiting
    @Published var userInput: String = ""
    @Published var terminalOutput: String = ""
    @Published var isTyping: Bool = false
    @Published var isExecuting: Bool = false
    @Published var isReviewMode: Bool = false
    private var typingSessionID = UUID()
    private var scenarioStepsAdvanced = 0
    private var isNavigationLocked = false

    @Published var isDarkMode: Bool = false

    var courses: [Course] { comprehensiveAllCourses }

    /// Legacy completion counters, not a measurement of answer accuracy.
    /// Retained for compatibility with old records/tests; never shown as mastery.
    var successRate: Double {
        totalLessonAttempts > 0 ? Double(correctAnswers) / Double(totalLessonAttempts) * 100 : 0
    }

    private var curriculumLessons: [Lesson] { courses.flatMap(\.chapters).flatMap(\.lessons) }

    /// A checkpoint revision is derived from bundled curriculum data only.
    /// Changes to a question, answer, or fixture produce a new measurement key;
    /// older raw evidence stays stored but cannot inflate current statistics.
    private func reasoningCheckpointID(lesson: Lesson, stepIndex: Int, step: ScenarioStep, question: ScenarioReasoningQuestion) -> String {
        let bundled = ["reasoning.v1", lesson.id.uuidString, String(stepIndex), step.answer,
                       step.simulatedOutput, question.prompt, String(question.correctIndex)] + question.choices.map(\.text)
        let key = bundled.map { "\($0.utf8.count):\($0)" }.joined()
        return Lesson.stableID(for: key).uuidString
    }

    var reasoningEvidenceSummary: ReasoningEvidenceSummary {
        var eligible = 0, firstCorrect = 0, initialIncorrect = 0, laterCorrect = 0
        var unresolvedLessons = [String]()
        for lesson in curriculumLessons {
            guard case .scenario(let scenario) = lesson.content else { continue }
            var hasUnresolved = false
            for (index, step) in scenario.steps.enumerated() {
                guard let question = step.reasoningQuestion else { continue }
                eligible += 1
                let id = reasoningCheckpointID(lesson: lesson, stepIndex: index, step: step, question: question)
                switch reasoningEvidence[id] {
                case .firstCorrect?: firstCorrect += 1
                case .firstIncorrect?: initialIncorrect += 1; hasUnresolved = true
                case .laterCorrect?: initialIncorrect += 1; laterCorrect += 1
                case nil: break
                }
            }
            if hasUnresolved { unresolvedLessons.append(lesson.title) }
        }
        return ReasoningEvidenceSummary(eligible: eligible, firstCorrect: firstCorrect,
                                        initialIncorrect: initialIncorrect, laterCorrect: laterCorrect,
                                        unresolvedLessons: unresolvedLessons)
    }

    /// Record only an actual revealed response to the current scenario step.
    /// Selection alone, an off-route event, or an unrevealed response is not evidence.
    func recordScenarioReasoningReveal(lesson: Lesson, in course: Course, stepIndex: Int,
                                       progress: ScenarioReasoningProgress) {
        guard navigationPath.last == .lesson(lesson, course),
              currentLessonState == .correct, scenarioStepsAdvanced == stepIndex,
              case .scenario(let scenario) = lesson.content, scenario.steps.indices.contains(stepIndex),
              let question = scenario.steps[stepIndex].reasoningQuestion,
              progress.revealed, let choice = progress.selectedIndex,
              question.choices.indices.contains(choice), question.choices.indices.contains(question.correctIndex) else { return }
        let step = scenario.steps[stepIndex]
        let id = reasoningCheckpointID(lesson: lesson, stepIndex: stepIndex, step: step, question: question)
        reasoningEvidence = store.recordReasoningReveal(checkpointID: id, correct: choice == question.correctIndex)
    }

    var estimatedLearningTime: Int {
        curriculumLessons.filter { completedLessons.contains($0.id) }
            .reduce(0) { $0 + $1.estimatedMinutes }
    }

    // MARK: - Init

    init(store: ProgressStore = .shared) {
        self.store = store
        let known = Set(curriculumLessons.map(\.id))
        let storedIDs = Set(store.completedLessonIDs.compactMap { UUID(uuidString: $0) })
        completedLessons = storedIDs.intersection(known)
        legacyCompletionCount = store.completedLessonIDs.count - completedLessons.count
        // Do not overwrite completedLessonIDs here. Keep all legacy history,
        // accumulated XP, streak and earned achievements intact.
        totalXP = store.totalXP
        streak = store.streak
        totalLessonAttempts = store.totalLessonAttempts
        correctAnswers = store.correctAnswers
        reasoningEvidence = store.reasoningEvidence
        unlockedAchievements = store.unlockedAchievementIDs
        checkStreakOnLaunch()
    }

    // Reset streak if the user skipped more than one day since last study.
    private func checkStreakOnLaunch() {
        guard let lastDate = store.lastStudyDate else { return }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let last  = calendar.startOfDay(for: lastDate)
        let daysDiff = calendar.dateComponents([.day], from: last, to: today).day ?? 0
        if daysDiff > 1 {
            streak = 0
            store.streak = 0
        }
    }

    // MARK: - Navigation

    func navigateToCourse(_ course: Course) {
        guard lockNavigation() else { return }
        navigationPath.append(.courseDetail(course))
    }

    func navigateToCommandDictionary(searchQuery: String = "") {
        guard lockNavigation() else { return }
        dictionarySearchQuery = searchQuery
        navigationPath.append(.commandDictionary)
    }

    func navigateToLesson(_ lesson: Lesson, in course: Course) {
        guard lockNavigation() else { return }
        navigationPath.append(.lesson(lesson, course))
    }

    func navigateToChapter(_ chapter: Chapter, in course: Course) {
        guard lockNavigation() else { return }
        navigationPath.append(.chapter(chapter, course))
    }

    func goBack() {
        guard lockNavigation() else { return }
        if !navigationPath.isEmpty { navigationPath.removeLast() }
    }

    private func lockNavigation(duration: Double = 0.35) -> Bool {
        guard !isNavigationLocked else { return false }
        isNavigationLocked = true
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) { self.isNavigationLocked = false }
        return true
    }

    // MARK: - Lesson Logic

    func selectCommand(_ option: CommandOption) {
        selectCommandText(option.command)
    }

    func selectCommandText(_ command: String) {
        guard currentLessonState == .waiting, !isTyping, !isExecuting, !command.isEmpty else { return }
        let sessionID = UUID()
        typingSessionID = sessionID
        isTyping = true
        userInput = ""

        for (i, char) in command.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.06) {
                guard self.typingSessionID == sessionID else { return }
                self.userInput.append(char)
                if i == command.count - 1 { self.isTyping = false }
            }
        }
    }

    func executeQuest(_ quest: QuestLesson) {
        executeQuest(quest, enteredCommand: userInput)
    }

    func executeQuest(_ quest: QuestLesson, enteredCommand: String) {
        guard !enteredCommand.isEmpty, !isTyping, !isExecuting, currentLessonState == .waiting else { return }

        isExecuting = true
        let sessionID = typingSessionID
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            guard self.typingSessionID == sessionID else { return }
            let trimmed = normalizedCommandLine(enteredCommand)
            let practiceError = quest.typedPractice?.errorMessage(for: trimmed)
            let correct = quest.typedPractice != nil
                ? practiceError == nil
                : trimmed == normalizedCommandLine(quest.answer)
            if correct {
                self.currentLessonState = .correct
                self.terminalOutput = quest.typedPractice?.simulatedOutput(for: trimmed) ?? quest.simulatedOutput
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            } else {
                self.currentLessonState = .wrong
                let hint = practiceError.map { "❌ " + $0 } ?? self.generateHint(for: trimmed, expectedAnswer: quest.answer)
                self.terminalOutput = hint
                UINotificationFeedbackGenerator().notificationOccurred(.error)
            }
            self.isExecuting = false
        }
    }

    /// Leaving any exercise cancels typing, delayed results, and unconfirmed work.
    func cancelPracticeExecution() {
        resetLesson()
    }

    func executeScenarioStep(_ step: ScenarioStep) {
        executeScenarioStep(step, enteredCommand: userInput)
    }

    func executeScenarioStep(_ step: ScenarioStep, enteredCommand: String) {
        guard !enteredCommand.isEmpty, !isTyping, !isExecuting, currentLessonState == .waiting else { return }

        isExecuting = true
        let sessionID = typingSessionID
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            guard self.typingSessionID == sessionID else { return }
            let trimmed = normalizedCommandLine(enteredCommand)
            let practiceError = step.typedPractice?.errorMessage(for: trimmed)
            let correct = step.typedPractice != nil
                ? practiceError == nil
                : trimmed == normalizedCommandLine(step.answer)
            if correct {
                self.currentLessonState = .correct
                self.terminalOutput = step.typedPractice?.simulatedOutput(for: trimmed) ?? step.simulatedOutput
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            } else {
                self.currentLessonState = .wrong
                let hint = practiceError.map { "❌ " + $0 } ?? self.generateHint(for: trimmed, expectedAnswer: step.answer)
                self.terminalOutput = hint
                UINotificationFeedbackGenerator().notificationOccurred(.error)
            }
            self.isExecuting = false
        }
    }

    private func generateHint(for userAnswer: String, expectedAnswer: String) -> String {
        let userParts = userAnswer.split(separator: " ", maxSplits: 1).map(String.init)
        let expectedParts = expectedAnswer.split(separator: " ", maxSplits: 1).map(String.init)

        if userParts.isEmpty {
            return "コマンドを入力してください。例: \(expectedParts.first ?? "ls")"
        }

        if userParts[0] != expectedParts[0] {
            let expectedCommand = expectedParts[0]
            let userCommand = userParts[0]
            let definition = getCommandDefinition(expectedCommand)
            return "❌ コマンドが違います\n期待: \(expectedCommand)\n入力: \(userCommand)\n\n📚 \(expectedCommand)とは：\n\(definition)"
        }

        if userParts.count < expectedParts.count {
            let expectedArgs = expectedParts.count > 1 ? expectedParts[1] : "ファイル名やオプション"
            return "❌ コマンドが不完全です\nこのコマンドには引数が必要です。\n例: \(expectedAnswer)"
        }

        if userParts.count > expectedParts.count {
            return "❌ 引数が多すぎる可能性があります\n期待される形式: \(expectedAnswer)"
        }

        return "❌ コマンドの形式が異なります\n期待: \(expectedAnswer)\n入力: \(userAnswer)"
    }

    private func getCommandDefinition(_ command: String) -> String {
        let definitions: [String: String] = [
            "ls": "ファイルやディレクトリを一覧表示する基本コマンド",
            "cd": "ディレクトリ（フォルダ）を移動するコマンド",
            "pwd": "現在のディレクトリパスを表示するコマンド",
            "cat": "ファイルの内容を表示するコマンド",
            "grep": "テキストから特定の文字列を検索するコマンド",
            "chmod": "ファイルのアクセス権限を変更するコマンド",
            "rm": "ファイルやディレクトリを削除するコマンド",
            "cp": "ファイルやディレクトリをコピーするコマンド",
            "mv": "ファイルやディレクトリを移動・名前変更するコマンド",
            "mkdir": "新しいディレクトリを作成するコマンド",
            "touch": "空のファイルを作成するコマンド",
            "find": "ファイルやディレクトリを検索するコマンド",
            "wc": "ファイルの行数、単語数、文字数を数えるコマンド",
            "sort": "テキストを並べ替えるコマンド",
            "uniq": "重複した行を除去するコマンド",
            "sed": "テキストを置換・削除などで編集するコマンド",
            "awk": "テキストを分析・処理するコマンド",
            "tar": "ファイルをアーカイブに圧縮するコマンド",
            "gzip": "ファイルを圧縮するコマンド",
            "curl": "Webからデータを取得するコマンド",
            "ssh": "リモートサーバーに安全に接続するコマンド",
            "scp": "SSH経由でファイルを転送するコマンド",
        ]
        return definitions[command] ?? "このコマンドについては辞典を確認してください"
    }

    /// The same amount is quoted in the UI and committed on first completion.
    /// Existing completed IDs, not the transient review flag, determine eligibility.
    func pendingCompletionXP(for lesson: Lesson, quizBonusXP: Int = 0) -> Int {
        guard !completedLessons.contains(lesson.id) else { return 0 }
        switch lesson.content {
        case .quest: return 150
        case .scenario(let scenario): return 100 + 30 * scenario.steps.count
        case .concept: return 100
        case .quiz: return 100 + max(0, quizBonusXP)
        }
    }

    /// Commit an explicitly confirmed completion while its lesson is still the
    /// active route. There is no animation timer that can later pop another screen.
    /// The quiz completion bonus is part of the same once-per-lesson transaction.
    @discardableResult
    func finishLesson(_ lesson: Lesson, in course: Course, bonusXP: Int = 0) -> Bool {
        guard navigationPath.last == .lesson(lesson, course) else { return false }
        // A guide-tab reset must not permit a stale terminal confirmation.
        // Command success itself is deliberately not a durable reward.
        switch lesson.content {
        case .quest:
            guard currentLessonState == .correct else { return false }
        case .scenario(let scenario):
            guard currentLessonState == .correct, !scenario.steps.isEmpty,
                  scenarioStepsAdvanced == scenario.steps.count - 1 else { return false }
        case .concept, .quiz:
            break // Other completion requirements are gated by their views.
        }
        completeLesson(lesson, reward: pendingCompletionXP(for: lesson, quizBonusXP: bonusXP))

        // Unlike a generic timed goBack(), this pop is scoped to the exact
        // route and occurs synchronously with the completion transaction.
        // Acquire the existing tap lock if it is not already active.
        guard navigationPath.last == .lesson(lesson, course) else { return true }
        _ = lockNavigation()
        navigationPath.removeLast()
        return true
    }

    private func completeLesson(_ lesson: Lesson, reward: Int) {
        guard !completedLessons.contains(lesson.id) else {
            currentLessonState = .completed
            return
        }

        completedLessons.insert(lesson.id)
        store.completedLessonIDs.insert(lesson.id.uuidString)

        addXP(reward)
        updateStreak()
        totalLessonAttempts += 1
        store.totalLessonAttempts = totalLessonAttempts
        correctAnswers += 1
        store.correctAnswers = correctAnswers
        currentLessonState = .completed
        checkAndUnlockAchievements()

        // Update today's learning stats
        resetTodayStatsIfNeeded()
        todayLessonsCompleted += 1
        todayEstimatedMinutes += lesson.estimatedMinutes

        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    private func resetTodayStatsIfNeeded() {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let lastReset = calendar.startOfDay(for: lastResetDate)

        if today > lastReset {
            todayLessonsCompleted = 0
            todayEstimatedMinutes = 0
            lastResetDate = Date()
        }
    }

    // Streak = consecutive calendar days with at least one lesson completed.
    private func updateStreak() {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())

        if let lastDate = store.lastStudyDate {
            let last = calendar.startOfDay(for: lastDate)
            let daysDiff = calendar.dateComponents([.day], from: last, to: today).day ?? 0
            if daysDiff == 0 {
                // Already studied today — streak unchanged
            } else if daysDiff == 1 {
                streak += 1
            } else {
                streak = 1
            }
        } else {
            streak = 1
        }

        store.streak = streak
        store.lastStudyDate = Date()
    }

    func nextStep() {
        guard currentLessonState == .correct else { return }
        scenarioStepsAdvanced += 1
        typingSessionID = UUID()
        isExecuting = false
        isTyping = false
        withAnimation(.easeInOut(duration: 0.3)) {
            currentLessonState = .waiting
            userInput = ""
            terminalOutput = ""
        }
    }

    func retry() {
        typingSessionID = UUID()
        isExecuting = false
        isTyping = false
        withAnimation(.easeInOut(duration: 0.3)) {
            currentLessonState = .waiting
            userInput = ""
            terminalOutput = ""
        }
    }

    func failSelection(_ message: String) {
        withAnimation(.easeInOut(duration: 0.2)) {
            currentLessonState = .wrong
            terminalOutput = message
        }
    }

    func resetLesson() {
        typingSessionID = UUID()
        scenarioStepsAdvanced = 0
        isExecuting = false
        currentLessonState = .waiting
        userInput = ""
        terminalOutput = ""
        isTyping = false
    }

    // MARK: - Progress

    func isLessonCompleted(_ lesson: Lesson) -> Bool {
        completedLessons.contains(lesson.id)
    }

    func progressInCourse(_ course: Course) -> Double {
        let totalLessons = course.totalLessons
        let completedCount = course.chapters.reduce(0) { total, chapter in
            total + chapter.lessons.filter { isLessonCompleted($0) }.count
        }
        return totalLessons > 0 ? Double(completedCount) / Double(totalLessons) : 0
    }

    func totalProgress() -> Double {
        let lessons = curriculumLessons
        let completed = lessons.filter { completedLessons.contains($0.id) }.count
        return lessons.isEmpty ? 0 : Double(completed) / Double(lessons.count)
    }

    func addXP(_ amount: Int) {
        withAnimation(.easeInOut(duration: 0.5)) {
            totalXP += amount
            store.totalXP = totalXP
        }
    }

    // MARK: - Next Uncompleted Lesson (for Continue card on Home)

    /// A first-use alternative, not a change to the curriculum sequence or
    /// the continuing learner's recommended lesson.
    func firstPracticalLesson() -> (lesson: Lesson, course: Course)? {
        guard completedLessons.isEmpty, legacyCompletionCount == 0, totalXP == 0 else { return nil }
        let targetID = Lesson.stableID(for: "pwd - 現在位置クエスト")
        for course in courses {
            if let lesson = course.chapters.flatMap(\.lessons).first(where: { $0.id == targetID }) {
                return (lesson, course)
            }
        }
        return nil
    }

    func nextUncompletedLesson() -> (lesson: Lesson, course: Course)? {
        for course in courses {
            for chapter in course.chapters {
                for lesson in chapter.lessons {
                    if !isLessonCompleted(lesson) { return (lesson, course) }
                }
            }
        }
        return nil
    }

    func randomUncompletedLesson() -> (lesson: Lesson, course: Course)? {
        var allUncompletedLessons: [(lesson: Lesson, course: Course)] = []
        for course in courses {
            for chapter in course.chapters {
                for lesson in chapter.lessons {
                    if !isLessonCompleted(lesson) {
                        allUncompletedLessons.append((lesson, course))
                    }
                }
            }
        }
        return allUncompletedLessons.randomElement()
    }

    // MARK: - Achievements

    func checkAndUnlockAchievements() {
        for achievement in allAchievements {
            guard !unlockedAchievements.contains(achievement.id) else { continue }
            if checkAchievementRequirement(achievement.requirement) {
                unlockedAchievements.insert(achievement.id)
                store.unlockedAchievementIDs.insert(achievement.id)
            }
        }
    }

    private func checkAchievementRequirement(_ requirement: AchievementRequirement) -> Bool {
        switch requirement {
        case .lessonsCompleted(let count):  return completedLessons.count >= count
        case .xpReached(let amount):        return totalXP >= amount
        case .streakDays(let days):         return streak >= days
        case .successRate:                  return false // Completion counts do not measure answer accuracy.
        case .courseCompleted:              return false // TODO: implement per-course check
        case .firstLesson:                  return !completedLessons.isEmpty
        case .allConceptLessons:            return checkAllLessonsOfType(.concept)
        case .allQuestLessons:              return checkAllLessonsOfType(.quest)
        case .allScenarioLessons:           return checkAllLessonsOfType(.scenario)
        }
    }

    private func checkAllLessonsOfType(_ type: LessonType) -> Bool {
        let allLessonsOfType = courses.flatMap { course in
            course.chapters.flatMap { chapter in
                chapter.lessons.filter { lesson in
                    switch (lesson.content, type) {
                    case (.concept, .concept): return true
                    case (.quest, .quest):     return true
                    case (.scenario, .scenario): return true
                    case (.quiz, .quiz):       return true
                    default:                   return false
                    }
                }
            }
        }
        guard !allLessonsOfType.isEmpty else { return false }
        return allLessonsOfType.allSatisfy { completedLessons.contains($0.id) }
    }

    func getUnlockedBadges() -> [Achievement] {
        allAchievements.filter { unlockedAchievements.contains($0.id) }
    }

    // MARK: - Learning Path Management

    func updateLearningProfile() {
        learningProfile = LearningPathAnalyzer.analyzeUserProfile(self)
    }

    func updatePersonalizedRecommendation() {
        personalizedRecommendation = RecommendationEngine.getRecommendation(self)
    }

    func getNextRecommendedLessons(count: Int = 3) -> [Lesson] {
        AdaptivePathGenerator.generateNextLessons(self, count: count)
    }

    func getLearningStyleDescription() -> String {
        guard let profile = learningProfile else { return "未計測" }
        switch profile.learningStyle {
        case .unmeasured:         return "未計測"
        case .conceptPreferred:  return "理論的学習型 - コンセプトから理解するのが得意"
        case .questPreferred:    return "シンプルタスク型 - 単純なコマンド実行で理解"
        case .scenarioPreferred: return "実践シナリオ型 - 複雑なタスク解決が得意"
        case .quizPreferred:     return "知識確認型 - クイズで知識を定着させるタイプ"
        case .balanced:          return "バランス型 - すべての学習形式をバランスよく活用"
        }
    }

    func getWeakAreasString() -> String {
        guard let profile = learningProfile, !profile.weakTopics.isEmpty else {
            return "未計測：分野別の正答記録がありません"
        }
        return profile.weakTopics.joined(separator: ", ")
    }

    func getRecommendedNextSteps() -> String {
        guard let recommendation = personalizedRecommendation else {
            return "レッスンを進めてデータを集めましょう"
        }
        return recommendation.reason
    }
}
