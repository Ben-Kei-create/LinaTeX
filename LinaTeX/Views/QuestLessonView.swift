import SwiftUI

// MARK: - Quest Lesson View

struct QuestLessonView: View {
    let quest: QuestLesson
    let course: Course
    @ObservedObject var vm: AppViewModel
    let lesson: Lesson
    @State private var showCompletion = false
    @FocusState private var commandFocused: Bool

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

            TerminalPanel(
                input: vm.userInput,
                output: vm.terminalOutput,
                state: vm.currentLessonState,
                isTypedInput: quest.typedPractice != nil
            )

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
                }

                if vm.currentLessonState == .correct {
                    PrimaryActionButton(
                        title: "完了",
                        icon: "checkmark.circle.fill",
                        style: .success,
                        disabled: showCompletion
                    ) {
                        guard !showCompletion else { return }
                        let impact = UINotificationFeedbackGenerator()
                        impact.notificationOccurred(.success)
                        showCompletion = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) {
                            vm.completeLesson(lesson)
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                                vm.goBack()
                            }
                        }
                    }
                    .transition(.scale.combined(with: .opacity))
                }
            }
        }
        .padding(.horizontal, 20)
        .onDisappear {
            if quest.typedPractice != nil { vm.cancelTypedPracticeExecution() }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.7), value: vm.currentLessonState)
        .overlay(
            showCompletion ? SuccessOverlayView {
                showCompletion = false
            } : nil
        )
    }
}
