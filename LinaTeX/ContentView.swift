import SwiftUI
import UIKit
import Combine

struct ContentView: View {
    @StateObject private var vm: AppViewModel

    init() {
        let model = AppViewModel()
        #if DEBUG
        // Isolated UI tests may start from Home or a real curriculum screen.
        if ProcessInfo.processInfo.environment["LINATEX_UI_TEST_SUITE"]?.hasPrefix("LinaTeX-UITest-") == true,
           ProcessInfo.processInfo.environment["LINATEX_UI_TEST_SCENARIO"] != "home" {
            let title: String
            switch ProcessInfo.processInfo.environment["LINATEX_UI_TEST_SCENARIO"] {
            case "storage": title = "ディスク容量の管理"
            case "log": title = "ログ解析の実務シナリオ"
            case "permission": title = "chmod 実践シナリオ"
            case "files": title = "ファイル操作の複合シナリオ"
            default: title = "cp - ファイル複製クエスト"
            }
            for course in model.courses {
                if let lesson = course.chapters.flatMap(\.lessons).first(where: { $0.title == title }) {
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
    @State private var keyboardVisible = false
    @State private var showsTeachingReference = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var pinsGuideAction: Bool { dynamicTypeSize.isAccessibilitySize }
    // At accessibility text sizes keep navigation in the scroll content.
    // Only the primary action remains pinned, plus the established AX5
    // choice shortcut where the reading distance is exceptionally long.
    private var usesInlineTabs: Bool { dynamicTypeSize.isAccessibilitySize }
    private var needsGuideChoiceJump: Bool {
        guard dynamicTypeSize == .accessibility5, !dialogueProgress.finished, !dialogueProgress.revealed else { return false }
        let turns = LessonDialogue.turns(for: lesson)
        return turns.indices.contains(dialogueProgress.index) && !turns[dialogueProgress.index].choices.isEmpty
    }
    private var isTypedQuest: Bool {
        if case .quest(let quest) = lesson.content { return quest.typedPractice != nil }
        return false
    }
    private var isTypedScenario: Bool {
        if case .scenario(let scenario) = lesson.content {
            return !scenario.steps.isEmpty && scenario.steps.allSatisfy { $0.typedPractice != nil }
        }
        return false
    }

    private var canPractice: Bool {
        dialogueProgress.finished || vm.isLessonCompleted(lesson) || vm.isReviewMode
    }

    // Concept-only lessons have no terminal exercise; completion requires the guide.
    private var isConceptOnly: Bool {
        if case .concept = lesson.content { return true }
        return false
    }

    private var lessonKind: String {
        switch lesson.content {
        case .concept: return "理解する授業"
        case .quest(let quest): return quest.typedPractice == nil ? "操作を選ぶ練習" : "コマンド入力ラボ"
        case .scenario: return "実務ケース"
        case .quiz: return "理解度チェック"
        }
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
                    if usesInlineTabs {
                        // The full course title cannot fit next to Back at
                        // maximum text size. Show the current mode instead of
                        // an ellipsis; announce the full context to VoiceOver.
                        let mode = vm.isReviewMode ? "復習" : (isConceptOnly || selectedTab == .learning ? "ガイド" : "実践")
                        Text(mode)
                            .font(ModernFont.labelMedium)
                            .foregroundColor(ModernTheme.textPrimary)
                            .accessibilityLabel("\(mode)、\(course.title)、\(lesson.title)")
                            .accessibilityAddTraits(.isHeader)
                    } else if vm.isReviewMode {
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
                    VStack(spacing: 0) {
                        ScrollView {
                            VStack(spacing: 14) {
                                // A quiet editorial title, not an extra card.
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(lessonKind)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundColor(ModernTheme.primary)
                                        .fixedSize(horizontal: false, vertical: true)
                                    Text(lesson.title)
                                        .font(.title2.weight(.bold))
                                        .foregroundColor(ModernTheme.textPrimary)
                                        .fixedSize(horizontal: false, vertical: true)
                                        .accessibilityAddTraits(.isHeader)
                                    Label("目安 \(lesson.estimatedMinutes)分", systemImage: "clock")
                                        .font(.caption)
                                        .foregroundColor(ModernTheme.textSecondary)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 20)
                                .id("lessonTop")

                                if isConceptOnly {
                                    // Concept lessons: single scroll page, no Learning/Problem split
                                    LessonLearningTabView(lesson: lesson, course: course, progress: $dialogueProgress, pinsPrimaryAction: pinsGuideAction) {
                                        selectedTab = .problem
                                    }

                                    if dialogueProgress.finished {
                                        LessonRewardStatus(pendingXP: vm.pendingCompletionXP(for: lesson), readyToFinish: true)
                                            .padding(.horizontal, 16)
                                    }
                                    if !pinsGuideAction && dialogueProgress.finished && !vm.isLessonCompleted(lesson) {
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
                                    if !dynamicTypeSize.isAccessibilitySize {
                                        LessonFlowIndicator(
                                            currentTab: selectedTab,
                                            isCompleted: vm.isLessonCompleted(lesson),
                                            color: course.level.modernColor,
                                            guideFinished: dialogueProgress.finished
                                        )
                                        .padding(.horizontal, 16)
                                    }

                                    Group {
                                        if selectedTab == .learning {
                                            LessonLearningTabView(lesson: lesson, course: course, progress: $dialogueProgress, pinsPrimaryAction: pinsGuideAction) {
                                                selectedTab = .problem
                                            }
                                                .onAppear { vm.resetLesson() }
                                        } else {
                                            Button {
                                                showsTeachingReference = true
                                            } label: {
                                                Label("解説をもう一度読む", systemImage: "book")
                                                    .font(.subheadline.weight(.semibold))
                                                    .foregroundColor(ModernTheme.primary)
                                                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                                    .contentShape(Rectangle())
                                            }
                                            .buttonStyle(.plain)
                                            .padding(.horizontal, 20)
                                            .accessibilityIdentifier("practice-teaching-reference")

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
                                if usesInlineTabs && !isConceptOnly && !keyboardVisible {
                                    lessonTabFooter
                                }
                            }
                            .padding(.vertical, 12)
                            .frame(maxWidth: 680)
                            .frame(maxWidth: .infinity)
                            .contentShape(Rectangle())
                        }
                        .scrollDismissesKeyboard(.interactively)
                        .accessibilityIdentifier("lesson-scroll")
                        .safeAreaInset(edge: .bottom, spacing: 0) {
                            if !usesInlineTabs {
                                lessonPinnedControls(scroll: scroll)
                            }
                        }
                        .onChange(of: dialogueProgress.index) { _ in scroll.scrollTo("lessonTop", anchor: .top) }
                        .onChange(of: dialogueProgress.revealed) { _, revealed in
                            guard pinsGuideAction && revealed else { return }
                            let turns = LessonDialogue.turns(for: lesson)
                            guard turns.indices.contains(dialogueProgress.index) else { return }
                            let target = turns[dialogueProgress.index].choices.isEmpty ? "guide-explanation-anchor" : "guide-feedback-anchor"
                            scroll.scrollTo(target, anchor: .top)
                        }
                        .onChange(of: vm.currentLessonState) { previous, state in
                            guard pinsGuideAction && isTypedQuest && selectedTab == .problem else { return }
                            if state == .wrong || state == .correct {
                                scroll.scrollTo("practice-result-anchor", anchor: .top)
                            } else if previous == .wrong && state == .waiting {
                                scroll.scrollTo("practice-input-anchor", anchor: .center)
                            }
                        }
                        .onChange(of: selectedTab) { _ in scroll.scrollTo("lessonTop", anchor: .top) }

                        if usesInlineTabs {
                            // At maximum text, the pinned control can be tall.
                            // Give it a sibling layout, not an overlapping inset,
                            // so the scroll view's hit/AX frame is actually visible.
                            lessonPinnedControls(scroll: scroll)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }

                // ── Footer ──────────────────────────────────────────────────
                // Reuse the existing large-text editing behavior at every size:
                // reserve the keyboard viewport for the actual exercise, then
                // restore normal tab navigation and the ad when editing ends.
                if !keyboardVisible {
                    VStack(spacing: 0) {
                        if !isConceptOnly && !usesInlineTabs {
                            lessonTabFooter
                        }
                        AdBannerView()
                    }
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .sheet(isPresented: $showsTeachingReference) {
            NavigationStack {
                ScrollView {
                    LessonLearningTabView(lesson: lesson, course: course, progress: .constant(dialogueProgress), referenceOnly: true) {}
                        .frame(maxWidth: 680)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                }
                .background(ModernTheme.bgPrimary)
                .navigationTitle("授業の解説")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("閉じる") { showsTeachingReference = false }
                            .accessibilityIdentifier("practice-reference-close")
                    }
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in keyboardVisible = true }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in keyboardVisible = false }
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
    @ViewBuilder
    private func lessonPinnedControls(scroll: ScrollViewProxy) -> some View {
        if pinsGuideAction && (isConceptOnly || selectedTab == .learning) {
            if isConceptOnly && dialogueProgress.finished {
                if !vm.isLessonCompleted(lesson) {
                    PrimaryActionButton(title: "学習を完了して戻る", icon: "book.closed.fill", style: .success, color: ModernTheme.success) {
                        vm.finishLesson(lesson, in: course)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 5)
                    .background(ModernTheme.bgCard)
                }
            } else {
                VStack(spacing: 4) {
                    if needsGuideChoiceJump {
                        Button {
                            scroll.scrollTo("guide-first-choice-anchor", anchor: .center)
                        } label: {
                            Label("選択肢へ", systemImage: "arrow.down.to.line")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.bordered)
                        .tint(course.level.modernColor)
                        .accessibilityIdentifier("guide-choice-jump")
                    }
                    LessonGuidePrimaryAction(lesson: lesson, course: course, progress: $dialogueProgress) {
                        selectedTab = .problem
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 5)
                .background(ModernTheme.bgCard)
            }
        } else if pinsGuideAction && isTypedQuest && selectedTab == .problem && !keyboardVisible {
            Button {
                let target = vm.currentLessonState == .waiting ? "practice-input-anchor" : "practice-action-anchor"
                // Keep this accessibility shortcut deterministic,
                // without animating while the viewport is resized.
                scroll.scrollTo(target, anchor: .center)
            } label: {
                Label(vm.currentLessonState == .waiting ? "入力欄へ" : "次の操作へ", systemImage: "arrow.down.to.line")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.bordered)
            .tint(course.level.modernColor)
            .accessibilityIdentifier("practice-jump")
            .padding(.horizontal, 16)
            .padding(.vertical, 4)
            .background(ModernTheme.bgCard)
        } else if pinsGuideAction && isTypedScenario && selectedTab == .problem && !keyboardVisible {
            Button {
                let target: String
                switch vm.currentLessonState {
                case .waiting:
                    target = "scenario-input-anchor"
                case .correct:
                    target = "scenario-correct-anchor"
                case .wrong, .completed:
                    target = "scenario-action-anchor"
                }
                scroll.scrollTo(target, anchor: .center)
            } label: {
                Label(vm.currentLessonState == .waiting ? "入力欄へ" : "次の操作へ", systemImage: "arrow.down.to.line")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.bordered)
            .tint(course.level.modernColor)
            .accessibilityIdentifier("scenario-jump")
            .padding(.horizontal, 16)
            .padding(.vertical, 4)
            .background(ModernTheme.bgCard)
        }
    }

    private var lessonTabFooter: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                TabSelectorButton(
                    icon: "book", label: selectedTab == .problem ? "解説を参照" : "授業",
                    isSelected: selectedTab == .learning,
                    color: course.level.modernColor
                ) {
                    // Learning while working must not recreate the exercise or
                    // reset a submitted command, a scenario step, or an answer.
                    if selectedTab == .problem {
                        showsTeachingReference = true
                    }
                }
                .accessibilityIdentifier("lesson-footer-guide")
                .accessibilityHint(selectedTab == .problem ? "実践をそのまま残し、授業の解説を開きます" : "授業を表示中です")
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
                Text("授業と例を確認してから実践へ進めます")
                    .font(.caption)
                    .foregroundStyle(ModernTheme.textSecondary)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 6)
            }
        }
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
