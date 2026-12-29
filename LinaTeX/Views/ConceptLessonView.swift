import SwiftUI

// MARK: - Concept Lesson View

struct ConceptLessonView: View {
    let concept: ConceptLesson
    var course: Course? = nil

    var accentColor: Color {
        course?.level.modernColor ?? ModernTheme.primary
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(concept.headline)
                .font(ModernFont.headlineLarge)
                .foregroundColor(ModernTheme.textPrimary)
                .padding(.horizontal, 20)

            VStack(alignment: .leading, spacing: 16) {
                ForEach(Array(concept.sections.enumerated()), id: \.element.id) { index, section in
                    VStack(alignment: .leading, spacing: 10) {
                        Text(section.heading)
                            .font(ModernFont.headlineSmall)
                            .foregroundColor(ModernTheme.textPrimary)

                        Text(section.body)
                            .font(ModernFont.bodyMedium)
                            .foregroundColor(ModernTheme.textPrimary)
                            .lineSpacing(6)

                        if let code = section.codeSample {
                            CodeBlock(text: code, accent: accentColor)
                        }

                        if let tip = section.tip {
                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: "lightbulb.fill")
                                    .font(.system(size: 14))
                                    .foregroundColor(ModernTheme.warning)
                                Text(tip)
                                    .font(ModernFont.bodySmall)
                                    .foregroundColor(ModernTheme.textPrimary)
                                    .lineSpacing(4)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(ModernTheme.warningSoft.opacity(0.5))
                            )
                        }
                    }

                    if index < concept.sections.count - 1 {
                        Divider()
                            .padding(.vertical, 4)
                    }
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(ModernTheme.bgCard)
            )
            .shadow(color: ModernTheme.shadowColor, radius: 12, x: 0, y: 4)
            .padding(.horizontal, 20)
        }
    }
}

// MARK: - Code Block

struct CodeBlock: View {
    let text: String
    var accent: Color = ModernTheme.primary

    init(text: String, accent: Color = ModernTheme.primary) {
        self.text = text
        self.accent = accent
    }

    init(code: String, accent: Color = TerminalTheme.greenPrimary) {
        self.text = code
        self.accent = accent
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("COMMAND / EXAMPLE", systemImage: "terminal")
                .font(.caption2.monospaced().weight(.medium))
                .foregroundStyle(ModernTheme.terminalSecondary)
                .accessibilityHidden(true)
            ScrollView(.horizontal) {
                Text(verbatim: text)
                    .font(ModernFont.codeMedium)
                    .foregroundStyle(ModernTheme.codeText)
                    .textSelection(.enabled)
                    .lineSpacing(4)
                    .fixedSize(horizontal: true, vertical: false)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ModernTheme.codeBg, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(ModernTheme.terminalMint.opacity(0.18), lineWidth: 1))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("コマンドの例")
    }
}
