import SwiftUI

// MARK: - Quest Lesson View

struct QuestLessonView: View {
    let quest: QuestLesson
    let course: Course
    @ObservedObject var vm: AppViewModel
    let lesson: Lesson
    @FocusState private var commandFocused: Bool
    @State private var transferPrediction: Bool?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var transferDiagram: FileTransferDiagram? {
        if let practice = quest.typedPractice as? CopyPractice { return practice.transferDiagram }
        if let practice = quest.typedPractice as? MovePractice { return practice.transferDiagram }
        return nil
    }

    private var placesInputFirst: Bool { dynamicTypeSize.isAccessibilitySize && quest.typedPractice != nil }
    private var terminal: some View {
        TerminalPanel(input: vm.userInput, output: vm.terminalOutput, state: vm.currentLessonState,
                      isTypedInput: quest.typedPractice != nil)
            .id("practice-result-anchor")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // A lab starts with the concrete task, not another generic card.
            VStack(alignment: .leading, spacing: 10) {
                Label(quest.typedPractice != nil ? "操作ラボ" : "操作の判断", systemImage: "terminal")
                    .font(.headline)
                    .foregroundColor(ModernTheme.primary)
                    .accessibilityAddTraits(.isHeader)
                Text(quest.scenario)
                    .font(.body)
                    .foregroundColor(ModernTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                VStack(alignment: .leading, spacing: 6) {
                    Text("今回の目標")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(ModernTheme.primary)
                    Text(quest.prompt)
                        .font(.title3.weight(.semibold))
                        .foregroundColor(ModernTheme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(ModernTheme.primarySoft, in: RoundedRectangle(cornerRadius: 12))
            }

            if let diagram = transferDiagram {
                FileTransferDiagramCard(diagram: diagram, prediction: $transferPrediction,
                                        verified: vm.currentLessonState == .correct,
                                        editable: vm.currentLessonState == .waiting && !vm.isExecuting)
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
                Text("コマンドを入力する演習ではありません。目的に合う操作を選び、固定の例で結果を確認します。")
                    .font(.subheadline)
                    .foregroundColor(ModernTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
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

            if vm.currentLessonState == .correct {
                LessonRewardStatus(pendingXP: vm.pendingCompletionXP(for: lesson), readyToFinish: true)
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
                    .accessibilityIdentifier("practice-retry")
                }

                if vm.currentLessonState == .waiting {
                    PrimaryActionButton(
                        title: quest.typedPractice != nil ? (vm.isExecuting ? "模擬実行中..." : "模擬実行") : "選択を確認",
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
                        title: vm.isLessonCompleted(lesson) ? "復習を終えて戻る" : "完了して戻る",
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

/// Shows only the known initial state until the simulator verifies the command.
/// The optional prediction is local to this lesson; it does not change grading.
private struct FileTransferDiagramCard: View {
    let diagram: FileTransferDiagram
    @Binding var prediction: Bool?
    let verified: Bool
    let editable: Bool
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(verified ? "予想と結果を比べる" : "ファイルの状態を予想する", systemImage: "doc.on.doc")
                .font(.headline)
                .foregroundColor(ModernTheme.textPrimary)
            phase("実行前", slots: diagram.before, identifier: "file-before")
            if verified {
                Label(diagram.operation, systemImage: "arrow.down")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(ModernTheme.textSecondary)
                phase("実行後（模擬結果）", slots: diagram.after, identifier: "file-after")
                Text(diagram.evidence)
                    .font(.subheadline)
                    .foregroundColor(ModernTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("file-diagram-evidence")
                if let prediction {
                    Label(prediction == diagram.sourceRemains ? "予想と一致：元の場所の状態を確認できました。" : "予想と違いました：元の場所の実行前・実行後を比べましょう。",
                          systemImage: prediction == diagram.sourceRemains ? "checkmark.circle" : "arrow.left.arrow.right")
                        .font(.subheadline.weight(.medium))
                        .foregroundColor(ModernTheme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("file-diagram-prediction-result")
                }
            } else {
                Text("実行後、元の場所にファイルは残るでしょうか？")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(ModernTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                VStack(spacing: 8) {
                    predictionButton("残る", value: true)
                    predictionButton("残らない", value: false)
                }
                Text("予想は採点しません。実行に成功すると結果を比較できます。")
                    .font(.caption)
                    .foregroundColor(ModernTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ModernTheme.bgCard, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(ModernTheme.border))
    }

    private func phase(_ title: String, slots: [FileTransferDiagram.Slot], identifier: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(ModernTheme.textSecondary)
                .accessibilityAddTraits(.isHeader)
            if dynamicTypeSize.isAccessibilitySize {
                VStack(spacing: 8) {
                    ForEach(slots.indices, id: \.self) { index in
                        tile(slots[index], identifier: identifier + "-\(index)")
                    }
                }
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: 8) {
                        ForEach(slots.indices, id: \.self) { index in
                            tile(slots[index], identifier: identifier + "-\(index)")
                        }
                    }
                    VStack(spacing: 8) {
                        ForEach(slots.indices, id: \.self) { index in
                            tile(slots[index], identifier: identifier + "-\(index)")
                        }
                    }
                }
            }
        }
    }

    private func tile(_ slot: FileTransferDiagram.Slot, identifier: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(slot.role)
                .font(.caption.weight(.semibold))
                .foregroundColor(ModernTheme.textSecondary)
            Label(slot.exists ? "ファイルあり" : "ファイルなし", systemImage: slot.exists ? "doc.fill" : "doc")
                .font(.subheadline.weight(.semibold))
                .foregroundColor(ModernTheme.textPrimary)
            Text(slot.path)
                .font(.system(.footnote, design: .monospaced))
                .foregroundColor(ModernTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            if let content = slot.content {
                Text(content)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundColor(ModernTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ModernTheme.bgSubtle, in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(ModernTheme.border, style: StrokeStyle(lineWidth: 1, dash: slot.exists ? [] : [4, 3])))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(slot.role)、\(slot.path)")
        .accessibilityValue((slot.exists ? "ファイルあり" : "ファイルなし") + (slot.content.map { "、内容 \($0)" } ?? ""))
        .accessibilityIdentifier(identifier)
    }

    private func predictionButton(_ title: String, value: Bool) -> some View {
        Button {
            prediction = value
        } label: {
            Label(title, systemImage: prediction == value ? "largecircle.fill.circle" : "circle")
                .font(.subheadline.weight(.medium))
                .foregroundColor(ModernTheme.textPrimary)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .padding(.horizontal, 10)
                .background(ModernTheme.bgSubtle, in: RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(ModernTheme.border))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!editable)
        .accessibilityValue(prediction == value ? "選択中" : "未選択")
        .accessibilityIdentifier(value ? "file-predict-remains" : "file-predict-moves")
    }
}
