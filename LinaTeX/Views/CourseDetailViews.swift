import SwiftUI

// MARK: - Course Detail View

/// The next entry is based solely on completion in this course, not a
/// guessed ability level or the global next lesson.
struct CourseStudyOverview {
    let completedCount: Int
    let totalLessons: Int
    let nextLesson: Lesson?

    init(course: Course, completedIDs: Set<UUID>) {
        let lessons = course.chapters.flatMap(\.lessons)
        totalLessons = lessons.count
        completedCount = lessons.filter { completedIDs.contains($0.id) }.count
        nextLesson = lessons.first { !completedIDs.contains($0.id) }
    }
}


struct CourseDetailView: View {
    let course: Course
    @ObservedObject var vm: AppViewModel
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var overview: CourseStudyOverview {
        CourseStudyOverview(course: course, completedIDs: vm.completedLessons)
    }

    var progress: Double {
        let value = vm.progressInCourse(course)
        return value.isFinite ? max(0, min(1, value)) : 0
    }

    var body: some View {
        ZStack {
            ModernTheme.backgroundGradient.ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                HStack {
                    Button(action: { vm.goBack() }) {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 16, weight: .semibold))
                            Text("戻る")
                                .font(ModernFont.bodyEmphasizedSmall)
                        }
                        .foregroundColor(course.level.modernColor)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .accessibilityLabel("コース一覧に戻る")
                    Spacer()
                    Text(course.level.japanese)
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(course.level.modernColor)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 6)
                .background(ModernTheme.bgCard)
                .overlay(
                    Rectangle()
                        .fill(ModernTheme.border)
                        .frame(height: 1),
                    alignment: .bottom
                )

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        // Course Hero
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(alignment: .top, spacing: 12) {
                                if !dynamicTypeSize.isAccessibilitySize {
                                    Image(systemName: course.level.modernSymbol)
                                        .font(.title2.weight(.semibold))
                                        .foregroundColor(ModernTheme.primary)
                                        .frame(width: 48, height: 48)
                                        .background(ModernTheme.primarySoft, in: RoundedRectangle(cornerRadius: 12))
                                        .accessibilityHidden(true)
                                }

                                VStack(alignment: .leading, spacing: 4) {
                                    Text(course.title)
                                        .font(ModernFont.displayMedium)
                                        .foregroundColor(ModernTheme.textPrimary)
                                        .accessibilityAddTraits(.isHeader)
                                        .fixedSize(horizontal: false, vertical: true)
                                    Text(course.subtitle)
                                        .font(ModernFont.bodyMedium)
                                        .foregroundColor(ModernTheme.textSecondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }

                            VStack(alignment: .leading, spacing: 8) {
                                ViewThatFits(in: .horizontal) {
                                    HStack(spacing: 8) {
                                        Text("\(overview.completedCount) / \(overview.totalLessons) 完了")
                                        Spacer(minLength: 0)
                                        Text("\(Int(progress * 100))%")
                                    }
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("\(overview.completedCount) / \(overview.totalLessons) 完了")
                                        Text("\(Int(progress * 100))%")
                                    }
                                }
                                .font(.subheadline.monospacedDigit().weight(.semibold))
                                .foregroundColor(ModernTheme.primary)
                                ProgressBarView(progress: progress, tint: ModernTheme.primary, track: ModernTheme.bgSubtle)
                            }

                            nextLessonAction

                            DisclosureGroup {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(course.description)
                                        .font(ModernFont.bodyMedium)
                                        .foregroundColor(ModernTheme.textSecondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                    StatBadge(icon: "clock", text: "全体の目安 \(course.estimatedMinutes)分", color: ModernTheme.primary)
                                }
                                .padding(.top, 8)
                            } label: {
                                Text("コースについて")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundColor(ModernTheme.textSecondary)
                                    .frame(minHeight: 44, alignment: .leading)
                            }
                            .tint(ModernTheme.primary)
                        }
                        .modernCard(padding: 16, cornerRadius: 16)
                        .padding(.horizontal, 20)
                        .padding(.top, 16)

                        // Chapters
                        Text("カリキュラム")
                            .font(.title3.weight(.bold))
                            .foregroundColor(ModernTheme.textPrimary)
                            .accessibilityAddTraits(.isHeader)
                            .padding(.horizontal, 20)
                        ForEach(course.chapters) { chapter in
                            ChapterSection(chapter: chapter, course: course, vm: vm)
                                .padding(.horizontal, 20)
                        }

                        Spacer(minLength: 24)
                    }
                    .frame(maxWidth: 680)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .navigationBarBackButtonHidden(true)
    }

    @ViewBuilder
    private var nextLessonAction: some View {
        if let lesson = overview.nextLesson {
            Button {
                vm.navigateToLesson(lesson, in: course)
            } label: {
                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("このコースの次の学習")
                            .font(.caption.weight(.semibold))
                        Text(lesson.title)
                            .font(.body.weight(.semibold))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 4)
                    Image(systemName: "arrow.right")
                        .font(.body.weight(.semibold))
                        .accessibilityHidden(true)
                }
                .foregroundColor(ModernTheme.onAccent)
                .padding(12)
                .frame(minHeight: 48)
                .background(ModernTheme.primary, in: RoundedRectangle(cornerRadius: 12))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("このコースの次の学習：\(lesson.title)")
            .accessibilityHint("レッスンを開きます")
            .accessibilityIdentifier("course-next-lesson")
        } else if overview.totalLessons > 0 {
            Label("全レッスン完了。下の一覧から復習できます。", systemImage: "checkmark.seal.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundColor(ModernTheme.success)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

}

// MARK: - Stat Badge

struct StatBadge: View {
    let icon: String
    let text: String
    let color: Color

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
            Text(text)
                .font(ModernFont.labelMedium)
        }
        .foregroundColor(color)
    }
}

// MARK: - Chapter Section

struct ChapterSection: View {
    let chapter: Chapter
    let course: Course
    @ObservedObject var vm: AppViewModel

    var completedCount: Int {
        chapter.lessons.filter { vm.isLessonCompleted($0) }.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 12) {
                // Chapter number badge
                ZStack {
                    Circle()
                        .fill(course.level.modernSoft)
                        .frame(width: 38, height: 38)
                    Text("\(chapter.number)")
                        .font(ModernFont.headlineMedium)
                        .foregroundColor(course.level.modernColor)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(chapter.title)
                        .font(.headline)
                        .foregroundColor(ModernTheme.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    Text(chapter.summary)
                        .font(ModernFont.bodySmall)
                        .foregroundColor(ModernTheme.textSecondary)
                         .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                if completedCount == chapter.lessons.count && chapter.lessons.count > 0 {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundColor(ModernTheme.success)
                        .font(.system(size: 22))
                } else {
                    Text("\(completedCount)/\(chapter.lessons.count)")
                        .font(ModernFont.labelMedium)
                        .foregroundColor(ModernTheme.textTertiary)
                }
            }

            LazyVStack(spacing: 8) {
                ForEach(chapter.lessons) { lesson in
                    LessonRow(lesson: lesson, course: course, vm: vm)
                }
            }
        }
        .modernCard(padding: 16, cornerRadius: 16)
    }
}

// MARK: - Lesson Row

struct LessonRow: View {
    let lesson: Lesson
    let course: Course
    @ObservedObject var vm: AppViewModel

    var isCompleted: Bool { vm.isLessonCompleted(lesson) }

    var body: some View {
        Button(action: {
            if isCompleted {
                vm.isReviewMode = true
            }
            vm.navigateToLesson(lesson, in: course)
        }) {
            HStack(spacing: 12) {
                // Lesson icon with completion indicator
                ZStack(alignment: .bottomTrailing) {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(isCompleted ? ModernTheme.successSoft : course.level.modernSoft)
                        .frame(width: 48, height: 48)

                    Text(lesson.emoji)
                        .font(.system(size: 22))
                        .opacity(isCompleted ? 0.3 : 1)

                    if isCompleted {
                        ZStack {
                            Circle()
                                .fill(ModernTheme.success)
                                .frame(width: 22, height: 22)
                            Image(systemName: "checkmark")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(ModernTheme.onAccent)
                        }
                        .offset(x: 4, y: 4)
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(lesson.title)
                            .font(ModernFont.bodyEmphasizedSmall)
                            .foregroundColor(ModernTheme.textPrimary)
                            .multilineTextAlignment(.leading)

                        if isCompleted {
                            Text("完了")
                                .font(ModernFont.captionSmall)
                                .foregroundColor(ModernTheme.success)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(ModernTheme.successSoft)
                                .cornerRadius(4)
                        }
                    }

                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 8) {
                            Label(lesson.content.typeLabel, systemImage: lesson.content.typeIcon)
                            Text("\(lesson.estimatedMinutes)分")
                            Text("難易度 \(lesson.difficulty)/5")
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            Label(lesson.content.typeLabel, systemImage: lesson.content.typeIcon)
                            Text("\(lesson.estimatedMinutes)分・難易度 \(lesson.difficulty)/5")
                        }
                    }
                    .font(.caption)
                    .foregroundColor(ModernTheme.textSecondary)

                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(ModernTheme.textTertiary)
                    .opacity(isCompleted ? 0.5 : 1)
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isCompleted ? ModernTheme.successSoft.opacity(0.3) : ModernTheme.bgSubtle.opacity(0.6))
            )
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(ModernTheme.borderLight, lineWidth: 1))
            .frame(minHeight: 64)
            .contentShape(Rectangle())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(lesson.title)
            .accessibilityValue(isCompleted ? "完了、復習できます" : "\(lesson.content.typeLabel)、\(lesson.estimatedMinutes)分、難易度\(lesson.difficulty)/5")
            .accessibilityHint("レッスンを開きます")
        }
        .buttonStyle(.plain)
    }
}
