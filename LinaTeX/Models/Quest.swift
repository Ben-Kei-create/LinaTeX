import Foundation
import SwiftUI
import CryptoKit

// MARK: - Top-Level Models

enum CourseLevel: String, CaseIterable, Identifiable {
    case basics = "BASICS"
    case standard = "STANDARD"
    case advanced = "ADVANCED"
    case expert = "EXPERT"

    var id: String { rawValue }

    var japanese: String {
        switch self {
        case .basics: return "基礎"
        case .standard: return "標準"
        case .advanced: return "実務応用"
        case .expert: return "専門級"
        }
    }

    var gradient: [Color] {
        switch self {
        case .basics:   return [Color(hex: 0x00FF41), Color(hex: 0x00AA33)]
        case .standard: return [Color(hex: 0x00DD33), Color(hex: 0x00AA22)]
        case .advanced: return [Color(hex: 0x00FF99), Color(hex: 0x00CC55)]
        case .expert:   return [Color(hex: 0xFF00FF), Color(hex: 0xCC00AA)]
        }
    }

    var mainColor: Color {
        switch self {
        case .basics:   return Color(hex: 0x00FF41)
        case .standard: return Color(hex: 0x00DD33)
        case .advanced: return Color(hex: 0x00FF99)
        case .expert:   return Color(hex: 0xFF00FF)
        }
    }
}

struct Course: Identifiable, Hashable, Equatable {
    let id = UUID()
    let level: CourseLevel
    let title: String
    let subtitle: String
    let description: String
    let emoji: String
    let estimatedMinutes: Int
    let chapters: [Chapter]

    var totalLessons: Int { chapters.reduce(0) { $0 + $1.lessons.count } }

    static func == (lhs: Course, rhs: Course) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

struct Chapter: Identifiable, Hashable, Equatable {
    let id = UUID()
    let number: Int
    let title: String
    let summary: String
    let lessons: [Lesson]

    static func == (lhs: Chapter, rhs: Chapter) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

struct Lesson: Identifiable, Hashable, Equatable {
    // Persist a deterministic identity across launches. When renaming a lesson,
    // pass its previous title as stableKey so saved learning history stays linked.
    let id: UUID
    let title: String
    let emoji: String
    let estimatedMinutes: Int
    let content: LessonContent
    let difficulty: Int // 1-5 scale (default: 2)

    init(title: String, emoji: String, estimatedMinutes: Int, content: LessonContent, difficulty: Int = 2, stableKey: String? = nil) {
        self.id = Self.stableID(for: stableKey ?? title)
        self.title = title
        self.emoji = emoji
        self.estimatedMinutes = estimatedMinutes
        self.content = content
        self.difficulty = difficulty
    }

    static func stableID(for key: String) -> UUID {
        let namespace = "linatex.lesson.v1:"
        var bytes = Array(SHA256.hash(data: Data((namespace + key.precomposedStringWithCanonicalMapping).utf8)).prefix(16))
        // RFC 9562 custom (v8) UUID using the SHA-256-derived bytes.
        bytes[6] = (bytes[6] & 0x0f) | 0x80
        bytes[8] = (bytes[8] & 0x3f) | 0x80
        return UUID(uuid: (bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
                           bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]))
    }

    static func == (lhs: Lesson, rhs: Lesson) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

// MARK: - Lesson Content Variants

enum LessonContent {
    case concept(ConceptLesson)
    case quest(QuestLesson)
    case scenario(ScenarioLesson)
    case quiz(QuizLesson)

    var typeLabel: String {
        switch self {
        case .concept:  return "READ"
        case .quest:    return "QUEST"
        case .scenario: return "SCENARIO"
        case .quiz:     return "QUIZ"
        }
    }

    var typeIcon: String {
        switch self {
        case .concept:  return "book.fill"
        case .quest:    return "target"
        case .scenario: return "flag.fill"
        case .quiz:     return "questionmark.circle.fill"
        }
    }
}

// MARK: - Learning Content

struct LearningMaterial {
    let title: String
    let description: String
    let content: String
    let sections: [LearningSection]
}

struct LearningSection {
    let heading: String
    let body: String
    let example: String?
    let tip: String?
}

struct DiagramContent {
    let title: String
    let ascii: String
    let explanation: String
}

struct ConceptLesson {
    let headline: String
    let sections: [ConceptSection]
}

struct ConceptSection: Identifiable {
    let id = UUID()
    let heading: String
    let body: String
    let codeSample: String?
    let tip: String?
}

struct QuestLesson {
    let scenario: String
    let prompt: String
    let hint: String
    let answer: String
    let options: [CommandOption]
    let simulatedOutput: String
    let successMessage: String
}

struct CommandOption: Identifiable {
    let id = UUID()
    let label: String
    let command: String
    let icon: String
}

struct ScenarioLesson {
    let setup: String
    let goal: String
    let steps: [ScenarioStep]
    let finaleMessage: String
}

struct ScenarioStep: Identifiable {
    let id = UUID()
    let prompt: String
    let hint: String
    let answer: String
    let options: [CommandOption]
    let simulatedOutput: String
}

struct QuizLesson {
    let questions: [QuizQuestion]
}

struct QuizQuestion: Identifiable {
    let id = UUID()
    let question: String
    let choices: [String]
    let correctIndex: Int
    let explanation: String
}

// MARK: - Terminal Theme Colors
struct TerminalTheme {
    static let bgPrimary = Color.black
    static let bgSecondary = Color(red: 0.03, green: 0.03, blue: 0.03)
    static let bgTertiary = Color(red: 0.08, green: 0.08, blue: 0.08)
    static let greenPrimary = Color(hex: 0x00FF41)
    static let greenSecondary = Color(hex: 0x00DD33)
    static let greenTertiary = Color(hex: 0x00FF99)
    static let bluePrimary = Color(hex: 0x3B82F6)
    static let emeraldPrimary = Color(hex: 0x10B981)
    static let emeraldSoft = Color(hex: 0xD1FAE5)
    static let textPrimary = Color.white
    static let textSecondary = Color(hex: 0xB0B0B0)
    static let textTertiary = Color(hex: 0x808080)
    static let textOnAccent = Color.white
    static let borderColor = Color(hex: 0x00FF41, alpha: 0.2)
    static let accentRed = Color(hex: 0xFF4444)
    static let accentYellow = Color(hex: 0xFFAA00)
    static let buttonRadius: CGFloat = 10
    // Terminal display colors
    static let terminalBackground = Color(hex: 0x1E293B)
    static let terminalText = Color(hex: 0x10B981)
    static let terminalMuted = Color(hex: 0x64748B)
}

// MARK: - Color helper

extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        self.init(
            .sRGB,
            red:   Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8)  & 0xFF) / 255,
            blue:  Double( hex        & 0xFF) / 255,
            opacity: alpha
        )
    }
}
