import SwiftUI

// MARK: - Home View

struct HomeView: View {
    @ObservedObject var vm: AppViewModel
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize: DynamicTypeSize

    var totalCompleted: Int { vm.completedLessons.count }
    var totalLessons: Int { vm.courses.reduce(0) { $0 + $1.totalLessons } }
    private var totalProgress: Double {
        let value = vm.totalProgress()
        return value.isFinite ? max(0, min(1, value)) : 0
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    identity
                    if dynamicTypeSize == .accessibility5 {
                        // The completed lesson's reward should be visible near
                        // the top even when the next lesson title spans many lines.
                        maximumTextProgressOverview
                        firstPracticalEntry
                        nextLesson
                        maximumTextProgressDetails
                        tagline
                    } else {
                        firstPracticalEntry
                        nextLesson
                        progressSummary
                    }
                    toolkit
                    courseList
                }
                .frame(maxWidth: 680)
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 28)
                .frame(maxWidth: .infinity)
            }
            .background(ModernTheme.bgPrimary)
            .accessibilityIdentifier("home-scroll")
            AdBannerView()
        }
        .background(ModernTheme.bgPrimary.ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
    }

    private var identity: some View {
        VStack(alignment: .leading, spacing: 7) {
            if dynamicTypeSize == .accessibility5 {
                // The wordmark is decorative branding, not lesson content.
                // Keep the whole name readable without the competing icon.
                Text("LinaTeX")
                    .font(.system(.title, design: .monospaced).weight(.heavy))
                    .foregroundColor(ModernTheme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
            } else {
                HStack(spacing: 10) {
                    Image(systemName: "terminal.fill")
                        .font(.system(.title2, design: .monospaced).weight(.bold))
                        .foregroundColor(ModernTheme.primary)
                        .accessibilityHidden(true)
                    Text("LinaTeX")
                        .font(.system(.largeTitle, design: .monospaced).weight(.heavy))
                        .foregroundColor(ModernTheme.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 0)
                }
                tagline
            }
        }
    }

    private var tagline: some View {
        Text("Linuxを、手を動かしながら学ぶ。")
            .font(.subheadline)
            .foregroundColor(ModernTheme.textSecondary)
    }

    @ViewBuilder
    private var firstPracticalEntry: some View {
        if let first = vm.firstPracticalLesson() {
            VStack(alignment: .leading, spacing: 12) {
                Text("はじめてのターミナル")
                    .font(.title2.bold())
                    .foregroundColor(ModernTheme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("同じ名前のメモが別のフォルダにもある。編集前に、今いる場所を確かめる方法から学びましょう。")
                    .font(.body)
                    .foregroundColor(ModernTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Button {
                    vm.navigateToLesson(first.lesson, in: first.course)
                } label: {
                    Label("最初のコマンドを学ぶ", systemImage: "terminal")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.borderedProminent)
                .tint(ModernTheme.primary)
                .accessibilityIdentifier("home-first-practical")
                Text("実際の入力を試せます · 目安 \(first.lesson.estimatedMinutes)分")
                    .font(.caption)
                    .foregroundColor(ModernTheme.textSecondary)
                Divider()
            }
        }
    }

    private var nextLesson: some View {
        Group {
            if let next = vm.nextUncompletedLesson() {
                ContinueLearningCard(lesson: next.lesson, course: next.course, vm: vm)
            } else {
                VStack(alignment: .leading, spacing: 14) {
                    Label("学習の記録", systemImage: "checkmark.seal")
                        .font(.headline)
                        .foregroundColor(ModernTheme.primary)
                    Text("コース一覧から復習したいレッスンを選びましょう。")
                        .font(.body)
                        .foregroundColor(ModernTheme.textPrimary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .modernCard()
            }
        }
    }

    private var progressSummary: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                Text("学習の進捗")
                    .font(.headline)
                    .foregroundColor(ModernTheme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Text("\(Int(totalProgress * 100))%")
                    .font(.title2.monospacedDigit().weight(.bold))
                    .foregroundColor(ModernTheme.primary)
            }
            ProgressBarView(progress: totalProgress, height: 6)
            Text("\(totalCompleted) / \(totalLessons) レッスン完了")
                .font(.subheadline)
                .foregroundColor(ModernTheme.textSecondary)
            if vm.legacyCompletionCount > 0 {
                Text("以前の学習記録 \(vm.legacyCompletionCount)件は保持しています。旧版のIDのため単元への対応ができません。")
                    .font(.caption)
                    .foregroundColor(ModernTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Divider().overlay(ModernTheme.borderLight)
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 14) {
                    streakStat
                    todayStat
                    xpStat
                    measurementStat
                }
            } else {
                LazyVGrid(columns: [GridItem(.flexible(), alignment: .leading), GridItem(.flexible(), alignment: .leading)], alignment: .leading, spacing: 16) {
                    streakStat
                    todayStat
                    xpStat
                    measurementStat
                }
            }
        }
        .modernCard(padding: 18, cornerRadius: 16)
    }

    private var maximumTextProgressOverview: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("学習の進捗")
                .font(.headline)
                .foregroundColor(ModernTheme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            xpStat
            Divider().overlay(ModernTheme.borderLight)
            Text("\(totalCompleted) / \(totalLessons) レッスン完了")
                .font(.subheadline)
                .foregroundColor(ModernTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Text("\(Int(totalProgress * 100))%")
                .font(.title2.monospacedDigit().weight(.bold))
                .foregroundColor(ModernTheme.primary)
            ProgressBarView(progress: totalProgress, height: 6)
        }
        .modernCard(padding: 18, cornerRadius: 16)
    }

    private var maximumTextProgressDetails: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("学習の記録")
                .font(.headline)
                .foregroundColor(ModernTheme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            streakStat
            todayStat
            measurementStat
            if vm.legacyCompletionCount > 0 {
                Text("以前の学習記録 \(vm.legacyCompletionCount)件は保持しています。旧版のIDのため単元への対応ができません。")
                    .font(.caption)
                    .foregroundColor(ModernTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .modernCard(padding: 18, cornerRadius: 16)
    }

    private var streakStat: some View {
        stat(label: "継続", value: "\(vm.streak)日", icon: "flame")
    }

    private var todayStat: some View {
        stat(label: "今回の記録", value: "\(vm.todayLessonsCompleted)件・目安\(vm.todayEstimatedMinutes)分", icon: "calendar")
    }

    private var xpStat: some View {
        stat(label: "獲得ポイント", value: "\(vm.totalXP) XP", icon: "star")
            .accessibilityIdentifier("home-xp-stat")
    }

    private var measurementStat: some View {
        stat(label: "正解率", value: "未計測", icon: "target")
            .accessibilityIdentifier("home-accuracy-stat")
    }

    private func stat(label: String, value: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Label(label, systemImage: icon)
                .font(.caption)
                .foregroundColor(ModernTheme.textSecondary)
            Text(value)
                .font(.headline.monospacedDigit())
                .foregroundColor(ModernTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    private var toolkit: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("学習ツール")
                .font(.headline)
                .foregroundColor(ModernTheme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: dynamicTypeSize.isAccessibilitySize ? 1 : 2), spacing: 10) {
                Button { vm.navigateToCommandDictionary() } label: {
                    toolTile("コマンド辞典", icon: "book")
                }
                .accessibilityIdentifier("home-dictionary")
                Button {
                    if let random = vm.randomUncompletedLesson() {
                        vm.navigateToLesson(random.lesson, in: random.course)
                    }
                } label: {
                    toolTile("ランダム", icon: "shuffle")
                }
                .disabled(vm.nextUncompletedLesson() == nil)
                NavigationLink(destination: AchievementsView(vm: vm)) {
                    toolTile("アチーブメント", icon: "trophy")
                }
                NavigationLink(destination: StatisticsView(vm: vm)) {
                    toolTile("統計情報", icon: "chart.bar")
                }
                .accessibilityIdentifier("home-statistics")
            }
            .buttonStyle(.plain)
        }
    }

    private func toolTile(_ title: String, icon: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.body.weight(.semibold))
                .foregroundColor(ModernTheme.primary)
                .accessibilityHidden(true)
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(ModernTheme.textPrimary)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .frame(minHeight: 48)
        .padding(.horizontal, 12)
        .background(ModernTheme.bgCard, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(ModernTheme.border, lineWidth: 1))
        .contentShape(Rectangle())
    }

    private var courseList: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("コース一覧")
                    .font(.title3.weight(.bold))
                    .foregroundColor(ModernTheme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Text("\(vm.courses.count)コース")
                    .font(.caption)
                    .foregroundColor(ModernTheme.textSecondary)
            }
            LazyVStack(spacing: 10) {
                ForEach(vm.courses) { course in
                    Button { vm.navigateToCourse(course) } label: {
                        CourseCard(course: course, vm: vm)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

// MARK: - Primary lesson entry

private struct ContinueLearningCard: View {
    let lesson: Lesson
    let course: Course
    @ObservedObject var vm: AppViewModel
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Button { vm.navigateToLesson(lesson, in: course) } label: {
            VStack(alignment: .leading, spacing: 14) {
                if dynamicTypeSize == .accessibility5 {
                    Text("次の学習")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(ModernTheme.terminalMint)
                } else {
                    Label("次の学習", systemImage: "terminal")
                        .font(.caption.weight(.semibold))
                        .foregroundColor(ModernTheme.terminalMint)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(dynamicTypeSize == .accessibility5 ? course.title : "\(course.title) · 目安\(lesson.estimatedMinutes)分")
                        .font(.subheadline)
                        .foregroundColor(ModernTheme.terminalSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(lesson.title)
                        .font(.title2.weight(.bold))
                        .foregroundColor(.white)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                HStack(spacing: 8) {
                    Text(vm.completedLessons.isEmpty ? "学習を始める" : "続きから学ぶ")
                        .font(.body.weight(.semibold))
                    Spacer()
                    Image(systemName: "arrow.right")
                }
                .foregroundColor(ModernTheme.terminalInk)
                .padding(14)
                .frame(minHeight: 48)
                .background(ModernTheme.terminalMint, in: RoundedRectangle(cornerRadius: 10))
            }
            .padding(20)
            .background(ModernTheme.terminalInk, in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(ModernTheme.terminalMint.opacity(0.25), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint("レッスンを開きます")
    }
}

// MARK: - Progress Bar (Reusable)

struct ProgressBarView: View {
    let progress: Double
    var tint: Color = ModernTheme.primary
    var track: Color = ModernTheme.bgSubtle
    var height: CGFloat = 8

    private var fraction: Double {
        guard progress.isFinite else { return 0 }
        return max(0, min(1, progress))
    }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(track)
                Capsule()
                    .fill(tint)
                    .frame(width: max(0, geo.size.width * fraction))
            }
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

// MARK: - Course Card

struct CourseCard: View {
    let course: Course
    @ObservedObject var vm: AppViewModel

    var progress: Double {
        let value = vm.progressInCourse(course)
        return value.isFinite ? max(0, min(1, value)) : 0
    }
    var completedLessons: Int {
        course.chapters.reduce(0) { total, chapter in
            total + chapter.lessons.filter { vm.isLessonCompleted($0) }.count
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: course.level.modernSymbol)
                    .font(.title3.weight(.semibold))
                    .foregroundColor(ModernTheme.primary)
                    .frame(width: 44, height: 44)
                    .background(ModernTheme.primarySoft, in: RoundedRectangle(cornerRadius: 10))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(course.level.japanese)
                        .font(.caption.weight(.semibold))
                        .foregroundColor(ModernTheme.primary)
                    Text(course.title)
                        .font(.headline)
                        .foregroundColor(ModernTheme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(course.subtitle)
                        .font(.subheadline)
                        .foregroundColor(ModernTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Image(systemName: progress >= 1 ? "checkmark.circle.fill" : "chevron.right")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(progress >= 1 ? ModernTheme.success : ModernTheme.textSecondary)
                    .accessibilityHidden(true)
            }
            ProgressBarView(progress: progress, height: 5)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    Text("\(completedLessons) / \(course.totalLessons) レッスン")
                    Spacer(minLength: 0)
                    Text("\(course.estimatedMinutes)分")
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(completedLessons) / \(course.totalLessons) レッスン")
                    Text("\(course.estimatedMinutes)分")
                }
            }
            .font(.caption.monospacedDigit())
            .foregroundColor(ModernTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .modernCard(padding: 16, cornerRadius: 14)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(course.title)、\(course.level.japanese)")
        .accessibilityValue("\(completedLessons)個完了、全\(course.totalLessons)レッスン、進捗\(Int(progress * 100))%")
        .accessibilityHint("コースの詳細を表示します")
    }
}
