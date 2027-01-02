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

    private var stepTeaching: TeachingWorkedExample? {
        if let practice = currentStep.typedPractice {
            return TeachingCurriculum.practiceWorkedExample(for: practice)
        }
        let key = currentStep.answer.split(separator: " ").first.map(String.init) ?? ""
        return TeachingCurriculum.workedExample(for: key)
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
            // Case work has a persistent goal and a step-specific task.
            // Do not make every step repeat a large identical situation card.
            VStack(alignment: .leading, spacing: 10) {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("実務ケース").font(.headline)
                        Spacer(minLength: 4)
                        Text("手順 \(currentStepIndex + 1) / \(scenario.steps.count)")
                            .font(.subheadline.monospacedDigit().weight(.semibold))
                    }
                    VStack(alignment: .leading, spacing: 5) {
                        Text("実務ケース").font(.headline)
                        Text("手順 \(currentStepIndex + 1) / \(scenario.steps.count)")
                            .font(.subheadline.monospacedDigit().weight(.semibold))
                    }
                }
                .foregroundColor(ModernTheme.primary)
                ProgressView(value: Double(currentStepIndex), total: Double(max(1, scenario.steps.count)))
                    .tint(ModernTheme.primary)
                    .accessibilityLabel("シナリオの手順進捗")

                if currentStepIndex == 0 {
                    Text(scenario.setup)
                        .font(.body)
                        .foregroundColor(ModernTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    DisclosureGroup("案件の状況を再確認") {
                        Text(scenario.setup)
                            .font(.body)
                            .foregroundColor(ModernTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, 6)
                    }
                    .tint(ModernTheme.primary)
                }

                Label("案件の目的", systemImage: "target")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(ModernTheme.primary)
                Text(scenario.goal)
                    .font(.body)
                    .foregroundColor(ModernTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Divider().overlay(ModernTheme.borderLight)
                if let example = stepTeaching {
                    // On a later step, teach the new prerequisite again instead
                    // of assuming the single scenario overview covered it.
                    // The example is illustrative, not the graded fixture.
                    VStack(alignment: .leading, spacing: 8) {
                        Label("この手順で必要な知識", systemImage: "book.closed")
                            .font(.headline)
                            .foregroundColor(ModernTheme.primary)
                            .accessibilityAddTraits(.isHeader)
                        Text(example.explanation)
                            .font(.body)
                            .foregroundColor(ModernTheme.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("scenario-step-teaching")
                        DisclosureGroup("別の例で確かめる") {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(example.before)
                                Text(verbatim: example.command)
                                    .font(.system(.body, design: .monospaced))
                                    .foregroundColor(ModernTheme.terminalMint)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(10)
                                    .background(ModernTheme.terminalInk, in: RoundedRectangle(cornerRadius: 8))
                                Text(example.after)
                                    .font(.system(.body, design: .monospaced))
                                Text(example.interpretation)
                                if let caution = example.caution { Text(caution) }
                            }
                            .font(.body)
                            .foregroundColor(ModernTheme.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, 6)
                        }
                    }
                    .id("scenario-teaching-\(currentStepIndex)")
                }
                Text("この手順の依頼")
                    .font(.headline)
                    .foregroundColor(ModernTheme.textPrimary)
                Text(currentStep.prompt)
                    .font(.title3.weight(.semibold))
                    .foregroundColor(ModernTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            TerminalPanel(
                input: terminalInput,
                output: vm.terminalOutput,
                state: vm.currentLessonState,
                minHeight: 112,
                isTypedInput: currentStep.typedPractice != nil
            )

            // Show only verified fixture evidence; never preview the answer.
            if vm.currentLessonState == .correct, let practice = currentStep.typedPractice {
                if let permission = practice as? PermissionPractice {
                    PermissionEvidenceCard(diagram: permission.permissionEvidence)
                        .id("permission-diagram-step-\(currentStepIndex)")
                } else if let log = practice as? LogInspectionPractice, let diagram = log.pipelineEvidence {
                    LogPipelineEvidenceCard(diagram: diagram)
                        .id("pipeline-diagram-step-\(currentStepIndex)")
                }
            }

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
                Text("目的に合う操作を選びます。結果は教材の固定例であり、実際にコマンドを入力・実行する演習ではありません。")
                    .font(.subheadline)
                    .foregroundColor(ModernTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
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

            if vm.currentLessonState == .correct {
                LessonRewardStatus(pendingXP: vm.pendingCompletionXP(for: lesson),
                                   readyToFinish: isLastStep && reasoningProgress.canAdvance(for: currentStep.reasoningQuestion))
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
                        title: isLastStep ? (vm.isLessonCompleted(lesson) ? "復習を終えて戻る" : finalCompleteLabel) : "次の手順",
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
                        title: currentStep.typedPractice != nil ? (vm.isExecuting ? "模擬実行中..." : "模擬実行") : "選択を確認",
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
                    guard !reasoningProgress.revealed else { return }
                    reasoningProgress.reveal(for: question)
                    vm.recordScenarioReasoningReveal(lesson: lesson, in: course,
                                                     stepIndex: currentStepIndex, progress: reasoningProgress)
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

// MARK: - Verified fixture diagrams

/// A compact optional explanation keeps the initial reasoning controls
/// reachable on small screens. Expansion does not affect grading.
private struct FixtureEvidenceDisclosure<Content: View>: View {
    let title: String
    let icon: String
    let identifier: String
    @ViewBuilder let content: () -> Content
    @State private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                expanded.toggle()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: icon)
                        .foregroundColor(ModernTheme.primary)
                        .accessibilityHidden(true)
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(ModernTheme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 4)
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .foregroundColor(ModernTheme.textSecondary)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(expanded ? "展開中" : "折りたたみ中")
            .accessibilityIdentifier(identifier)

            if expanded {
                content()
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ModernTheme.bgCard, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(ModernTheme.border))
    }
}

private struct PermissionEvidenceCard: View {
    let diagram: PermissionEvidenceDiagram
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        FixtureEvidenceDisclosure(title: "権限の変化を図で見る", icon: "lock.shield", identifier: "permission-diagram-toggle") {
            Text(diagram.filename)
                .font(.system(.subheadline, design: .monospaced))
                .foregroundColor(ModernTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Text("模擬結果：\(diagram.beforeMode) → \(diagram.afterMode)")
                .font(.headline.monospacedDigit())
                .foregroundColor(ModernTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Text("r 読み取り / w 書き込み / x 実行 / - 権限なし")
                .font(.caption)
                .foregroundColor(ModernTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            ForEach(diagram.rows.indices, id: \.self) { index in
                let row = diagram.rows[index]
                VStack(alignment: .leading, spacing: 6) {
                    Text(row.role)
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(ModernTheme.textPrimary)
                    if dynamicTypeSize.isAccessibilitySize {
                        VStack(alignment: .leading, spacing: 4) {
                            bits("変更前", row.before, changed: false)
                            bits("変更後", row.after, changed: row.before != row.after)
                        }
                    } else {
                        HStack(spacing: 12) {
                            bits("変更前", row.before, changed: false)
                            Image(systemName: "arrow.right")
                                .foregroundColor(ModernTheme.textSecondary)
                                .accessibilityHidden(true)
                            bits("変更後", row.after, changed: row.before != row.after)
                        }
                    }
                    Text(row.before == row.after ? "変更なし" : "変更あり")
                        .font(.caption)
                        .foregroundColor(ModernTheme.textSecondary)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(ModernTheme.bgSubtle, in: RoundedRectangle(cornerRadius: 8))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(row.role)
                .accessibilityValue("変更前 \(row.before)、変更後 \(row.after)")
                .accessibilityIdentifier("permission-diagram-row-\(index)")
            }
            Text("この図はファイルの権限ビットだけの比較です。")
                .font(.caption)
                .foregroundColor(ModernTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func bits(_ title: String, _ value: String, changed: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundColor(ModernTheme.textSecondary)
            Text(value)
                .font(.system(.title3, design: .monospaced).weight(.semibold))
                .foregroundColor(changed ? ModernTheme.primary : ModernTheme.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct LogPipelineEvidenceCard: View {
    let diagram: LogPipelineEvidenceDiagram

    var body: some View {
        FixtureEvidenceDisclosure(title: "データの流れを図で見る", icon: "arrow.triangle.branch", identifier: "pipeline-diagram-toggle") {
            Text("模擬ログのデータの流れ")
                .font(.headline)
                .foregroundColor(ModernTheme.textPrimary)
            stage(label: diagram.filename, count: "\(diagram.sourceCount) 行", identifier: "pipeline-source")
            HStack(spacing: 6) {
                ForEach(diagram.matchingLines.indices, id: \.self) { index in
                    Image(systemName: diagram.matchingLines[index] ? "checkmark.square.fill" : "square")
                        .foregroundColor(diagram.matchingLines[index] ? ModernTheme.primary : ModernTheme.textSecondary)
                }
            }
            .accessibilityHidden(true)
            Text("✓ は ERROR に一致する行（全行の元の順番）")
                .font(.caption)
                .foregroundColor(ModernTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Image(systemName: "arrow.down").foregroundColor(ModernTheme.textSecondary).accessibilityHidden(true)
            stage(label: "grep ERROR", count: "\(diagram.matchCount) 行", identifier: "pipeline-filter")
            if diagram.includesCount {
                Image(systemName: "arrow.down").foregroundColor(ModernTheme.textSecondary).accessibilityHidden(true)
                stage(label: "wc -l", count: "\(diagram.matchCount)", identifier: "pipeline-count")
            }
            Text("元のログは変更しません。図は処理に渡るデータを表します。")
                .font(.caption)
                .foregroundColor(ModernTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func stage(label: String, count: String, identifier: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(.subheadline, design: .monospaced))
                .foregroundColor(ModernTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Text(count)
                .font(.title2.monospacedDigit().weight(.bold))
                .foregroundColor(ModernTheme.primary)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ModernTheme.bgSubtle, in: RoundedRectangle(cornerRadius: 8))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(count)
        .accessibilityIdentifier(identifier)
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
            // A check is not a simulated terminal or a case-study card.
            VStack(alignment: .leading, spacing: 12) {
                Text("理解度チェック")
                    .font(.headline)
                    .foregroundColor(ModernTheme.primary)
                    .accessibilityAddTraits(.isHeader)
                Text("問題 \(currentQuestionIndex + 1) / \(displayedQuestionCount)")
                    .font(.subheadline.monospacedDigit().weight(.semibold))
                    .foregroundColor(ModernTheme.textSecondary)
                ProgressView(value: Double(currentQuestionIndex), total: Double(max(1, displayedQuestionCount)))
                    .tint(ModernTheme.primary)
                    .accessibilityLabel("理解度チェックの進捗")
                Divider().overlay(ModernTheme.borderLight)
                Text(currentQuestion.question)
                    .font(.title3.weight(.semibold))
                    .foregroundColor(ModernTheme.textPrimary)
                    .lineSpacing(5)
                    .fixedSize(horizontal: false, vertical: true)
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

            if isAnswered && isCorrect && isLastQuestion {
                LessonRewardStatus(pendingXP: vm.pendingCompletionXP(for: lesson, quizBonusXP: completionBonusXP),
                                   readyToFinish: true)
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
                        title: isLastQuestion ? (vm.isLessonCompleted(lesson) ? "復習を終えて戻る" : finalCompleteLabel) : "次へ",
                        icon: isLastQuestion ? "checkmark.circle.fill" : "arrow.right.circle.fill",
                        style: .success
                    ) {
                        advanceAfterCorrectAnswer()
                    }
                    .disabled(isAdvancing)
                    .opacity(isAdvancing ? 0.48 : 1)
                }
            }
            // Primary actions grow naturally at large text sizes.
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

    private var completionBonusXP: Int {
        correctQuestionIndexes.count * 50 + (correctQuestionIndexes.count == displayedQuestionCount ? 50 : 0)
    }

    private func advanceAfterCorrectAnswer() {
        guard isCorrect, !isAdvancing else { return }
        isAdvancing = true

        if isLastQuestion {
            vm.finishLesson(lesson, in: course, bonusXP: completionBonusXP)
        } else {
            selectedAnswerIndex = nil
            currentQuestionIndex += 1

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) {
                isAdvancing = false
            }
        }
    }
}
