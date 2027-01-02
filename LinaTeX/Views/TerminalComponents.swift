import SwiftUI

/// A simulated terminal for the learning exercise, not the device's real shell.
/// Keep the terminal dark in both app appearances to make commands and results
/// visually distinct from the surrounding lesson.
struct TerminalPanel: View {
    let input: String
    let output: String
    let state: LessonState
    var minHeight: CGFloat = 120
    var isTypedInput = false
    @ScaledMetric(relativeTo: .body) private var codeSize: CGFloat = 14
    @ScaledMetric(relativeTo: .body) private var panelHeight: CGFloat = 156

    // An actual typed simulation uses a dark terminal. A multiple-choice
    // operation is a light reference sheet, not a pretend terminal session.
    private var shellBackground: Color { isTypedInput ? Color(hex: 0x10191D) : ModernTheme.bgCard }
    private var toolbarBackground: Color { isTypedInput ? Color(hex: 0x1B282D) : ModernTheme.bgSubtle }
    private var shellBorder: Color { isTypedInput ? Color(hex: 0x31434A) : ModernTheme.border }
    private var shellText: Color { isTypedInput ? Color(hex: 0xE6F0EF) : ModernTheme.textPrimary }
    private var mutedText: Color { isTypedInput ? Color(hex: 0xA8BAB8) : ModernTheme.textSecondary }
    private var promptColor: Color { isTypedInput ? Color(hex: 0x86E4B3) : ModernTheme.primary }

    private var status: (title: String, icon: String, color: Color) {
        switch state {
        case .waiting:
            return (isTypedInput ? "入力待ち" : "選択待ち", "circle.dashed", mutedText)
        case .correct:
            return (isTypedInput ? "模擬実行成功" : "選択が適切", "checkmark.circle.fill", promptColor)
        case .wrong:
            return ("再挑戦", "exclamationmark.circle.fill", isTypedInput ? Color(hex: 0xFFC38A) : ModernTheme.warning)
        case .completed:
            return ("完了", "checkmark.circle.fill", promptColor)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Divider().overlay(shellBorder)
            // The lesson already owns the vertical scroll. Keep the terminal
            // intrinsically sized so explanations and verification transcripts
            // remain readable without a second, hidden scrolling region.
            VStack(alignment: .leading, spacing: 14) {
                commandLine

                if !output.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(isTypedInput ? "模擬実行結果" : "確認結果・固定例")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(mutedText)
                            .accessibilityHidden(true)

                        resultTranscript
                            // Keep the exact output available as a single
                            // accessible value; visual grouping adds no data.
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(isTypedInput ? "模擬実行結果" : "確認結果・固定例。入力や実行は行っていません")
                            .accessibilityValue(output)
                            .accessibilityIdentifier("practice-result")
                    }
                } else {
                    Text(isTypedInput ? "ここに模擬実行結果が表示されます。" : "操作を選んだ後、教材の固定例を表示します。実行は行いません。")
                        .font(.footnote)
                        .foregroundStyle(mutedText)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .frame(minHeight: state == .waiting && output.isEmpty ? min(minHeight, 112) : max(minHeight, min(panelHeight, 156)), alignment: .topLeading)
        }
        .background(shellBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(shellBorder, lineWidth: 1))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(isTypedInput ? "Linux模擬演習端末" : "操作の固定例。コマンドは実行していません")
    }

    private var resultTranscript: some View {
        let parts = TerminalTranscriptPresentation(output: output, verified: state == .correct || state == .completed)
        return VStack(alignment: .leading, spacing: 10) {
            if !parts.transcript.isEmpty {
                Text(verbatim: parts.transcript)
                    .font(.system(size: codeSize, design: .monospaced))
                    .foregroundStyle(shellText)
                    .lineSpacing(4)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if let note = parts.verification {
                VStack(alignment: .leading, spacing: 5) {
                    Label("模擬確認", systemImage: "checkmark.circle")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(promptColor)
                    Text(verbatim: note)
                        .font(.subheadline)
                        .foregroundStyle(shellText)
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(toolbarBackground, in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(shellBorder))
            }
        }
    }

    private var header: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .center, spacing: 10) {
                terminalTitle
                Spacer(minLength: 10)
                statusBadge
            }
            VStack(alignment: .leading, spacing: 8) {
                terminalTitle
                statusBadge
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(toolbarBackground)
    }

    private var terminalTitle: some View {
        HStack(spacing: 8) {
            Label(isTypedInput ? "演習端末" : "操作例", systemImage: isTypedInput ? "terminal" : "doc.text")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(shellText)
            Text(isTypedInput ? "模擬" : "未実行")
                .font(.caption2.monospaced().weight(.medium))
                .foregroundStyle(promptColor)
                .padding(.vertical, 3)
                .padding(.horizontal, 6)
                .background(promptColor.opacity(0.12), in: Capsule())
                .accessibilityHidden(true)
        }
        .fixedSize(horizontal: true, vertical: false)
    }

    private var statusBadge: some View {
        Label(status.title, systemImage: status.icon)
            .font(.caption.weight(.medium))
            .foregroundStyle(status.color)
            .accessibilityLabel("状態：\(status.title)")
            .fixedSize(horizontal: true, vertical: false)
    }

    private var commandLine: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(isTypedInput ? "$" : "例")
                .font(.system(size: codeSize, weight: .semibold, design: .monospaced))
                .foregroundStyle(promptColor)
                .accessibilityHidden(true)
            if input.isEmpty {
                Text(isTypedInput ? "入力欄にコマンドを入力" : "選択肢からコマンドを選択")
                    .font(.subheadline)
                    .foregroundStyle(mutedText)
            } else if state != .waiting {
                // After execution, a wrapped command is reviewable without
                // discovering a hidden horizontal scroll gesture.
                Text(verbatim: input)
                    .font(.system(size: codeSize, weight: .medium, design: .monospaced))
                    .foregroundStyle(shellText)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityLabel(isTypedInput ? "模擬実行したコマンド" : "選択した操作の例")
                    .accessibilityValue(input)
            } else {
                ScrollView(.horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(verbatim: input)
                            .font(.system(size: codeSize, weight: .medium, design: .monospaced))
                            .foregroundStyle(shellText)
                            .textSelection(.enabled)
                            .fixedSize(horizontal: true, vertical: false)
                    }
                }
                .accessibilityLabel(isTypedInput ? "入力したコマンド" : "選択したコマンド")
                .accessibilityValue(input)
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(isTypedInput ? Color.black.opacity(0.18) : ModernTheme.bgSubtle, in: RoundedRectangle(cornerRadius: 8))
    }
}

/// Separate only the final, explicit fixture annotation. Preserve arbitrary
/// output and partial/in-progress text without guessing which lines are prose.
/// The raw string remains the terminal's accessibility value.
struct TerminalTranscriptPresentation {
    let transcript: String
    let verification: String?

    init(output: String, verified: Bool) {
        let marker = "\n[模擬確認] "
        if verified, let range = output.range(of: marker, options: .backwards) {
            let note = String(output[range.upperBound...])
            if !note.isEmpty && !note.contains("\n") {
                transcript = String(output[..<range.lowerBound])
                verification = note
                return
            }
        }
        transcript = output
        verification = nil
    }
}
