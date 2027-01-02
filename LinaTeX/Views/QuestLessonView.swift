import SwiftUI

// MARK: - Quest Lesson View

struct QuestLessonView: View {
    let quest: QuestLesson
    let course: Course
    @ObservedObject var vm: AppViewModel
    let lesson: Lesson
    @FocusState private var commandFocused: Bool
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var placesInputFirst: Bool { dynamicTypeSize.isAccessibilitySize && quest.typedPractice != nil }
    private var terminal: some View {
        TerminalPanel(input: vm.userInput, output: vm.terminalOutput, state: vm.currentLessonState,
                      isTypedInput: quest.typedPractice != nil)
            .id("practice-result-anchor")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ProblemInstructionCard(
                title: "状況",
                icon: "quote.bubble.fill",
                color: course.level.modernColor
            ) {
                Text(quest.scenario)
                    .font(ModernFont.bodyMedium)
                    .foregroundColor(ModernTheme.textPrimary)
                    .lineSpacing(5)
            }

            ProblemInstructionCard(
                title: "問題",
                icon: "questionmark.circle.fill",
                color: ModernTheme.secondary
            ) {
                Text(quest.prompt)
                    .font(ModernFont.bodyLarge)
                    .foregroundColor(ModernTheme.textPrimary)
                    .lineSpacing(5)
            }

            if !placesInputFirst { terminal }

            if let practice = quest.typedPractice {
                VStack(alignment: .leading, spacing: 10) {
                    Text("コマンドを組み立てる")
                        .font(.headline)
                        .foregroundColor(ModernTheme.textPrimary)
                    Text(practice.inputStructure)
                        .font(.subheadline)
                        .foregroundColor(ModernTheme.textSecondary)
                    TextField("コマンドを入力", text: $vm.userInput)
                        .font(.system(.body, design: .monospaced))
                        .keyboardType(.asciiCapable)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .submitLabel(.go)
                        .focused($commandFocused)
                        .disabled(vm.currentLessonState != .waiting || vm.isExecuting)
                        .onSubmit {
                            commandFocused = false
                            vm.executeQuest(quest)
                        }
                        .padding(12)
                        .frame(minHeight: 48)
                        .background(ModernTheme.bgCard, in: RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(ModernTheme.border))
                        .accessibilityLabel("実践コマンド入力")
                        .accessibilityIdentifier("practice-command")
                        .id("practice-input-anchor")
                    DisclosureGroup("ヒントを見る") {
                        Text(quest.hint)
                            .font(.subheadline)
                            .foregroundColor(ModernTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, 8)
                    }
                    Text("教材内の模擬実行です。端末の実ファイルは操作しません。")
                        .font(.caption)
                        .foregroundColor(ModernTheme.textSecondary)
                }
            } else {
                CommandChoiceSection(
                    title: "選択肢",
                    options: quest.options,
                    selectedCommand: vm.userInput,
                    accentColor: course.level.modernColor,
                    isDisabled: vm.currentLessonState != .waiting
                ) { option in
                    let impact = UIImpactFeedbackGenerator(style: .medium)
                    impact.impactOccurred()
                    vm.selectCommand(option)
                }
            }

            if placesInputFirst { terminal }

            HStack(spacing: 10) {
                if vm.currentLessonState == .wrong {
                    PrimaryActionButton(
                        title: "もう一度",
                        icon: "arrow.counterclockwise",
                        style: .secondary
                    ) {
                        let impact = UIImpactFeedbackGenerator(style: .light)
                        impact.impactOccurred()
                        let previousInput = vm.userInput
                        vm.retry()
                        if quest.typedPractice != nil {
                            vm.userInput = previousInput
                            commandFocused = true
                        }
                    }
                    .accessibilityIdentifier("practice-retry")
                }

                if vm.currentLessonState == .waiting {
                    PrimaryActionButton(
                        title: vm.isExecuting ? "実行中..." : "実行",
                        icon: vm.isExecuting ? "hourglass" : "play.fill",
                        style: .primary,
                        color: course.level.modernColor,
                        disabled: vm.userInput.isEmpty || vm.isExecuting || vm.isTyping
                    ) {
                        let impact = UIImpactFeedbackGenerator(style: .heavy)
                        impact.impactOccurred()
                        commandFocused = false
                        vm.executeQuest(quest)
                    }
                    .accessibilityIdentifier("practice-run")
                }

                if vm.currentLessonState == .correct {
                    PrimaryActionButton(
                        title: "完了して戻る",
                        icon: "checkmark.circle.fill",
                        style: .success
                    ) {
                        vm.finishLesson(lesson, in: course)
                    }
                    .accessibilityIdentifier("practice-finish")
                    .transition(.scale.combined(with: .opacity))
                }
            }
            .id("practice-action-anchor")
        }
        .padding(.horizontal, 20)
        .onDisappear {
            // A route change has already invalidated this session; only
            // cancel here when switching tabs within the same lesson.
            if vm.navigationPath.last == .lesson(lesson, course) {
                vm.cancelPracticeExecution()
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.7), value: vm.currentLessonState)
    }
}
