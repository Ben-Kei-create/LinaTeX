import SwiftUI

// MARK: - Statistics View

struct StatisticsView: View {
    @ObservedObject var vm: AppViewModel

    var body: some View {
        ZStack {
            ModernTheme.backgroundGradient.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Header
                    VStack(alignment: .leading, spacing: 6) {
                        Text("学習統計")
                            .font(ModernFont.displayMedium)
                            .foregroundColor(ModernTheme.textPrimary)
                        Text("あなたの進捗を確認しましょう")
                            .font(ModernFont.bodyMedium)
                            .foregroundColor(ModernTheme.textSecondary)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)

                    // Hero Progress Card
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("全体進捗")
                                    .font(ModernFont.labelMedium)
                                    .foregroundColor(ModernTheme.terminalSecondary)
                                Text(String(format: "%.1f%%", vm.totalProgress() * 100))
                                    .font(ModernFont.displayLarge)
                                    .foregroundColor(ModernTheme.terminalMint)
                            }
                            Spacer()
                            Image(systemName: "chart.line.uptrend.xyaxis")
                                .font(.system(size: 32))
                                .foregroundColor(ModernTheme.terminalSecondary)
                                .accessibilityHidden(true)
                        }

                        ProgressBarView(
                            progress: vm.totalProgress(),
                            tint: ModernTheme.terminalMint,
                            track: ModernTheme.terminalSecondary.opacity(0.25)
                        )

                        Text("\(vm.completedLessons.count) / \(vm.courses.reduce(0) { $0 + $1.totalLessons }) レッスン完了")
                            .font(ModernFont.bodySmall)
                            .foregroundColor(ModernTheme.terminalSecondary)
                        Text("完了までの日数：未計測")
                            .font(ModernFont.captionSmall)
                            .foregroundColor(ModernTheme.terminalSecondary)
                    }
                    .padding(20)
                    .background(
                        RoundedRectangle(cornerRadius: 20)
                            .fill(ModernTheme.terminalInk)
                    )
                    .shadow(color: ModernTheme.secondary.opacity(0.25), radius: 16, x: 0, y: 6)
                    .padding(.horizontal, 20)

                    reasoningEvidenceCard

                    // Course Progress
                    VStack(alignment: .leading, spacing: 12) {
                        Text("コース別進捗")
                            .font(ModernFont.headlineMedium)
                            .foregroundColor(ModernTheme.textPrimary)

                        VStack(spacing: 12) {
                            ForEach(vm.courses, id: \.id) { course in
                                ProgressRow(
                                    title: course.title,
                                    progress: vm.progressInCourse(course),
                                    color: course.level.modernColor,
                                    emoji: course.emoji
                                )
                            }
                        }
                    }
                    .padding(20)
                    .background(
                        RoundedRectangle(cornerRadius: 18)
                            .fill(ModernTheme.bgCard)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(ModernTheme.border, lineWidth: 1)
                    )
                    .shadow(color: ModernTheme.shadowColor, radius: 10, x: 0, y: 3)
                    .padding(.horizontal, 20)

                    // Measurement scope
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(spacing: 10) {
                            ZStack {
                                Circle()
                                    .fill(ModernTheme.accentSoft)
                                    .frame(width: 36, height: 36)
                                Image(systemName: "checklist")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(ModernTheme.accent)
                            }

                            Text("記録からわかること")
                                .font(ModernFont.headlineMedium)
                                .foregroundColor(ModernTheme.textPrimary)

                            Spacer()
                        }

                        VStack(spacing: 12) {
                            ProfileStat(
                                icon: "target",
                                label: "全体の正答率・得意／苦手",
                                value: "未計測：一部の判断問題のみを記録しています。",
                                color: ModernTheme.primary
                            )
                            ProfileStat(
                                icon: "clock",
                                label: "学習スタイル・ペース",
                                value: "未計測：完了数だけでは判断できません。",
                                color: ModernTheme.secondary
                            )
                            ProfileStat(
                                icon: "list.bullet.rectangle",
                                label: "次の学習",
                                value: RecommendationEngine.getRecommendation(vm)?.reason
                                    ?? "未完了のレッスンはありません。コース一覧から復習できます。",
                                color: ModernTheme.primary
                            )
                        }
                    }
                    .padding(20)
                    .background(
                        RoundedRectangle(cornerRadius: 18)
                            .fill(ModernTheme.bgCard)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(ModernTheme.border, lineWidth: 1)
                    )
                    .shadow(color: ModernTheme.shadowColor, radius: 10, x: 0, y: 3)
                    .padding(.horizontal, 20)

                    Spacer(minLength: 30)
                }
            }
        }
        .onAppear {
            vm.updateLearningProfile()
            vm.updatePersonalizedRecommendation()
        }
    }
    private var reasoningEvidenceCard: some View {
        let evidence = vm.reasoningEvidenceSummary
        return VStack(alignment: .leading, spacing: 14) {
            Label("実践の判断問題", systemImage: "lightbulb")
                .font(ModernFont.headlineMedium)
                .foregroundColor(ModernTheme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text("対象：シナリオで理由を公開した判断問題だけ。繰り返し回答しても初回の結果は変わりません。")
                .font(ModernFont.bodySmall)
                .foregroundColor(ModernTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            ProfileStat(icon: "list.number", label: "記録のある問い",
                        value: "\(evidence.measured) / \(evidence.eligible) 問",
                        color: ModernTheme.primary)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("reasoning-evidence-coverage")
            ProfileStat(icon: "target", label: "初回の正解",
                        value: evidence.measured == 0 ? "未計測（回答の公開後に記録）" : "\(evidence.firstCorrect) / \(evidence.measured) 問",
                        color: ModernTheme.primary)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("reasoning-evidence-first")
            ProfileStat(icon: "arrow.counterclockwise", label: "初回誤答後に正解",
                        value: evidence.initialIncorrect == 0 ? "対象なし（初回誤答の記録がない）" : "\(evidence.laterCorrect) / \(evidence.initialIncorrect) 問",
                        color: ModernTheme.secondary)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("reasoning-evidence-reconsidered")
            if evidence.unresolved > 0 {
                Divider()
                Text("復習の候補：正解がまだ記録されていない \(evidence.unresolved) 問")
                    .font(ModernFont.bodyEmphasizedSmall)
                    .foregroundColor(ModernTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(evidence.unresolvedLessons, id: \.self) { title in
                    Label(title, systemImage: "book")
                        .font(ModernFont.bodySmall)
                        .foregroundColor(ModernTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Text("コマンド入力・ガイド・クイズの正答率、理解度、学習完了数とは別の記録です。後の正解には別の日の復習も含みます。")
                .font(ModernFont.captionSmall)
                .foregroundColor(ModernTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(20)
        .background(RoundedRectangle(cornerRadius: 18).fill(ModernTheme.bgCard))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(ModernTheme.border, lineWidth: 1))
        .padding(.horizontal, 20)
        .accessibilityElement(children: .contain)
    }
}

// MARK: - Progress Row

struct ProgressRow: View {
    let title: String
    let progress: Double
    let color: Color
    var emoji: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                if let emoji = emoji {
                    Text(emoji)
                        .font(.system(size: 18))
                }
                Text(title)
                    .font(ModernFont.bodyEmphasizedSmall)
                    .foregroundColor(ModernTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
                Text("\(Int(progress * 100))%")
                    .font(ModernFont.labelLarge)
                    .foregroundColor(color)
            }

            ProgressBarView(
                progress: progress,
                tint: color,
                track: ModernTheme.bgSubtle
            )
        }
    }
}

// MARK: - Profile Stat

struct ProfileStat: View {
    let icon: String
    let label: String
    let value: String
    let color: Color

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.12))
                    .frame(width: 32, height: 32)
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(color)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(ModernFont.captionSmall)
                    .foregroundColor(ModernTheme.textTertiary)
                Text(value)
                    .font(ModernFont.bodyEmphasizedSmall)
                    .foregroundColor(ModernTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()
        }
    }
}

#Preview {
    StatisticsView(vm: AppViewModel())
}
