import SwiftUI

struct ContentView: View {
    @StateObject private var vm: AppViewModel

    init() {
        let model = AppViewModel()
        #if DEBUG
        // UI tests start on a real curriculum screen with their own defaults suite.
        if ProcessInfo.processInfo.environment["LINATEX_UI_TEST_SUITE"]?.hasPrefix("LinaTeX-UITest-") == true {
            for course in model.courses {
                if let lesson = course.chapters.flatMap(\.lessons).first(where: { $0.title == "cp - ファイル複製クエスト" }) {
                    model.navigationPath = [.courseDetail(course), .lesson(lesson, course)]
                    break
                }
            }
        }
        #endif
        _vm = StateObject(wrappedValue: model)
    }

    var body: some View {
        NavigationStack(path: $vm.navigationPath) {
            HomeView(vm: vm)
                .navigationDestination(for: AppScreen.self) { screen in
                    switch screen {
                    case .commandDictionary:
                        CommandDictionaryView(vm: vm)
                    case .courseDetail(let course):
                        CourseDetailView(course: course, vm: vm)
                    case .chapter(_, let course):
                        CourseDetailView(course: course, vm: vm)
                    case .lesson(let lesson, let course):
                        LessonView(lesson: lesson, course: course, vm: vm)
                    case .home:
                        HomeView(vm: vm)
                    }
                }
        }
        .preferredColorScheme(vm.isDarkMode ? .dark : .light)
        .tint(ModernTheme.primary)
    }
}

// MARK: - Lesson View

struct LessonView: View {
    let lesson: Lesson
    let course: Course
    @ObservedObject var vm: AppViewModel
    @State private var selectedTab: LessonTab = .learning
    @State private var dialogueProgress = LessonDialogueProgress()

    private var canPractice: Bool {
        dialogueProgress.finished || vm.isLessonCompleted(lesson) || vm.isReviewMode
    }

    // Concept-only lessons have no terminal exercise; completion requires the guide.
    private var isConceptOnly: Bool {
        if case .concept = lesson.content { return true }
        return false
    }

    var body: some View {
        ZStack {
            ModernTheme.backgroundGradient.ignoresSafeArea()

            VStack(spacing: 0) {
                // ── Header ──────────────────────────────────────────────────
                HStack {
                    Button(action: { vm.goBack() }) {
                        HStack(spacing: 3) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 14, weight: .semibold))
                            Text("戻る")
                                .font(ModernFont.labelMedium)
                        }
                        .foregroundColor(course.level.modernColor)
                        .frame(minHeight: 44)
                    }
                    Spacer()
                    if vm.isReviewMode {
                        Text("復習モード")
                            .font(ModernFont.labelSmall)
                            .foregroundColor(ModernTheme.secondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(ModernTheme.secondarySoft)
                            .cornerRadius(4)
                    } else {
                        Text(course.title)
                            .font(ModernFont.labelMedium)
                            .foregroundColor(ModernTheme.textPrimary)
                            .lineLimit(1)
                    }
                    Spacer()
                    Color.clear.frame(width: 44, height: 1)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(ModernTheme.bgCard.opacity(0.6))
                .overlay(Rectangle().fill(ModernTheme.border).frame(height: 0.5), alignment: .bottom)

                // ── Content ─────────────────────────────────────────────────
                ScrollViewReader { scroll in
                    ScrollView {
                        VStack(spacing: 14) {
                            // Lesson header card
                            HStack(spacing: 12) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(course.level.modernSoft)
                                        .frame(width: 44, height: 44)
                                    Text(lesson.emoji)
                                        .font(.system(size: 24))
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(lesson.title)
                                        .font(ModernFont.headlineSmall)
                                        .foregroundColor(ModernTheme.textPrimary)
                                    HStack(spacing: 6) {
                                        HStack(spacing: 2) {
                                            Image(systemName: "clock.fill").font(.system(size: 9))
                                            Text("\(lesson.estimatedMinutes)分").font(ModernFont.labelSmall)
                                        }
                                        .foregroundColor(ModernTheme.textTertiary)
                                        Text(lesson.content.typeLabel)
                                            .modernPill(color: course.level.modernColor)
                                    }
                                }
                                Spacer()
                            }
                            .padding(12)
                            .background(RoundedRectangle(cornerRadius: 14).fill(ModernTheme.bgCard))
                            .shadow(color: ModernTheme.shadowColor, radius: 6, x: 0, y: 1)
                            .padding(.horizontal, 16)
                            .id("lessonTop")

                            if isConceptOnly {
                                // Concept lessons: single scroll page, no Learning/Problem split
                                LessonLearningTabView(lesson: lesson, course: course, progress: $dialogueProgress) {
                                    selectedTab = .problem
                                }

                                if dialogueProgress.finished && !vm.isLessonCompleted(lesson) {
                                    PrimaryActionButton(
                                        title: "学習を完了して戻る",
                                        icon: "book.closed.fill",
                                        style: .success,
                                        color: ModernTheme.success
                                    ) {
                                        vm.finishLesson(lesson, in: course)
                                    }
                                    .padding(.horizontal, 16)
                                    .padding(.bottom, 8)
                                }

                            } else {
                                // Quest / Scenario / Quiz: Learning ↔ Problem tabs
                                LessonFlowIndicator(
                                    currentTab: selectedTab,
                                    isCompleted: vm.isLessonCompleted(lesson),
                                    color: course.level.modernColor,
                                    guideFinished: dialogueProgress.finished
                                )
                                .padding(.horizontal, 16)

                                Group {
                                    if selectedTab == .learning {
                                        LessonLearningTabView(lesson: lesson, course: course, progress: $dialogueProgress) {
                                            selectedTab = .problem
                                        }
                                            .onAppear { vm.resetLesson() }
                                    } else {
                                        switch lesson.content {
                                        case .concept(let concept):
                                            ConceptLessonView(concept: concept, course: course)
                                        case .quest(let quest):
                                            QuestLessonView(quest: quest, course: course, vm: vm, lesson: lesson)
                                        case .scenario(let scenario):
                                            ScenarioLessonView(scenario: scenario, course: course, vm: vm, lesson: lesson)
                                        case .quiz(let quiz):
                                            QuizLessonView(quiz: quiz, course: course, vm: vm, lesson: lesson)
                                        }
                                    }
                                }
                                .onChange(of: selectedTab) { _ in
                                    vm.resetLesson()
                                }
                            }
                        }
                        .padding(.vertical, 12)
                        .frame(maxWidth: 680)
                        .frame(maxWidth: .infinity)
                    }
                    .accessibilityIdentifier("lesson-scroll")
                    .onChange(of: dialogueProgress.index) { _ in scroll.scrollTo("lessonTop", anchor: .top) }
                    .onChange(of: selectedTab) { _ in scroll.scrollTo("lessonTop", anchor: .top) }
                }

                // ── Footer ──────────────────────────────────────────────────
                VStack(spacing: 0) {
                    if !isConceptOnly {
                        HStack(spacing: 8) {
                            TabSelectorButton(
                                icon: "bubble.left.and.bubble.right.fill", label: "ガイド",
                                isSelected: selectedTab == .learning,
                                color: course.level.modernColor
                            ) {
                                withAnimation(.easeInOut(duration: 0.25)) { selectedTab = .learning }
                            }
                            TabSelectorButton(
                                icon: "terminal", label: "実践",
                                isSelected: selectedTab == .problem,
                                color: course.level.modernColor
                            ) {
                                guard canPractice else { return }
                                withAnimation(.easeInOut(duration: 0.25)) { selectedTab = .problem }
                            }
                            .disabled(!canPractice)
                            .opacity(canPractice ? 1 : 0.52)
                            .accessibilityHint(canPractice ? "実践に進みます" : "先にガイドを終えると実践に進めます")
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                        .padding(.bottom, 6)
                        .background(ModernTheme.bgCard.opacity(0.85))
                        .overlay(Rectangle().fill(ModernTheme.border).frame(height: 1), alignment: .top)
                        if !canPractice {
                            Text("ガイドで考え方を整理すると実践が開きます")
                                .font(.caption)
                                .foregroundStyle(ModernTheme.textSecondary)
                                .padding(.horizontal, 16)
                                .padding(.bottom, 6)
                        }
                    }

                    AdBannerView()
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .onAppear {
            vm.resetLesson()
            let turns = LessonDialogue.turns(for: lesson)
            if let saved = ProgressStore.shared.guideProgress(for: lesson.id),
               let resumed = saved.resumed(for: turns) {
                dialogueProgress = resumed
            }
        }
        .onChange(of: dialogueProgress) { _, value in
            ProgressStore.shared.saveGuideProgress(value, for: lesson.id)
        }
        .onDisappear { vm.isReviewMode = false }
    }
}

// MARK: - Color Extensions

extension Color {
    static var transparent: Color { Color.white.opacity(0) }
}

// MARK: - Lesson Implementations Reference

typealias ScenarioLessonView = ScenarioLessonViewImpl
typealias QuizLessonView = QuizLessonViewImpl

#Preview {
    ContentView()
}
