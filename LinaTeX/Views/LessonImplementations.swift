import SwiftUI

// MARK: - Scenario Lesson View

struct ScenarioLessonViewImpl: View {
    let scenario: ScenarioLesson
    let course: Course
    @ObservedObject var vm: AppViewModel
    let lesson: Lesson
    var finalCompleteLabel: String = "完了して戻る"

    @State private var currentStepIndex = 0
    @State private var selectedArgument: String?
    @State private var isCompletingStep = false
    @State private var reasoningProgress = ScenarioReasoningProgress()
    @FocusState private var commandFocused: Bool

    private var currentStep: ScenarioStep {
        scenario.steps[currentStepIndex]
    }

    private var isLastStep: Bool {
        currentStepIndex == scenario.steps.count - 1
    }

    private var argumentChoices: [String] {
        guard currentStep.typedPractice == nil else { return [] }
        return meaningfulArgumentChoices(options: currentStep.options, answer: currentStep.answer)
    }

    private var automaticArgument: String? {
        defaultArgument(for: currentStep.answer, visibleChoices: argumentChoices)
    }

    private var terminalInput: String {
        if currentStep.typedPractice != nil { return vm.userInput }
        return terminalCommandLine(
            command: vm.userInput,
            argument: selectedArgument,
            fallbackArgument: automaticArgument
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ProblemInstructionCard(
                title: "状況",
                icon: "flag.fill",
                color: course.level.modernColor,
                badge: "STEP \(currentStepIndex + 1) / \(scenario.steps.count)"
            ) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(scenario.setup)
                        .font(ModernFont.bodyMedium)
                        .foregroundColor(ModernTheme.textPrimary)
                        .lineSpacing(5)

                    Divider()

                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "target")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(ModernTheme.success)
                            .padding(.top, 2)
                        Text(scenario.goal)
                            .font(ModernFont.bodySmall)
                            .foregroundColor(ModernTheme.textSecondary)
                            .lineSpacing(4)
                    }
                }
            }

            ProblemInstructionCard(
                title: "問題",
                icon: "questionmark.circle.fill",
                color: ModernTheme.secondary
            ) {
                Text(currentStep.prompt)
                    .font(ModernFont.bodyLarge)
                    .foregroundColor(ModernTheme.textPrimary)
                    .lineSpacing(5)
            }

            TerminalPanel(
                input: terminalInput,
                output: vm.terminalOutput,
                state: vm.currentLessonState,
                minHeight: 112,
                isTypedInput: currentStep.typedPractice != nil
            )

            if vm.currentLessonState == .correct, let question = currentStep.reasoningQuestion {
                reasoningCard(question)
            } else if let practice = currentStep.typedPractice {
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
                        .disabled(vm.currentLessonState != .waiting || vm.isExecuting || isCompletingStep)
                        .onSubmit {
                            commandFocused = false
                            vm.executeScenarioStep(currentStep, enteredCommand: terminalInput)
                        }
                        .padding(12)
                        .frame(minHeight: 48)
                        .background(ModernTheme.bgCard, in: RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(ModernTheme.border))
                        .accessibilityLabel("シナリオ実践コマンド入力")
                        .accessibilityIdentifier("scenario-command")
                        .id("scenario-input-anchor")
                    DisclosureGroup("ヒントを見る") {
                        Text(currentStep.hint)
                            .font(.subheadline)
                            .foregroundColor(ModernTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, 8)
                    }
                    Text("教材内の模擬実行です。実際の端末やファイルは操作しません。")
                        .font(.caption)
                        .foregroundColor(ModernTheme.textSecondary)
                }
                .id(currentStepIndex)
            } else {
                CommandChoiceSection(
                    title: "選択肢",
                    options: currentStep.options,
                    selectedCommand: vm.userInput,
                    accentColor: course.level.modernColor,
                    isDisabled: vm.currentLessonState != .waiting || vm.isTyping || isCompletingStep
                ) { option in
                    let impact = UIImpactFeedbackGenerator(style: .medium)
                    impact.impactOccurred()
                    vm.selectCommandText(option.command)
                }

            }

            if !argumentChoices.isEmpty {
                ArgumentChoiceSection(
                    title: "対象",
                    arguments: argumentChoices,
                    selectedArgument: selectedArgument,
                    accentColor: course.level.modernColor,
                    isDisabled: vm.currentLessonState != .waiting || isCompletingStep
                ) { argument in
                    selectedArgument = argument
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
                        let previous = vm.userInput
                        selectedArgument = nil
                        reasoningProgress.retry()
                        vm.retry()
                        if currentStep.typedPractice != nil {
                            vm.userInput = previous
                            commandFocused = true
                        }
                    }
                    .accessibilityIdentifier("scenario-retry")
                }

                if vm.currentLessonState == .correct {
                    PrimaryActionButton(
                        title: isLastStep ? finalCompleteLabel : "次の手順",
                        icon: isLastStep ? "checkmark.circle.fill" : "arrow.right.circle.fill",
                        style: .success,
                        disabled: !reasoningProgress.canAdvance(for: currentStep.reasoningQuestion) || isCompletingStep
                    ) {
                        completeCurrentStep()
                    }
                    .accessibilityIdentifier("scenario-next-step")
                    // When the evidence requirement is satisfied, the
                    // accessibility shortcut should lead to the next action.
                    .id(reasoningProgress.canAdvance(for: currentStep.reasoningQuestion) ? "scenario-correct-anchor" : "scenario-next-anchor")
                    .accessibilityHint(reasoningProgress.canAdvance(for: currentStep.reasoningQuestion) ? "" : "先に結果の判断を選び、解説を確認してください")
                    .transition(.scale.combined(with: .opacity))
                } else {
                    PrimaryActionButton(
                        title: vm.isExecuting ? "実行中..." : "実行",
                        icon: vm.isExecuting ? "hourglass" : "play.fill",
                        style: .primary,
                        color: course.level.modernColor,
                        disabled: !(argumentChoices.isEmpty || selectedArgument != nil) || vm.userInput.isEmpty || vm.isTyping || vm.currentLessonState != .waiting || isCompletingStep || vm.isExecuting
                    ) {
                        let impact = UIImpactFeedbackGenerator(style: .heavy)
                        impact.impactOccurred()
                        commandFocused = false
                        vm.executeScenarioStep(currentStep, enteredCommand: terminalInput)
                    }
                    .accessibilityIdentifier("scenario-run")
                }
            }
            .id("scenario-action-anchor")
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .padding(.horizontal, 20)
        .onAppear {
            vm.resetLesson()
            currentStepIndex = 0
            selectedArgument = nil
            reasoningProgress.retry()
            isCompletingStep = false
        }
        .onDisappear {
            // A route change has already invalidated this session; only
            // cancel here when switching tabs within the same lesson.
            if vm.navigationPath.last == .lesson(lesson, course) {
                vm.cancelPracticeExecution()
            }
        }
    }

    private func reasoningCard(_ question: ScenarioReasoningQuestion) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            ProblemInstructionCard(title: "結果を考える", icon: "lightbulb", color: ModernTheme.secondary) {
                Text(question.prompt)
                    .font(ModernFont.bodyLarge)
                    .foregroundColor(ModernTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ForEach(question.choices.indices, id: \.self) { index in
                QuizChoiceButton(
                    prefix: String(index + 1),
                    text: question.choices[index].text,
                    accentColor: course.level.modernColor,
                    isSelected: reasoningProgress.selectedIndex == index,
                    isCorrectAnswer: index == question.correctIndex,
                    isAnswered: reasoningProgress.revealed,
                    isDisabled: reasoningProgress.revealed
                ) {
                    reasoningProgress.select(index, for: question)
                }
                .accessibilityIdentifier("scenario-reasoning-choice-\(index)")
                // Until a judgment is revealed, jump to its first choice.
                // After reveal, the retry or next-step button owns the anchor.
                .id(index == 0 && !reasoningProgress.revealed ? "scenario-correct-anchor" : "scenario-choice-\(index)")
            }
            if let feedback = reasoningProgress.feedback(for: question) {
                ProblemInstructionCard(
                    title: reasoningProgress.canAdvance(for: question) ? "理由を確認" : "もう一度考える理由",
                    icon: "text.bubble",
                    color: course.level.modernColor
                ) {
                    Text(feedback)
                        .font(ModernFont.bodyMedium)
                        .foregroundColor(ModernTheme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityIdentifier("scenario-reasoning-feedback")
                if !reasoningProgress.canAdvance(for: question) {
                    PrimaryActionButton(title: "もう一度考える", icon: "arrow.counterclockwise", style: .secondary) {
                        reasoningProgress.retry()
                    }
                    .accessibilityIdentifier("scenario-reasoning-retry")
                    .id("scenario-correct-anchor")
                }
            } else {
                PrimaryActionButton(
                    title: "理由を確認する",
                    icon: "lightbulb",
                    color: course.level.modernColor,
                    disabled: reasoningProgress.selectedIndex == nil
                ) {
                    reasoningProgress.reveal(for: question)
                }
                .accessibilityIdentifier("scenario-reasoning-reveal")
            }
        }
    }

    private func completeCurrentStep() {
        guard !isCompletingStep, vm.currentLessonState == .correct,
              reasoningProgress.canAdvance(for: currentStep.reasoningQuestion) else { return }
        isCompletingStep = true
        let impact = UINotificationFeedbackGenerator()
        impact.notificationOccurred(.success)

        if isLastStep {
            vm.finishLesson(lesson, in: course)
        } else {
            withAnimation(.spring(response: 0.36, dampingFraction: 0.78)) {
                currentStepIndex += 1
                selectedArgument = nil
                reasoningProgress.retry()
                vm.nextStep()
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.34) {
                isCompletingStep = false
            }
        }
    }
}

// MARK: - Quiz Lesson View

struct QuizLessonViewImpl: View {
    let quiz: QuizLesson
    let course: Course
    @ObservedObject var vm: AppViewModel
    let lesson: Lesson
    var finalCompleteLabel: String = "完了して戻る"

    @State private var currentQuestionIndex = 0
    @State private var selectedAnswerIndex: Int?
    @State private var correctQuestionIndexes: Set<Int> = []
    @State private var questionOrder: [Int] = []
    @State private var choiceOrders: [Int: [Int]] = [:]
    @State private var isAdvancing = false

    private var currentQuestion: QuizQuestion {
        quiz.questions[currentQuestionOriginalIndex]
    }

    private var currentQuestionOriginalIndex: Int {
        guard questionOrder.indices.contains(currentQuestionIndex) else {
            return min(currentQuestionIndex, max(quiz.questions.count - 1, 0))
        }
        return questionOrder[currentQuestionIndex]
    }

    private var currentChoiceOrder: [Int] {
        let fallback = Array(currentQuestion.choices.indices)
        guard let order = choiceOrders[currentQuestionOriginalIndex], order.count == currentQuestion.choices.count else {
            return fallback
        }
        return order
    }

    private var isLastQuestion: Bool {
        currentQuestionIndex == max(displayedQuestionCount - 1, 0)
    }

    private var displayedQuestionCount: Int {
        questionOrder.isEmpty ? quiz.questions.count : questionOrder.count
    }

    private var isAnswered: Bool {
        selectedAnswerIndex != nil
    }

    private var isCorrect: Bool {
        selectedAnswerIndex == currentQuestion.correctIndex
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ProblemInstructionCard(
                title: "問題",
                icon: "questionmark.circle.fill",
                color: course.level.modernColor,
                badge: "Q\(currentQuestionIndex + 1) / \(displayedQuestionCount)"
            ) {
                Text(currentQuestion.question)
                    .font(ModernFont.bodyLarge)
                    .foregroundColor(ModernTheme.textPrimary)
                    .lineSpacing(5)
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("選択肢")
                    .font(ModernFont.labelMedium)
                    .foregroundColor(ModernTheme.textSecondary)

                VStack(spacing: 8) {
                    ForEach(Array(currentChoiceOrder.enumerated()), id: \.element) { displayIndex, originalChoiceIndex in
                        QuizChoiceButton(
                            prefix: choicePrefix(for: displayIndex),
                            text: currentQuestion.choices[originalChoiceIndex],
                            accentColor: course.level.modernColor,
                            isSelected: selectedAnswerIndex == originalChoiceIndex,
                            isCorrectAnswer: originalChoiceIndex == currentQuestion.correctIndex,
                            isAnswered: isAnswered,
                            isDisabled: isAnswered || isAdvancing
                        ) {
                            guard !isAnswered, !isAdvancing else { return }
                            selectedAnswerIndex = originalChoiceIndex

                            if originalChoiceIndex == currentQuestion.correctIndex {
                                correctQuestionIndexes.insert(currentQuestionOriginalIndex)
                            }

                            let impact = UIImpactFeedbackGenerator(style: .medium)
                            impact.impactOccurred()
                        }
                    }
                }
                .id(currentQuestionOriginalIndex)
            }

            if isAnswered {
                QuizExplanationCard(
                    isCorrect: isCorrect,
                    explanation: currentQuestion.explanation
                )
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            HStack(spacing: 10) {
                if isAnswered && !isCorrect {
                    PrimaryActionButton(
                        title: "もう一度",
                        icon: "arrow.counterclockwise",
                        style: .secondary
                    ) {
                        retryCurrentQuestion()
                    }
                    .disabled(isAdvancing)
                }

                if isAnswered && isCorrect {
                    PrimaryActionButton(
                        title: isLastQuestion ? finalCompleteLabel : "次へ",
                        icon: isLastQuestion ? "checkmark.circle.fill" : "arrow.right.circle.fill",
                        style: .success
                    ) {
                        advanceAfterCorrectAnswer()
                    }
                    .disabled(isAdvancing)
                    .opacity(isAdvancing ? 0.48 : 1)
                }
            }
            .frame(height: isAnswered ? 50 : 0)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .padding(.horizontal, 20)
        .onChange(of: currentQuestionOriginalIndex) {
            selectedAnswerIndex = nil
            isAdvancing = false
        }
        .onAppear {
            vm.resetLesson()
            resetQuizSession()
        }
    }

    private func choicePrefix(for index: Int) -> String {
        guard let scalar = UnicodeScalar(65 + index) else {
            return "\(index + 1)"
        }
        return String(Character(scalar))
    }

    private func resetQuizSession() {
        currentQuestionIndex = 0
        selectedAnswerIndex = nil
        correctQuestionIndexes = []
        isAdvancing = false

        let indices = Array(quiz.questions.indices)
        questionOrder = indices.shuffled()
        choiceOrders = Dictionary(
            uniqueKeysWithValues: indices.map { index in
                (index, Array(quiz.questions[index].choices.indices).shuffled())
            }
        )
    }

    private func retryCurrentQuestion() {
        guard !isAdvancing else { return }
        selectedAnswerIndex = nil
        choiceOrders[currentQuestionOriginalIndex] = Array(currentQuestion.choices.indices).shuffled()
    }

    private func advanceAfterCorrectAnswer() {
        guard isCorrect, !isAdvancing else { return }
        isAdvancing = true

        if isLastQuestion {
            let baseXP = correctQuestionIndexes.count * 50
            let bonusXP = correctQuestionIndexes.count == displayedQuestionCount ? 50 : 0
            vm.finishLesson(lesson, in: course, bonusXP: baseXP + bonusXP)
        } else {
            selectedAnswerIndex = nil
            currentQuestionIndex += 1

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) {
                isAdvancing = false
            }
        }
    }
}
