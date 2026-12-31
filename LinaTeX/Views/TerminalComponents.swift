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

    private let shellBackground = Color(hex: 0x10191D)
    private let toolbarBackground = Color(hex: 0x1B282D)
    private let shellBorder = Color(hex: 0x31434A)
    private let shellText = Color(hex: 0xE6F0EF)
    private let mutedText = Color(hex: 0xA8BAB8)
    private let promptColor = Color(hex: 0x86E4B3)

    private var status: (title: String, icon: String, color: Color) {
        switch state {
        case .waiting:
            return ("入力待ち", "circle.dashed", mutedText)
        case .correct:
            return ("正解", "checkmark.circle.fill", promptColor)
        case .wrong:
            return ("再挑戦", "exclamationmark.circle.fill", Color(hex: 0xFFC38A))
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
                        Text("実行結果")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(mutedText)
                            .accessibilityHidden(true)

                        // Explanations are prose and transcripts are short,
                        // simulated output. Wrap long lines at every text size.
                        Text(verbatim: output)
                            .font(.system(size: codeSize, design: .monospaced))
                            .foregroundStyle(shellText)
                            .lineSpacing(4)
                            .textSelection(.enabled)
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel("実行結果")
                            .accessibilityValue(output)
                            .accessibilityIdentifier("practice-result")
                    }
                } else {
                    Text("ここにコマンドの実行結果が表示されます。")
                        .font(.footnote)
                        .foregroundStyle(mutedText)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .frame(minHeight: max(minHeight, min(panelHeight, 156)), alignment: .topLeading)
        }
        .background(shellBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(shellBorder, lineWidth: 1))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Linux演習端末。端末を模擬した学習環境です")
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
            Label("演習端末", systemImage: "terminal")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(shellText)
            Text("SIM")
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
            Text("$")
                .font(.system(size: codeSize, weight: .semibold, design: .monospaced))
                .foregroundStyle(promptColor)
                .accessibilityHidden(true)
            if input.isEmpty {
                Text(isTypedInput ? "コマンドを入力" : "コマンドを選択")
                    .font(.subheadline)
                    .foregroundStyle(mutedText)
                if state == .waiting { CursorView() }
            } else {
                ScrollView(.horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(verbatim: input)
                            .font(.system(size: codeSize, weight: .medium, design: .monospaced))
                            .foregroundStyle(shellText)
                            .textSelection(.enabled)
                            .fixedSize(horizontal: true, vertical: false)
                        if state == .waiting { CursorView() }
                    }
                }
                .accessibilityLabel(isTypedInput ? "入力したコマンド" : "選択したコマンド")
                .accessibilityValue(input)
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.black.opacity(0.18), in: RoundedRectangle(cornerRadius: 8))
    }
}

/// A quiet cursor: no flashing for reduced-motion users.
struct CursorView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .body) private var cursorHeight: CGFloat = 14

    var body: some View {
        Rectangle()
            .fill(Color(hex: 0x86E4B3))
            .frame(width: 7, height: cursorHeight)
            .opacity(reduceMotion ? 0.65 : 0.9)
            .accessibilityHidden(true)
    }
}
