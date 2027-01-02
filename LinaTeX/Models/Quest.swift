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
    // Opt-in: other existing quests keep their original choice-based practice.
    var typedPractice: (any TypedPractice)? = nil
    var copyPractice: CopyPractice? { typedPractice as? CopyPractice }
}

/// Instructor-written, illustrative example, separate from graded practice fixtures.
struct TeachingWorkedExample {
    let explanation: String
    let before: String
    let command: String
    let after: String
    let interpretation: String
    let caution: String?

    init(_ explanation: String, _ before: String, _ command: String, _ after: String,
         _ interpretation: String, _ caution: String? = nil) {
        self.explanation = explanation
        self.before = before
        self.command = command
        self.after = after
        self.interpretation = interpretation
        self.caution = caution
    }
}

// A narrow per-exercise contract, never an interpreter or a filesystem interface.
protocol TypedPractice {
    var command: String { get }
    var inputStructure: String { get }
    var reflectionPrompt: String { get }
    var reflectionExplanation: String { get }
    var simulatedOutput: String { get }
    func errorMessage(for input: String) -> String?
}

extension TypedPractice {
    func simulatedOutput(for input: String) -> String {
        simulatedOutput.replacingOccurrences(of: "$ \(command)\n", with: "$ \(normalizedCommandLine(input))\n")
    }
}

/// A diagram of the same bounded fixture used for terminal output.
struct FileTransferDiagram {
    struct Slot: Equatable {
        let role: String
        let path: String
        let exists: Bool
        /// Nil means this exercise does not verify the file contents.
        let content: String?
    }
    let operation: String
    let before: [Slot]
    let after: [Slot]
    let sourceRemains: Bool
    let evidence: String
}

/// Local teaching exercise, not a shell parser or a filesystem API.
/// Only the two plain filenames shown in the exercise are accepted.
struct CopyPractice: TypedPractice {
    var inputStructure: String { "コマンド → コピー元 → コピー先" }
    var reflectionPrompt: String { "コピー元とコピー先の順序を逆にすると、何が起きそうですか？ 実行後に何を確認すれば、元の内容を残せたと判断できるでしょう？" }
    var reflectionExplanation: String { "コピー元は今あるファイル、コピー先は新しく作る控えです。順序を逆にすれば存在しないファイルを元にしようとします。実践ではファイル名と両方の内容を確認してみましょう。" }
    let source: String
    let destination: String

    var command: String { "cp \(source) \(destination)" }

    // A tiny deterministic fixture illustrates the before/after state without touching disk.
    private var initialFiles: [String: String] { [source: "mode=development"] }
    private var copiedFiles: [String: String] {
        var files = initialFiles
        files[destination] = files[source]
        return files
    }
    var transferDiagram: FileTransferDiagram {
        func slots(_ files: [String: String]) -> [FileTransferDiagram.Slot] {
            [("コピー元", source), ("コピー先", destination)].map { item in
                .init(role: item.0, path: item.1, exists: files[item.1] != nil, content: files[item.1])
            }
        }
        return FileTransferDiagram(operation: "コピー（cp）", before: slots(initialFiles),
                                   after: slots(copiedFiles), sourceRemains: copiedFiles[source] != nil,
                                   evidence: "ls で元と控えが残り、cat で両方の内容が同じだと確認しました。")
    }
    var simulatedOutput: String {
        let files = copiedFiles
        let list = files.keys.sorted().joined(separator: "  ")
        return """
        user@linux:~/project$ ls
        \(initialFiles.keys.sorted().joined(separator: "  "))
        user@linux:~/project$ \(command)
        user@linux:~/project$ ls
        \(list)
        user@linux:~/project$ cat \(source)
        \(files[source] ?? "")
        user@linux:~/project$ cat \(destination)
        \(files[destination] ?? "")
        [模擬確認] 元と控えの内容は同じです。
        """
    }

    /// A nil response means the complete command matches the requested operation.
    func errorMessage(for input: String) -> String? {
        let parts = normalizedCommandLine(input).split(separator: " ").map(String.init)
        guard let verb = parts.first else { return "コマンドを入力してください。" }
        if verb == "mv" {
            return "今回は元のファイルを残す必要があります。mv は移動・名前変更で、元の場所には残りません。複製する操作を選びましょう。"
        }
        if verb == "touch" {
            return "touch は空のファイルを作るか時刻を更新します。元の設定内容を複製する操作ではありません。"
        }
        guard verb == "cp" else { return "元の設定内容を残しながら同じ内容を複製する操作を選びましょう。" }
        guard parts.count == 3 else {
            if parts.count < 3 {
                return "引数が不足しています。cp の後にはコピー元、コピー先の順に、2つのファイル名を指定しましょう。"
            }
            return "この練習では、オプションなしでコピー元とコピー先の2つのファイル名を指定してください。"
        }
        if parts[1] == destination && parts[2] == source {
            return "コピー元とコピー先が逆です。最初の引数は既にある元のファイル、次の引数は新しく作る控えの名前です。"
        }
        guard parts[1] == source else {
            return "最初の引数が違います。編集前の元ファイル（\(source)）を指定しましょう。"
        }
        guard parts[2] == destination else {
            return "2番目の引数が違います。新しく作る控えの名前（\(destination)）を指定しましょう。"
        }
        return nil
    }
}

struct MovePractice: TypedPractice {
    let source: String
    let directory: String
    var command: String { "mv \(source) \(directory)/" }
    var inputStructure: String { "コマンド → 移動元 → 移動先" }
    var reflectionPrompt: String { "移動と複製では、実行後に元の場所に残るファイルはどう違いますか？" }
    var reflectionExplanation: String { "整理のために移動するなら、元の場所には残さず、移動先に同じファイルがあることを確認します。複製とは目的が違います。" }

    private var initialCurrent: [String] { [source] }
    private var movedFiles: (current: [String], archived: [String]) {
        var current = initialCurrent
        var archived: [String] = []
        if let index = current.firstIndex(of: source) {
            archived.append(current.remove(at: index))
        }
        return (current, archived)
    }
    var transferDiagram: FileTransferDiagram {
        func slots(current: [String], archived: [String]) -> [FileTransferDiagram.Slot] {
            [.init(role: "移動元", path: source, exists: current.contains(source), content: nil),
             .init(role: "移動先", path: directory + "/" + source, exists: archived.contains(source), content: nil)]
        }
        let moved = movedFiles
        return FileTransferDiagram(operation: "移動（mv）", before: slots(current: initialCurrent, archived: []),
                                   after: slots(current: moved.current, archived: moved.archived),
                                   sourceRemains: moved.current.contains(source),
                                   evidence: "ls と移動先の一覧から、元の場所にはなく移動先にあることを確認しました。")
    }
    var simulatedOutput: String {
        let (current, archived) = movedFiles
        let before = initialCurrent.joined(separator: "  ")
        return """
        user@linux:~/project$ ls
        \(before)  \(directory)/
        user@linux:~/project$ \(command)
        user@linux:~/project$ ls
        \(current.isEmpty ? directory + "/" : current.joined(separator: "  "))
        user@linux:~/project$ ls \(directory)/
        \(archived.joined(separator: "  "))
        [模擬確認] 元の場所には残らず、移動先にあります。
        """
    }

    func errorMessage(for input: String) -> String? {
        let parts = normalizedCommandLine(input).split(separator: " ").map(String.init)
        guard let verb = parts.first else { return "コマンドを入力してください。" }
        if verb == "cp" { return "cp では元にもファイルが残ります。今回は二重に残さず移動する必要があります。" }
        if verb == "rm" { return "rm は削除です。ファイルを保管する目的に合いません。" }
        guard verb == "mv" else { return "内容を保ちながら場所を変更する操作を選びましょう。" }
        guard parts.count == 3 else { return "移動元のファイル名と移動先のディレクトリ名を、順番に2つ指定しましょう。" }
        if [directory, directory + "/"].contains(parts[1]) && parts[2] == source {
            return "移動元と移動先が逆です。最初は保管したいファイル、次に既にある保管先を指定しましょう。"
        }
        guard parts[1] == source else { return "移動元は \(source) です。別のファイルを移動しないよう確認しましょう。" }
        guard [directory, directory + "/"].contains(parts[2]) else { return "今回の移動先は \(directory)/ です。保管先の名前を確認しましょう。" }
        return nil
    }
}

struct ListDetailsPractice: TypedPractice {
    let directory: String
    var command: String { "ls -l \(directory)" }
    var inputStructure: String { "コマンド → オプション → 対象ディレクトリ" }
    var reflectionPrompt: String { "名前の一覧だけで、ファイルの大きさや権限まで判断できますか？" }
    var reflectionExplanation: String { "長形式では権限、所有者、サイズ、更新時刻などが分かります。対象のフォルダを指定することで、現在地を変更せずに調べられます。" }
    var simulatedOutput: String {
        """
        user@linux:~/project$ \(command)
        total 8
        -rw-r--r--  1 user user  128 Dec 30 10:00 daily.txt
        drwxr-xr-x  2 user user 4096 Dec 30 09:00 completed
        [模擬確認] 名前に加え、権限やサイズ、更新時刻を確認できます。
        """
    }

    func errorMessage(for input: String) -> String? {
        let parts = normalizedCommandLine(input).split(separator: " ").map(String.init)
        guard let verb = parts.first else { return "コマンドを入力してください。" }
        if verb == "pwd" { return "pwd は現在地を表示します。指定フォルダ内の情報は表示しません。" }
        if verb == "cat" { return "cat はファイル内容を読み取ります。ファイル一覧や権限の確認ではありません。" }
        if verb == "cd" { return "cd は現在地を移動させる操作です。今回は移動せず一覧を確認しましょう。" }
        guard verb == "ls" else { return "フォルダの中にある名前と詳細情報を表示する操作を選びましょう。" }
        let args = Array(parts.dropFirst())
        guard args.contains("-l") else { return "長形式の -l が必要です。名前だけでは権限やサイズが分かりません。今回は -l 単独を指定しましょう。" }
        guard args.contains(directory) || args.contains(directory + "/") else { return "現在地ではなく \(directory)/ の中を指定してください。" }
        guard args.count == 2 else { return "今回は -l と対象ディレクトリの2つだけを指定してください。" }
        return nil
    }
}

struct TouchPractice: TypedPractice {
    let filename: String
    var command: String { "touch \(filename)" }
    var inputStructure: String { "コマンド → 新しいファイル名" }
    var reflectionPrompt: String { "空のファイルを用意することと、スクリプトを書いて実行できるようにすることは同じでしょうか？" }
    var reflectionExplanation: String { "touch は新規の空ファイルを作るか、既存ファイルの時刻を更新します。スクリプトの内容や実行権限は別の手順です。" }
    var simulatedOutput: String {
        var files = ["README.txt": 24]
        let before = files.keys.sorted().joined(separator: "  ")
        if files[filename] == nil { files[filename] = 0 }
        return """
        user@linux:~/project$ ls
        \(before)
        user@linux:~/project$ \(command)
        user@linux:~/project$ ls
        \(files.keys.sorted().joined(separator: "  "))
        user@linux:~/project$ wc -c \(filename)
        \(files[filename] ?? 0) \(filename)
        [模擬確認] 空のファイルを用意しました。スクリプトの実行はまだ行っていません。
        """
    }

    func errorMessage(for input: String) -> String? {
        let parts = normalizedCommandLine(input).split(separator: " ").map(String.init)
        guard let verb = parts.first else { return "コマンドを入力してください。" }
        if verb == "mkdir" { return "mkdir はディレクトリを作成します。今回は空の通常ファイルを用意します。" }
        if ["nano", "vi"].contains(verb) { return "エディタは内容を編集するときに役立ちます。今回は書き込みせず、空ファイルを用意する操作を選びましょう。" }
        if verb == "chmod" { return "chmod は既に存在するファイルの権限を変更します。まず空ファイルを作ります。" }
        guard verb == "touch" else { return "内容を書かずに空ファイルを用意する操作を選びましょう。" }
        guard parts.count == 2 else { return "新しく用意するファイル名を1つ指定してください。" }
        guard parts[1] == filename else { return "今回必要なのは \(filename) です。他の名前では目的を満たしません。" }
        return nil
    }
}

/// Only unwrap a matching pair of ASCII quotes around one plain token.
private func practiceToken(_ token: String) -> String {
    guard token.count >= 2, let first = token.first,
          (first == "'" || first == "\""), token.last == first else { return token }
    return String(token.dropFirst().dropLast())
}

struct GrepPractice: TypedPractice {
    let pattern: String
    let filename: String
    var command: String { "grep '\(pattern)' \(filename)" }
    var inputStructure: String { "コマンド → 検索する文字 → ファイル名" }
    var reflectionPrompt: String { "大文字と小文字が混ざるログで、すべての行を読む必要はあるでしょうか？" }
    var reflectionExplanation: String { "必要な文字を含む行だけを抽出すれば、探す記録を絞り込めます。大文字と小文字は通常区別されます。行を読んでも元のログは変わりません。" }
    private var lines: [String] {
        ["09:00 INFO started", "09:05 \(pattern) cache slow", "09:06 \(pattern.lowercased()) note only", "09:09 INFO retry", "09:12 \(pattern) timeout"]
    }
    var simulatedOutput: String {
        let matched = lines.filter { $0.contains(pattern) }
        return """
        user@linux:~/project$ cat \(filename)
        \(lines.joined(separator: "\n"))
        user@linux:~/project$ \(command)
        \(matched.joined(separator: "\n"))
        [模擬確認] 大文字の \(pattern) を含む \(matched.count) 行だけ表示しました。元のログは変更していません。
        """
    }
    func errorMessage(for input: String) -> String? {
        let parts = normalizedCommandLine(input).split(separator: " ").map(String.init)
        guard let verb = parts.first else { return "コマンドを入力してください。" }
        if verb == "cat" { return "cat はすべての行を表示します。今回は必要な文字を含む行に絞りましょう。" }
        if verb == "find" { return "find はファイル名や属性を検索します。今回はファイル内の行が対象です。" }
        if verb == "sed" { return "sed はテキスト変換などに使います。今回は文字を含む行を探す操作が適しています。" }
        guard verb == "grep" else { return "ファイルの内容から指定文字を含む行を選ぶ操作を使いましょう。" }
        var args = Array(parts.dropFirst())
        if args.first == "-F" { args.removeFirst() }
        if args.first == "-i" { return "-i は大文字と小文字を区別しません。今回は大文字の記録だけが必要です。" }
        if args.first == "-v" { return "-v は一致しない行を表示します。今回は一致する行が必要です。" }
        guard args.count == 2 else { return "検索する文字と検索対象のファイル名を、この順に2つ指定しましょう。今回はオプションなし（または -F）で検索します。" }
        if args[0] == filename && practiceToken(args[1]) == pattern { return "検索する文字とファイル名が逆です。先に探したい文字、次に検索対象を指定します。" }
        guard practiceToken(args[0]) == pattern else { return "検索文字は大文字の \(pattern) です。引用符を使う場合は半角の ' または \" を使いましょう。" }
        guard args[1] == filename else { return "検索対象は \(filename) です。ファイル名を確認しましょう。" }
        return nil
    }
}

struct SedPreviewPractice: TypedPractice {
    let oldValue: String
    let newValue: String
    let filename: String
    private var expression: String { "s/\(oldValue)/\(newValue)/g" }
    var command: String { "sed '\(expression)' \(filename)" }
    var inputStructure: String { "コマンド → 's/旧文字/新文字/g' → ファイル名" }
    var reflectionPrompt: String { "同じ語が一行に2回現れたら、最初だけの置換と全部の置換はどう違うでしょう？ 元ファイルを安全に残すには？" }
    var reflectionExplanation: String { "g があると一行内のすべての一致を置換します。-i を付けなければ変換結果は通常標準出力へ送られ、元ファイルは変更されません。" }
    private var lines: [String] {
        ["primary=\(oldValue)", "routes=\(oldValue),\(oldValue)", "timeout=30"]
    }
    var simulatedOutput: String {
        let preview = lines.map { $0.replacingOccurrences(of: oldValue, with: newValue) }
        let original = lines.joined(separator: "\n")
        return """
        user@linux:~/project$ cat \(filename)
        \(original)
        user@linux:~/project$ \(command)
        \(preview.joined(separator: "\n"))
        user@linux:~/project$ cat \(filename)
        \(original)
        [模擬確認] 同じ行に2回あった文字も変換されました。元の設定は変更していません。
        """
    }
    func errorMessage(for input: String) -> String? {
        let parts = normalizedCommandLine(input).split(separator: " ").map(String.init)
        guard let verb = parts.first else { return "コマンドを入力してください。" }
        if verb == "grep" { return "grep は一致する行を探します。今回は文字を別の文字に置き換えた結果を確認します。" }
        if verb == "cat" { return "cat は元の内容を表示するだけです。変換後を確認する操作ではありません。" }
        guard verb == "sed" else { return "行のテキスト変換を表示できる操作を選びましょう。" }
        let args = Array(parts.dropFirst())
        if args.contains(where: { $0 == "-i" || $0.hasPrefix("-i") }) || args.contains(where: { $0.contains(">") }) {
            return "保存や直接編集はまだしません。-i やリダイレクトは使わず、変換結果だけ表示しましょう。"
        }
        guard args.count == 2 else { return "置換式と対象ファイル名を順に指定します。今回はオプションを付けずに試しましょう。" }
        let actual = practiceToken(args[0])
        if args[0] == filename && practiceToken(args[1]) == expression { return "置換式とファイル名が逆です。先に置換式、次に対象ファイルを指定しましょう。" }
        if actual == "s/\(oldValue)/\(newValue)/" { return "末尾の g がありません。g がないと、一行の中で最初に一致した文字だけが置換されます。" }
        if actual == "s/\(newValue)/\(oldValue)/g" { return "旧文字と新文字が逆です。s/旧文字/新文字/g の順番で指定しましょう。" }
        guard actual == expression else { return "置換式は s/旧文字/新文字/g の形です。今回は \(oldValue) を \(newValue) に変えます。引用符は半角を使いましょう。" }
        guard args[1] == filename else { return "対象は \(filename) です。別のファイルを変換しないよう確認しましょう。" }
        return nil
    }
}

struct WorkingDirectoryPractice: TypedPractice {
    let currentPath: String
    var command: String { "pwd" }
    var inputStructure: String { "コマンド（ファイル名・引数は不要）" }
    var reflectionPrompt: String { "別の場所に同じ名前のファイルがある場合、ファイル名の一覧だけで現在地は分かりますか？" }
    var reflectionExplanation: String { "相対パスは今いる場所を起点にします。操作前に絶対パスを確認すると、別のフォルダを誤って変更する危険を減らせます。" }

    var simulatedOutput: String {
        """
        user@linux$ \(command)
        \(currentPath)
        [模擬確認] 現在地の絶対パスです。移動やファイル変更はしていません。
        """
    }

    func errorMessage(for input: String) -> String? {
        let parts = normalizedCommandLine(input).split(separator: " ").map(String.init)
        guard let verb = parts.first else { return "現在地を確認するコマンドを入力してください。" }
        if verb == "ls" { return "ls は中にある名前を表示します。同名のフォルダが別の場所にもあるため、現在地の絶対パスは判断できません。" }
        if verb == "cd" { return "cd は場所を変える操作です。今いる場所を調べるだけなら移動しないようにしましょう。" }
        if verb == "whoami" { return "whoami はユーザー名の確認です。今回は作業ディレクトリの場所が必要です。" }
        guard verb == "pwd" else { return "現在地を変更せずに絶対パスを表示する操作を選びましょう。" }
        // This fixture has no symbolic links, so the logical and physical paths coincide.
        if parts == ["pwd"] || parts == ["pwd", "-L"] || parts == ["pwd", "-P"] { return nil }
        return "pwd は現在地を表示するので、ファイル名やディレクトリ名を引数に指定する必要はありません。シンボリックリンクのないこの練習では pwd 単独で十分です。"
    }
}

struct ChangeDirectoryPractice: TypedPractice {
    let currentPath: String
    let directory: String
    var command: String { "cd \(directory)" }
    var inputStructure: String { "コマンド → 移動先ディレクトリ" }
    var reflectionPrompt: String { "フォルダの中身を一覧表示しただけで、次の相対パスの起点は変わるでしょうか？" }
    var reflectionExplanation: String { "ls は内容を表示するだけです。cd はシェルの作業場所を変更します。移動後は pwd で絶対パスを確認すると、意図した場所か判断できます。" }
    private var destination: String { currentPath + "/" + directory }

    var simulatedOutput: String {
        // A single in-memory location changes; the file tree is unchanged.
        var working = currentPath
        let before = working
        working = destination
        return """
        user@linux$ pwd
        \(before)
        user@linux$ \(command)
        user@linux$ pwd
        \(working)
        user@linux$ ls
        README.md  demo.txt
        [模擬確認] 作業場所が移動先に変わりました。ファイル自体は移動していません。
        """
    }

    func errorMessage(for input: String) -> String? {
        let parts = normalizedCommandLine(input).split(separator: " ").map(String.init)
        guard let verb = parts.first else { return "移動先を指定するコマンドを入力してください。" }
        if verb == "ls" { return "ls は対象フォルダの中身を見るだけで、現在地を変更しません。次の相対パスの起点を変える必要があります。" }
        if verb == "pwd" { return "pwd は現在地を確認する操作で、指定先への移動はしません。" }
        if verb == "mv" { return "mv はファイルやフォルダそのものを移動します。今回は作業する場所だけを変えたいので使いません。" }
        guard verb == "cd" else { return "ファイルを変更せずに作業ディレクトリだけを移動する操作を選びましょう。" }
        guard parts.count == 2 else {
            if parts.count == 1 { return "移動先の名前が必要です。cd 単独では通常ホームディレクトリへ移動します。" }
            return "今回は移動先のディレクトリを一つだけ指定しましょう。"
        }
        let target = parts[1]
        if target == ".." || target == "../" { return ".. は親ディレクトリです。今回は現在地の下にある \(directory)/ へ移動します。" }
        if target == "~" || target == "~/" || target == "/" { return "ホームやルートへ移動するのではなく、現在地の下にある \(directory)/ が目的です。" }
        let accepted = [directory, directory + "/", "./" + directory, "./" + directory + "/", destination, destination + "/"]
        guard accepted.contains(target) else { return "移動先は \(directory)/ です。現在地からの相対パスまたは正しい絶対パスを使いましょう。" }
        return nil
    }
}

/// Three independent, read-only stages over the same illustrative log. The
/// pipe is only parsed as a delimiter between known tokens; no shell is invoked.
struct LogInspectionPractice: TypedPractice {
    enum Stage { case read, filter, count }
    let stage: Stage
    let filename: String
    private let pattern = "ERROR"

    var command: String {
        switch stage {
        case .read: return "cat \(filename)"
        case .filter: return "cat \(filename) | grep \(pattern)"
        case .count: return "cat \(filename) | grep \(pattern) | wc -l"
        }
    }
    var inputStructure: String {
        switch stage {
        case .read: return "コマンド → ファイル名"
        case .filter: return "読み取りコマンド | 絞り込みコマンド"
        case .count: return "読み取り | 絞り込み | 行数を数える"
        }
    }
    var reflectionPrompt: String {
        switch stage {
        case .read: return "ファイル名だけを見ても、ログに何が記録されたか分かりますか？"
        case .filter: return "全文ではなく必要な行だけを取り出すには、読み取り結果をどう渡しますか？"
        case .count: return "全ログの行数と、エラー行だけの件数は同じでしょうか？"
        }
    }
    var reflectionExplanation: String {
        switch stage {
        case .read: return "短いログなら cat で全文を確認できます。内容は変更されません。"
        case .filter: return "パイプ | は前のコマンドの出力を次の入力へ渡します。grep で一致する行だけに絞れます。"
        case .count: return "先に対象を絞り、次に wc -l で改行数（今回、各行が改行で終わるため行数と同じ）を数えます。"
        }
    }
    private var lines: [String] {
        ["10:23 INFO: Server started", "10:25 ERROR: Connection timeout",
         "10:26 ERROR: Database failed", "10:27 WARNING: Memory low",
         "10:30 INFO: Recovered"]
    }
    private var matched: [String] { lines.filter { $0.contains(pattern) } }

    var reasoningQuestion: ScenarioReasoningQuestion? {
        switch stage {
        case .read:
            return ScenarioReasoningQuestion(
                prompt: "全文は読めました。次に grep ERROR で絞ったら、何行が残ると予想しますか？",
                choices: [
                    .init(text: "INFO と WARNING も含む全 \(lines.count) 行。",
                          feedback: "cat は全行を出力しますが、次の grep ERROR は ERROR を含む行だけに絞ります。"),
                    .init(text: "ERROR を含む \(matched.count) 行。",
                          feedback: "10:25 の Connection timeout と10:26 の Database failed の行に ERROR があります。INFO と WARNING は一致しないので、次の操作でこの予想を確かめましょう。"),
                    .init(text: "WARNING もエラー扱いにして \(matched.count + 1) 行。",
                          feedback: "WARNING は注意すべき記録ですが、今回は文字列 ERROR に一致する行だけを選びます。必要なら別の条件で調べることができます。")
                ],
                correctIndex: 1
            )
        case .filter:
            return nil
        case .count:
            return ScenarioReasoningQuestion(
                prompt: "結果は \(matched.count) でした。担当者へ障害の件数を報告するとき、この数字から何が言えますか？",
                choices: [
                    .init(text: "独立した障害が必ず \(matched.count) 件発生した。",
                          feedback: "同じ原因で複数のエラー行が記録されることがあります。行数は障害の件数と同じとは限りません。時刻・要求ID・関連ログなどで関係を調べます。"),
                    .init(text: "ERROR が \(matched.count) 行、INFO に Recovered もあるので、全機能の復旧を断定できる。",
                          feedback: "Recovered はこのログに記録された一行です。すべての機能が回復した証拠ではありません。対象サービスの状態や応答を別に確認します。"),
                    .init(text: "このログの ERROR を含む行は \(matched.count) 行。障害件数や完全復旧は追加の証拠が必要。",
                          feedback: "grep は文字列を含む行を選び、wc -l は渡された改行を数えます。今回の \(matched.count) は対象ログの一致行数です。障害の件数や原因・影響・復旧は別の情報で確認しましょう。")
                ],
                correctIndex: 2
            )
        }
    }

    var simulatedOutput: String {
        let result: String
        let confirmation: String
        switch stage {
        case .read:
            result = lines.joined(separator: "\n")
            confirmation = "ログ全体を読みました。エラーが何件あるか予想してみましょう。"
        case .filter:
            result = matched.joined(separator: "\n")
            confirmation = "ERROR を含む行だけが次の処理に渡ります。"
        case .count:
            result = String(matched.count)
            confirmation = "全 \(lines.count) 行のうち、ERROR は \(matched.count) 行です。元ログは変更していません。"
        }
        return "user@linux$ \(command)\n\(result)\n[模擬確認] \(confirmation)"
    }

    func errorMessage(for input: String) -> String? {
        let stages = input.split(separator: "|", omittingEmptySubsequences: false).map {
            normalizedCommandLine(String($0)).split(separator: " ").map(String.init)
        }
        guard stages.allSatisfy({ !$0.isEmpty }) else { return "パイプの前後には、それぞれ実行したいコマンドを指定してください。" }
        let read = ["cat", filename]
        let filter = ["grep", pattern]
        let count = ["wc", "-l"]
        func unquoted(_ tokens: [String]) -> [String] { tokens.map(practiceToken) }
        let tokens = stages.map(unquoted)
        if tokens.contains(where: { $0.contains(where: { $0.contains(">") || $0.contains(";") || $0.contains("&") }) }) {
            return "この練習はログを変更しない読み取り操作です。リダイレクトや複数コマンドの連結は使わず、指定されたパイプだけを使いましょう。"
        }
        switch stage {
        case .read:
            if tokens == [read] { return nil }
            if tokens.first?.first == "ls" { return "ls は名前の一覧です。ログの内容を表示するには別の操作が必要です。" }
            if tokens.first?.first == "tail" || tokens.first?.first == "head" { return "head/tail は通常一部の行を表示します。今回は短いログの全文を読み取りましょう。" }
            if tokens.first == ["cat"] { return "読む対象のファイル名を指定してください。cat 単独では標準入力を読み取ります。" }
            return "今回は \(filename) の全文を読む操作だけを指定しましょう。"
        case .filter:
            if tokens == [read, filter] { return nil }
            if tokens == [["grep", pattern, filename]] {
                return "この grep でも同じ結果を取得できます。今回はパイプで読み取り結果を渡す練習なので、cat と grep を | でつなぎましょう。"
            }
            if tokens == [read] { return "全行を読み取れますが、まだ絞り込んでいません。パイプの後に検索操作を追加しましょう。" }
            if tokens.count == 2 && tokens[0] == read && tokens[1].first == "grep" {
                return "grep の検索文字は大文字の ERROR です。前のコマンドから入力が渡るため、ここではファイル名を再指定しません。"
            }
            return "まず \(filename) を読み、パイプの後に ERROR に一致する行を探す操作を指定しましょう。"
        case .count:
            if tokens == [read, filter, count] || tokens == [["grep", pattern, filename], count] { return nil }
            if tokens == [read, count] || tokens == [["wc", "-l", filename]] {
                return "それでは全ログの行数になります。エラー行の件数が必要なので、wc の前に ERROR で絞り込みましょう。"
            }
            if tokens == [read, filter] { return "必要な行に絞れました。次はパイプで数える操作へ渡しましょう。" }
            if tokens.last?.first == "wc" && tokens.last != count {
                return "wc の -w は単語数、-c はバイト数です。今回は改行を数える -l を指定し、絞り込んだ入力を受け取ります。"
            }
            return "読み取り→ERROR で絞り込み→wc -l の順に出力をパイプでつなぎましょう。"
        }
    }
}

struct IdentityPractice: TypedPractice {
    let username: String
    let uid: Int
    let group: String
    let groupID: Int
    var command: String { "id" }
    var inputStructure: String { "コマンド（ユーザー名は指定しない）" }
    var reflectionPrompt: String { "共有フォルダに入れないとき、自分のユーザー名だけでアクセス権を判断できるでしょうか？" }
    var reflectionExplanation: String { "ユーザーID、主グループID、補助グループを知ると、権限の調査が進みます。ただし所属しているだけではアクセス可能とは限らず、対象の権限や ACL も確認が必要です。" }
    var simulatedOutput: String {
        """
        user@linux$ \(command)
        uid=\(uid)(\(username)) gid=\(uid)(\(username)) groups=\(uid)(\(username)),\(groupID)(\(group))
        [模擬確認] 現在のユーザーと主グループ、補助グループ \(group) が分かりました。アカウント設定は変更していません。
        """
    }
    func errorMessage(for input: String) -> String? {
        let parts = normalizedCommandLine(input).split(separator: " ").map(String.init)
        guard let verb = parts.first else { return "現在の利用者情報を調べるコマンドを入力してください。" }
        if verb == "whoami" { return "whoami は利用者名だけを表示します。今回は数値の UID・GID と所属グループも調べます。" }
        if verb == "groups" { return "groups はグループ名の一覧を表示しますが、利用者の UID や主グループの GID も必要です。" }
        if verb == "ls" { return "ls -l はファイル側の所有者や権限を表示します。今回は利用者自身がどのグループに属すかの確認です。" }
        if verb == "sudo" || verb == "su" { return "利用者や権限を切り替える必要はありません。現在の利用者をそのまま調査します。" }
        guard verb == "id" else { return "現在の UID・GID・所属グループを一度に確認する操作を選びましょう。" }
        if parts == ["id"] { return nil }
        if parts == ["id", "-u"] { return "-u では UID だけになります。今回は GID と所属グループも表示しましょう。" }
        if parts == ["id", "-g"] || parts == ["id", "-G"] { return "グループだけでなく UID も必要です。今回はオプションなしで確認します。" }
        return "今回は現在の利用者全体の情報が必要です。利用者名や絞り込み用オプションは指定しなくて構いません。"
    }
}

/// An explanation of the verified fixture, not a claim about the actual OS.
struct PermissionEvidenceDiagram {
    struct Row {
        let role: String
        let before: String
        let after: String
    }
    let filename: String
    let beforeMode: String
    let afterMode: String
    let rows: [Row]
}

struct LogPipelineEvidenceDiagram {
    let filename: String
    /// One boolean per fixture line, in original order. No line content is altered.
    let matchingLines: [Bool]
    let includesCount: Bool
    var sourceCount: Int { matchingLines.count }
    var matchCount: Int { matchingLines.filter { $0 }.count }
}

extension LogInspectionPractice {
    /// Do not reveal a filter prediction during the read stage.
    var pipelineEvidence: LogPipelineEvidenceDiagram? {
        switch stage {
        case .read: return nil
        case .filter:
            return LogPipelineEvidenceDiagram(filename: filename, matchingLines: lines.map { $0.contains(pattern) }, includesCount: false)
        case .count:
            return LogPipelineEvidenceDiagram(filename: filename, matchingLines: lines.map { $0.contains(pattern) }, includesCount: true)
        }
    }
}

/// Numeric Unix permission bits in an in-memory fixture, not a real chmod.
struct PermissionPractice: TypedPractice {
    let filename: String
    private let before: String
    private let target: String

    init(filename: String, before: String = "640", target: String = "750") {
        self.filename = filename
        self.before = before
        self.target = target
    }

    var command: String { "chmod \(target) \(filename)" }
    var inputStructure: String { "コマンド → 権限の数値（所有者・グループ・その他） → ファイル名" }
    var reflectionPrompt: String { "チームだけでスクリプトを実行し、チーム外の人には読ませたくない場合、全員に書き込み権限を与えてよいでしょうか？" }
    var reflectionExplanation: String { "読み4、書き2、実行1を所有者・グループ・その他に分けて設定します。作業に必要な権限だけを与え、設定後は ls -l でビットを確認しましょう。" }

    private func permissionText(_ mode: String) -> String {
        mode.compactMap { $0.wholeNumberValue }.map { value in
            (value & 4 != 0 ? "r" : "-") + (value & 2 != 0 ? "w" : "-") + (value & 1 != 0 ? "x" : "-")
        }.joined()
    }
    private var targetTriplets: [String] {
        let text = permissionText(target)
        return [String(text.prefix(3)), String(text.dropFirst(3).prefix(3)), String(text.dropFirst(6))]
    }
    private var requiredSummary: String {
        let groups = targetTriplets
        return "所有者が \(groups[0])、グループが \(groups[1])、その他が \(groups[2])"
    }
    private var symbolicTarget: String {
        zip(["u", "g", "o"], targetTriplets).map { name, mask in
            name + "=" + mask.replacingOccurrences(of: "-", with: "")
        }.joined(separator: ",")
    }
    /// Interpret the displayed mode, without claiming access to the real filesystem.
    /// Standalone chmod practices and the intermediate private-note exercise do
    /// not gain a checkpoint just because they share this simulator.
    var reasoningQuestion: ScenarioReasoningQuestion? {
        switch (filename, target) {
        case ("publish.sh", "755"):
            return ScenarioReasoningQuestion(
                prompt: "ls -l の変更後は -\(permissionText(target)) です。所有者ではない qa グループの利用者が、研修スクリプトを読み、実行し、内容も編集したいと言いました。この表示から何を判断できますか？",
                choices: [
                    .init(text: "スクリプトを実行できる権限があるので、内容も編集できる。",
                          feedback: "x は実行、w は書き込みの別の権限です。qa の r-x には w がないため、通常の権限ビットでは内容の書き換えを許可していません。"),
                    .init(text: "qa の r-x は読み・実行を許すが、内容の書き換えは許さない。",
                          feedback: "中央の r-x はファイルのグループ qa に対する権限ビットです。読みと実行は許可、書き込みはなし。実際に実行するには親ディレクトリの通過権限や実行可能なスクリプト内容なども必要です。"),
                    .init(text: "所有者の rwx が表示されているので、グループにも同じ権限がある。",
                          feedback: "左の rwx は所有者 learner の権限、中央の r-x はグループ qa の権限です。別の利用者にはその人に適用される区分を確認します。")
                ],
                correctIndex: 1
            )
        case ("review-notes.txt", "660"):
            return ScenarioReasoningQuestion(
                prompt: "ls -l は -\(permissionText(target)) 1 learner qa と表示しました。新しく参加した利用者が「review-notes.txt を編集できない」と相談してきました。次に何を確認するとよいでしょうか？",
                choices: [
                    .init(text: "誰でも編集できるように、すぐ chmod 777 に変更する。",
                          feedback: "チーム外の利用者にも読み書き実行を許すため、共有の目的を超えます。まず利用者の所属と必要な権限を確認し、許可されていない範囲へ広げないようにします。"),
                    .init(text: "ファイルに qa とあるので、新しい利用者も必ず書き込める。",
                          feedback: "qa はファイルのグループ名です。新しい利用者自身が qa に所属することは、この表示だけでは確認できません。"),
                    .init(text: "利用者の id で qa 所属を確認し、親ディレクトリや追加のアクセス制御も調べる。",
                          feedback: "中央の rw- はファイルの qa グループに読み書きを許可しますが、利用者の所属は id で確認します。実際にアクセスできるかは親ディレクトリの通過権限や ACL などにも依存します。必要な証拠と変更の許可がそろうまで、権限をむやみに広げません。")
                ],
                correctIndex: 2
            )
        default:
            return nil
        }
    }

    var simulatedOutput: String {
        // Illustrate permission changes only; keep owner, group and content unchanged.
        let oldMode = before
        let updatedMode = target
        return """
        user@linux$ ls -l \(filename)
        -\(permissionText(oldMode)) 1 learner qa 128 Dec 30 10:00 \(filename)
        user@linux$ \(command)
        user@linux$ ls -l \(filename)
        -\(permissionText(updatedMode)) 1 learner qa 128 Dec 30 10:00 \(filename)
        [模擬確認] \(requiredSummary) になりました。所有者・内容は変更していません。
        """
    }
    func errorMessage(for input: String) -> String? {
        let parts = normalizedCommandLine(input).split(separator: " ").map(String.init)
        guard let verb = parts.first else { return "ファイルの権限を設定するコマンドを入力してください。" }
        if verb == "chown" || verb == "chgrp" { return "所有者や所属グループそのものは変えません。今回は読み書き実行の権限だけを調整します。" }
        if verb == "ls" { return "ls -l は現在の権限を確認する操作です。権限を変更する操作と区別しましょう。" }
        if verb == "umask" { return "umask は新規作成するファイルなどの初期権限に関係します。既存ファイルの権限は直接変更しません。" }
        if verb == "sudo" { return "この模擬ファイルは自分が所有しています。管理者権限を使う必要はありません。" }
        guard verb == "chmod" else { return "ファイル内容や所有者ではなく、アクセス権限を変更する操作を選びましょう。" }
        guard parts.count == 3 else { return "権限の数値と対象ファイルの2つを順に指定しましょう。今回は再帰変更や追加オプションは不要です。" }
        if parts[1] == filename { return "権限とファイル名の順番が逆です。先に権限、次にファイル名を指定します。" }
        guard parts[2] == filename else { return "変更対象は \(filename) です。別のファイルを変更しないよう名前を確認しましょう。" }
        let mode = parts[1]
        if [target, "0" + target, symbolicTarget].contains(mode) { return nil }
        if mode == "u+x" || mode == "+x" || mode == "a+x" { return "実行権限を追加するだけでは、現在の読み書き権限次第で必要な設定になりません。所有者・グループ・その他の権限を明示します。" }
        let digits = mode.count == 4 && mode.hasPrefix("0") ? String(mode.dropFirst()) : mode
        if digits.count == 3 && digits.allSatisfy({ "01234567".contains($0) }) {
            let actual = permissionText(digits)
            return "その数値では \(actual) になります。必要なのは \(requiredSummary) です。読み4・書き2・実行1を足し、3桁を再計算しましょう。"
        }
        return "今回は所有者・グループ・その他の権限を3桁の8進数で指定します。各桁は0〜7です。"
    }
}


extension PermissionPractice {
    var permissionEvidence: PermissionEvidenceDiagram {
        let initial = Array(permissionText(before))
        let updated = Array(permissionText(target))
        let roles = ["所有者", "グループ", "その他"]
        let rows = roles.indices.map { index in
            let start = index * 3
            return PermissionEvidenceDiagram.Row(
                role: roles[index],
                before: String(initial.dropFirst(start).prefix(3)),
                after: String(updated.dropFirst(start).prefix(3))
            )
        }
        return PermissionEvidenceDiagram(filename: filename, beforeMode: before, afterMode: target, rows: rows)
    }
}

/// Illustrative SSH handshake with a preverified fictional host. No transport,
/// credentials, keys or real connection are ever requested or used.
struct SSHLoginPractice: TypedPractice {
    let username: String
    let hostname: String
    var command: String { "ssh \(username)@\(hostname)" }
    var inputStructure: String { "コマンド → ユーザー名@接続先" }
    var reflectionPrompt: String { "遠くのサーバーで作業する前に、接続先と利用者名を確かめずにログインしてよいでしょうか？" }
    var reflectionExplanation: String { "SSH で暗号化されたリモートシェルを使います。その前に接続先、利用者、正当なホスト鍵を確認し、認証情報を安全に扱います。未知の鍵を無条件に承認しないことが大切です。" }
    var simulatedOutput: String {
        """
        local@linux$ \(command)
        [模擬] 登録済みホスト鍵と一致
        [模擬] 認証成功（認証情報は入力していません）
        \(username)@\(hostname):~$
        [模擬確認] プロンプトが接続先に変わりました。ここからリモートシェルで作業できる状態を表します。
        """
    }

    func errorMessage(for input: String) -> String? {
        let parts = normalizedCommandLine(input).split(separator: " ").map(String.init)
        guard let verb = parts.first else { return "接続するためのコマンドを入力してください。" }
        if verb == "telnet" { return "telnet は通常通信を暗号化しません。認証や遠隔操作には暗号化された SSH を使います。" }
        if verb == "curl" || verb == "wget" || verb == "ftp" { return "データの取得・転送ではなく、遠隔でシェルを使うための接続を選びます。" }
        if verb == "ping" { return "ping は通信の到達性を調べるものです。ログインしてシェルを使うことはできません。" }
        guard verb == "ssh" else { return "認証を伴う暗号化された遠隔シェルに接続する操作を選びましょう。" }
        let args = Array(parts.dropFirst())
        let target = username + "@" + hostname
        if args == [target] || args == ["-l", username, hostname] || args == ["-p", "22", target] { return nil }
        if args.contains(where: { $0.lowercased().contains("stricthostkeychecking") || $0.lowercased().contains("userknownhostsfile") }) {
            return "ホスト鍵の検証を変えるオプションは不要です。未知のホスト鍵は無条件に承認せず、管理者から確認済みの情報と照合します。"
        }
        if args.isEmpty || args == [hostname] || args == [username] {
            return "利用者名と接続先が必要です。user@host の形で、どの利用者としてどのサーバーに入るかを明示しましょう。"
        }
        if args.count == 1 && args[0].contains("@") {
            let address = args[0].split(separator: "@", omittingEmptySubsequences: false).map(String.init)
            if address.count == 2 && address[0] != username { return "認可された利用者は \(username) です。別の利用者では接続しません。" }
            if address.count == 2 && address[1] != hostname { return "接続先は \(hostname) です。別のホストへ誤って接続しないように名前を確認してください。" }
        }
        return "この模擬環境では標準ポート22の \(hostname) に \(username) として接続します。追加操作や認証情報の入力は不要です。"
    }
}

/// A mock read-only HTTP response; no URL is dereferenced.
struct HTTPStatusPractice: TypedPractice {
    let endpoint: String
    var command: String { "curl -i \(endpoint)" }
    var inputStructure: String { "コマンド → ヘッダーも表示するオプション → URL" }
    var reflectionPrompt: String { "JSON の本文が返ったように見えても、API の成功を判断するにはどんな追加情報が必要でしょうか？" }
    var reflectionExplanation: String { "HTTP ステータスや Content-Type を確認すると、レスポンスの結果や形式が分かります。curl -i は本文とヘッダーの両方を表示できます。-I は通常 HEAD リクエストで本文を得ません。" }
    var simulatedOutput: String {
        """
        local@linux$ \(command)
        HTTP/1.1 200 OK
        Content-Type: application/json

        {"state":"ready","items":3}
        [模擬確認] HTTP 200 と JSON 本文を確認しました。実際のネットワーク通信やデータ変更は行っていません。
        """
    }

    func errorMessage(for input: String) -> String? {
        let parts = normalizedCommandLine(input).split(separator: " ").map(String.init)
        guard let verb = parts.first else { return "HTTP の応答を確認するコマンドを入力してください。" }
        if verb == "ssh" { return "SSH は遠隔シェルの接続です。HTTP のレスポンスを取得する操作とは違います。" }
        if verb == "ping" { return "ping は到達性を確認しますが、HTTP ステータスや JSON 本文は確認できません。" }
        if verb == "wget" { return "wget でもデータ取得はできますが、今回は保存せず curl でヘッダーと本文を一度に確認する練習です。" }
        guard verb == "curl" else { return "HTTP レスポンスの取得と表示を行う操作を選びましょう。" }
        let args = Array(parts.dropFirst())
        if args.contains("-I") || args.contains("--head") { return "-I は HEAD リクエストです。通常は本文が返りません。今回は小文字の -i でヘッダーと本文を確認します。" }
        if args.contains(where: { ["-o", "--output", "-O", "--remote-name"].contains($0) || $0.contains(">") }) {
            return "今回は端末で確認するだけで保存しません。出力先の指定やリダイレクトは不要です。"
        }
        if args.contains(where: { ["-d", "--data", "-F", "--form", "POST", "PUT", "PATCH", "DELETE"].contains($0) }) {
            return "今回は読み取りの GET だけで十分です。データ送信や更新用のメソッドを指定しないようにしましょう。"
        }
        let valid = [
            ["-i", endpoint], ["--include", endpoint],
            [endpoint, "-i"], [endpoint, "--include"],
            ["-i", "-X", "GET", endpoint], ["-X", "GET", "-i", endpoint]
        ]
        if valid.contains(args) { return nil }
        if args == [endpoint] { return "curl URL だけでは通常本文のみが表示されます。今回はステータスや Content-Type も確認するため、ヘッダー表示を指定しましょう。" }
        if !args.contains(endpoint) { return "今回の模擬 API は \(endpoint) です。URL を正確に指定しましょう。" }
        return "この練習ではヘッダーと本文を表示する GET を使います。小文字の -i（または --include）と URL を指定しましょう。"
    }
}

/// Transfer exercise over a single illustrative workspace. Each successful
/// stage reconstructs the prior expected snapshot, then applies one bounded
/// operation. No shell syntax is interpreted and no filesystem is touched.
struct FileOrganizationPractice: TypedPractice {
    enum Stage { case backup, archive, cleanup }
    let stage: Stage

    private let original = "settings.ini"
    private let backup = "snapshot.ini"
    private let log = "session.tmp"
    private let directory = "archive"
    private let disposable = "scratch.log"

    private var copyPractice: CopyPractice { CopyPractice(source: original, destination: backup) }
    private var movePractice: MovePractice { MovePractice(source: log, directory: directory) }

    var command: String {
        switch stage {
        case .backup: return copyPractice.command
        case .archive: return movePractice.command
        case .cleanup: return "rm \(disposable)"
        }
    }
    var inputStructure: String {
        switch stage {
        case .backup: return "コマンド → 元のファイル → 控えの名前"
        case .archive: return "コマンド → 元の場所 → 保管先"
        case .cleanup: return "コマンド → 確認済みの不要ファイル1件"
        }
    }
    var reflectionPrompt: String {
        switch stage {
        case .backup: return "元と控えが両方必要なとき、移動と複製をどう選びますか？"
        case .archive: return "保管したいファイルを元の場所にも残す必要はありますか？"
        case .cleanup: return "削除前にどのファイルが不要だと確認できていますか？"
        }
    }
    var reflectionExplanation: String {
        switch stage {
        case .backup: return "編集前の設定を残したいので、元を残して内容を複製します。"
        case .archive: return "ログは後で読み返すので、削除せず既存の保管場所に移します。"
        case .cleanup: return "確認済みの不要ファイルだけを指定します。削除は通常のゴミ箱に入らないので、実端末では削除前に確認やバックアップが大切です。"
        }
    }

    private var initialFiles: [String: String] {
        [original: "mode=review", log: "session complete", disposable: "temporary test output", "README.md": "keep me"]
    }

    private func apply(_ operation: Stage, to files: inout [String: String]) {
        switch operation {
        case .backup:
            files[backup] = files[original]
        case .archive:
            if let contents = files.removeValue(forKey: log) {
                files[directory + "/" + log] = contents
            }
        case .cleanup:
            files.removeValue(forKey: disposable)
        }
    }

    private func rootListing(_ files: [String: String]) -> String {
        (files.keys.filter { !$0.contains("/") } + [directory + "/"]).sorted().joined(separator: "  ")
    }
    private func archiveListing(_ files: [String: String]) -> String {
        let prefix = directory + "/"
        let names = files.keys.filter { $0.hasPrefix(prefix) }.map { String($0.dropFirst(prefix.count)) }.sorted()
        return names.isEmpty ? "(空)" : names.joined(separator: "  ")
    }

    var reasoningQuestion: ScenarioReasoningQuestion? {
        switch stage {
        case .backup:
            return ScenarioReasoningQuestion(
                prompt: "ls に元の \(original) と \(backup) が残り、模擬確認では内容も同じでした。担当者から『元を編集してもよい？』と聞かれたら、どう答えますか？",
                choices: [
                    .init(text: "ファイル名が二つ表示されれば、中身を確認する必要はない。",
                          feedback: "ls の名前一覧だけでは同じ内容が保存されたかは分かりません。サイズが同じでも内容の一致は保証できないので、実端末では cmp 等で比較してから編集します。"),
                    .init(text: "この模擬確認では元と控えの内容が一致。控えを残したまま元を編集する。",
                          feedback: "元の設定と編集前の控えが別の名前で残り、教材では内容の一致も確認しました。実端末では内容と復元できるかを確認し、障害対策には別媒体なども検討します。同じ場所の控えだけで完全なバックアップとは言えません。"),
                    .init(text: "控えができたので、元の設定は消しても問題ない。",
                          feedback: "元の \(original) は編集対象として必要です。控えは元を失ったときの復元用であり、元の削除や置き換えは今回の目的にありません。")
                ],
                correctIndex: 1
            )
        case .archive:
            return ScenarioReasoningQuestion(
                prompt: "保管先には \(log) があり、設定・控え・README も残っています。次に不要ファイルを取り除く前に、どれを対象にして何を確かめるべきですか？",
                choices: [
                    .init(text: "拡張子が .tmp の \(directory)/\(log) も不要と考え、消す。",
                          feedback: "拡張子だけでは不要と判断できません。このログは後で調査するため保管しました。保管先にあることは削除の許可ではありません。"),
                    .init(text: "元と同じ内容なので、控えの \(backup) を消す。",
                          feedback: "控えはこれから元を編集するために作ったものです。今の内容が同じでも、編集後の復元に必要になるため残します。"),
                    .init(text: "不要と確認済みの \(disposable) だけ。場所・名前・削除許可を確認してから実行する。",
                          feedback: "今回、削除してよいのは確認済みの \(disposable) 一件です。実端末の rm は通常のゴミ箱を経由しないため、現在地と対象名、必要性・保存方針、許可を確認し、ワイルドカードや強制削除で範囲を広げません。")
                ],
                correctIndex: 2
            )
        case .cleanup:
            return nil
        }
    }

    var simulatedOutput: String {
        var files = initialFiles
        switch stage {
        case .backup: break
        case .archive: apply(.backup, to: &files)
        case .cleanup:
            apply(.backup, to: &files)
            apply(.archive, to: &files)
        }
        let before = rootListing(files)
        apply(stage, to: &files)
        let after = rootListing(files)
        let confirmation: String
        switch stage {
        case .backup:
            confirmation = "元と控えがあり、内容は \(files[backup] ?? "") で同じです。"
        case .archive:
            confirmation = "設定と控えは残り、必要なログだけが保管先へ移りました。"
        case .cleanup:
            confirmation = "確認済みの不要ログだけを除きました。設定、控え、README、保管したログは残っています。"
        }
        return """
        user@linux$ ls
        \(before)
        user@linux$ \(command)
        user@linux$ ls
        \(after)
        user@linux$ ls \(directory)/
        \(archiveListing(files))
        [模擬確認] \(confirmation)
        """
    }

    func errorMessage(for input: String) -> String? {
        switch stage {
        case .backup: return copyPractice.errorMessage(for: input)
        case .archive: return movePractice.errorMessage(for: input)
        case .cleanup:
            let parts = normalizedCommandLine(input).split(separator: " ").map(String.init)
            guard let verb = parts.first else { return "確認済みの不要ログを削除するコマンドを入力してください。" }
            if verb == "mv" { return "mv は別の場所に保管します。今回は不要だと確認済みのログ1件を取り除く目的です。" }
            if verb == "rmdir" { return "rmdir は通常空のディレクトリを削除します。今回は通常ファイルが対象です。" }
            guard verb == "rm" else { return "今回は確認済みの不要ファイルを削除する操作を選びましょう。" }
            if parts == ["rm", disposable] || parts == ["rm", "--", disposable] { return nil }
            if parts.contains("-i") {
                return "実端末では -i で確認しながら削除するのも有用です。この模擬練習では既に削除対象を確認済みなので、対象名だけを明示してください。確認への自動応答は行いません。"
            }
            if parts.dropFirst().contains(where: { $0.contains("*") || $0.contains("?") || $0.contains("[") || ($0.hasPrefix("-") && $0 != "--") }) {
                return "ワイルドカードや強制・再帰削除は不要です。確認済みの \(disposable) 一つだけを指定します。"
            }
            return "削除対象は \(disposable) 一件だけです。設定、控え、保管したログなどは削除しないよう、対象を確認しましょう。"
        }
    }
}

/// Three deliberate stages of an illustrative script lifecycle. The lesson
/// explicitly supplies known contents between creation and permissions. The
/// final response is a fixed teaching fixture, not an interpreter or shell.
struct ScriptLifecyclePractice: TypedPractice {
    enum Stage { case prepare, permission, directRun }
    let stage: Stage
    private let filename = "report.sh"
    private let message = "Review ready"
    private var script: String { "#!/bin/bash\n" + "echo '\(message)'" }
    private var filePreparation: TouchPractice { TouchPractice(filename: filename) }
    private var permissionPractice: PermissionPractice {
        PermissionPractice(filename: filename, before: "600", target: "700")
    }

    var command: String {
        switch stage {
        case .prepare: return filePreparation.command
        case .permission: return "chmod u+x \(filename)"
        case .directRun: return "./\(filename)"
        }
    }
    var inputStructure: String {
        switch stage {
        case .prepare: return "コマンド → 新しいファイル名"
        case .permission: return "コマンド → 所有者の実行権限 → ファイル名"
        case .directRun: return "./ファイル名（今のフォルダのスクリプト）"
        }
    }
    var reflectionPrompt: String {
        switch stage {
        case .prepare: return "空のファイルを作っただけで、何か処理が実行できるでしょうか？"
        case .permission: return "内容を保存できたら、誰に実行権限を与えるべきでしょうか？"
        case .directRun: return "内容を読んで確認した後、現在のフォルダのスクリプトを直接実行するには何が必要ですか？"
        }
    }
    var reflectionExplanation: String {
        switch stage {
        case .prepare: return "touch は空ファイルを作るだけです。処理したい内容は別途保存します。"
        case .permission: return "自分だけが使うなら所有者の実行権限だけを追加し、他者への権限は変えません。"
        case .directRun: return "./ は現在のフォルダのファイルを明示します。実行権限と先頭のシェバンが適切なスクリプトを直接実行できます。"
        }
    }
    var simulatedOutput: String {
        switch stage {
        case .prepare:
            // Simulated empty file, with no executable contents yet.
            return """
            user@linux$ \(command)
            user@linux$ wc -c \(filename)
            0 \(filename)
            [模擬確認] 空ファイルが用意できました。まだ処理内容はありません。次の段階では教材が提供する2行のスクリプトを保存済みの状態へ進みます。
            """
        case .permission:
            let result = permissionPractice.simulatedOutput
                .replacingOccurrences(of: "$ " + permissionPractice.command + "\n", with: "$ " + command + "\n")
            return """
            [模擬] 教材の2行を保存済みの状態
            user@linux$ cat \(filename)
            \(script)
            \(result)
            [模擬確認] 保存内容はそのまま、自分だけが実行できる権限になりました。
            """
        case .directRun:
            return """
            user@linux$ cat \(filename)
            \(script)
            user@linux$ \(command)
            \(message)
            user@linux$ echo $?
            0
            [模擬確認] 教材の echo が表示するはずの文字と正常終了を確認しました。実際のシェルは起動していません。
            """
        }
    }

    func errorMessage(for input: String) -> String? {
        switch stage {
        case .prepare:
            return filePreparation.errorMessage(for: input)
        case .permission:
            let parts = normalizedCommandLine(input).split(separator: " ").map(String.init)
            if parts == ["chmod", "u+x", filename] { return nil }
            if parts.count == 3 && parts[0] == "chmod" && ["+x", "a+x", "go+x"].contains(parts[1]) {
                return "今回は自分だけが実行します。他の利用者に実行権限を広げる指定ではなく、所有者 u だけを明示しましょう。"
            }
            return permissionPractice.errorMessage(for: input)
        case .directRun:
            let parts = normalizedCommandLine(input).split(separator: " ").map(String.init)
            guard let verb = parts.first else { return "確認済みのスクリプトを直接実行するコマンドを入力してください。" }
            if parts == [command] { return nil }
            if verb == "bash" || verb == "sh" {
                return "bash にファイルを渡して実行する方法もありますが、今回は実行権限とシェバンを使って、ファイル自体を直接起動する練習です。"
            }
            if verb == "cat" { return "cat は保存内容を表示するだけです。確認済みのスクリプトを実行する操作へ進みましょう。" }
            if verb == filename { return "ファイル名だけでは PATH から探すことがあります。今回は現在のフォルダのファイルなので ./ を付けます。" }
            return "現在のフォルダにある確認済みの \(filename) を直接実行します。別のファイルや追加のコマンドは指定しません。"
        }
    }
}

/// A fictional remote session and one reproducible JSON response. Only known
/// command shapes are compared; no connection, credential or shell is used.
struct NetworkInspectionPractice: TypedPractice {
    enum Stage { case connect, fetchBody, selectCount }
    let stage: Stage
    private let endpoint = "https://api.example.test/review"
    private let login = SSHLoginPractice(username: "analyst", hostname: "review.example.test")

    private struct Response: Encodable {
        struct Summary: Encodable {
            let completed: Int
            let failed: Int
        }
        let summary: Summary
        let state: String
    }
    private var response: Response {
        Response(summary: .init(completed: 5, failed: 2), state: "ready")
    }
    private var responseBody: String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let bytes = try? encoder.encode(response),
              let json = String(data: bytes, encoding: .utf8) else { return "{}" }
        return json
    }

    var command: String {
        switch stage {
        case .connect: return login.command
        case .fetchBody: return "curl -sS \(endpoint)"
        case .selectCount: return "curl -sS \(endpoint) | jq '.summary.failed'"
        }
    }
    var inputStructure: String {
        switch stage {
        case .connect: return "コマンド → 利用者名@ホスト名"
        case .fetchBody: return "取得コマンド → URL（進捗表示の調整は任意）"
        case .selectCount: return "HTTP本文を取得するコマンド | JSONのキーを選ぶコマンド"
        }
    }
    var reflectionPrompt: String {
        switch stage {
        case .connect: return "ホスト鍵が分からない接続先を、警告のまま承認してよいでしょうか？"
        case .fetchBody: return "HTTP の応答を後から JSON として処理する場合、本文以外のヘッダーを混ぜてよいでしょうか？"
        case .selectCount: return "JSON の中から一つの数値だけが欲しいとき、文字列の検索と構造の選択はどう違いますか？"
        }
    }
    var reflectionExplanation: String {
        switch stage {
        case .connect: return "認可された利用者と正当なホストを確認してから、暗号化された接続を使うことが大切です。"
        case .fetchBody: return "読み取りの GET で本文を取得します。通常の出力は本文なので、JSON として次の処理に渡せます。"
        case .selectCount: return "jq は JSON の構造を解釈し、特定のキーの値を抽出できます。パイプで受け取った本文を使えば目的の値だけを得られます。"
        }
    }

    var simulatedOutput: String {
        switch stage {
        case .connect: return login.simulatedOutput
        case .fetchBody:
            return """
            analyst@review.example.test$ \(command)
            \(responseBody)
            [模擬確認] この固定JSON本文を次の処理で利用できます。通信は行っていません。
            """
        case .selectCount:
            return """
            analyst@review.example.test$ \(command)
            \(response.summary.failed)
            [模擬確認] summary の中の failed だけを選びました。元の応答が示す完了数は \(response.summary.completed) ですが、今回は失敗件数だけが必要です。
            """
        }
    }

    private func bodyError(_ input: String) -> String? {
        let parts = normalizedCommandLine(input).split(separator: " ").map(String.init)
        guard let verb = parts.first else { return "JSON 本文を取得するコマンドを入力してください。" }
        if verb == "ssh" || verb == "ping" { return "リモート操作や到達性確認ではなく、今回は HTTP の JSON 本文を取得します。" }
        guard verb == "curl" else { return "HTTP の本文を端末へ出力できる取得操作を使いましょう。" }
        let args = Array(parts.dropFirst())
        if args.contains("-i") || args.contains("--include") {
            return "ヘッダーも確認するには -i が有用ですが、次は JSON として渡したいので本文だけを出力します。"
        }
        if args.contains("-I") || args.contains("--head") {
            return "-I は通常 HEAD で本文が得られません。今回は JSON 本文が必要です。"
        }
        if args.contains(where: { ["-o", "--output", "-O", "POST", "PUT", "PATCH", "DELETE", "-d", "--data"].contains($0) || $0.contains(">") }) {
            return "今回は読み取りの GET で本文を表示するだけです。保存、送信、更新は必要ありません。"
        }
        let accepted = [[endpoint], ["-sS", endpoint], ["-s", "-S", endpoint],
                        ["--silent", "--show-error", endpoint], ["-X", "GET", endpoint]]
        if accepted.contains(args) { return nil }
        if !args.contains(endpoint) { return "取得対象は \(endpoint) です。URL の名前を確認しましょう。" }
        return "今回は URL だけ、または進捗を抑えエラーを表示する -sS を指定します。追加コマンドは不要です。"
    }

    func errorMessage(for input: String) -> String? {
        switch stage {
        case .connect: return login.errorMessage(for: input)
        case .fetchBody: return bodyError(input)
        case .selectCount:
            let segments = input.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
            guard segments.count == 2 else {
                if bodyError(input) == nil { return "本文は取得できています。パイプ | の後で必要な JSON の値だけを選びましょう。" }
                return "取得と JSON の抽出を1本のパイプでつなぎます。パイプの前後に必要なコマンドを指定しましょう。"
            }
            if let reason = bodyError(segments[0]) { return reason }
            let filter = normalizedCommandLine(segments[1]).split(separator: " ").map(String.init)
            guard let verb = filter.first else { return "パイプの後に JSON を処理するコマンドが必要です。" }
            if verb == "grep" { return "grep は文字列に一致する行を選びます。今回は JSON の summary の中の failed という構造をたどります。" }
            guard verb == "jq" else { return "パイプの後は JSON の構造を解釈して値を選ぶ操作を使いましょう。" }
            var args = Array(filter.dropFirst())
            if args.first == "-r" { args.removeFirst() }
            guard args.count == 1 else { return "jq には選びたい JSON のキーの式を一つ指定します。標準入力から受け取るのでファイル名は不要です。" }
            let expression = practiceToken(args[0])
            if expression == "." || expression == ".summary" { return "その式では JSON 全体または summary 全体が出ます。summary の中の failed だけを指定しましょう。" }
            if expression == ".failed" { return "failed は最上位ではなく summary の中にあります。入れ子のキーを順に指定します。" }
            if expression == ".summary.completed" { return "completed は完了数です。今回は失敗件数を選びます。" }
            guard expression == ".summary.failed" else { return "summary の中の failed というキーだけを選びましょう。キーはドットでつなぎます。" }
            return nil
        }
    }
}

/// Read-only storage investigation over one illustrative home filesystem.
/// No files are searched, measured or deleted on the device.
struct StorageTriagePractice: TypedPractice {
    enum Stage { case filesystem, directories, candidates }
    let stage: Stage
    private let home = "/home/learner"
    private let capacity = 100
    private let used = 92
    private let exportGiB = 10
    private let directories: [(name: String, gigabytes: Int)] =
        [("downloads", 18), ("projects", 25), ("archive", 35)]
    private struct Entry {
        let path: String
        let fullDaysSinceModification: Int
        let regularFile: Bool
    }
    private var archiveEntries: [Entry] {
        [
            .init(path: "archive/old/review.log", fullDaysSinceModification: 45, regularFile: true),
            .init(path: "archive/session.log", fullDaysSinceModification: 31, regularFile: true),
            .init(path: "archive/current.log", fullDaysSinceModification: 3, regularFile: true),
            .init(path: "archive/boundary.log", fullDaysSinceModification: 30, regularFile: true),
            .init(path: "archive/README.txt", fullDaysSinceModification: 60, regularFile: true),
            .init(path: "archive/folder.log", fullDaysSinceModification: 60, regularFile: false)
        ]
    }

    var command: String {
        switch stage {
        case .filesystem: return "df -h \(home)"
        case .directories: return "du -sh " + directories.map { $0.name }.joined(separator: " ")
        case .candidates: return "find archive -type f -name '*.log' -mtime +30"
        }
    }
    var inputStructure: String {
        switch stage {
        case .filesystem: return "コマンド → 読みやすい単位 → 調べたい場所"
        case .directories: return "コマンド → 各対象の合計・読みやすい単位 → 比較する場所"
        case .candidates: return "検索コマンド → 開始場所 → ファイル種別・名前・更新時刻の条件"
        }
    }
    var reflectionPrompt: String {
        switch stage {
        case .filesystem: return "保存に失敗したとき、ファイルのサイズだけを調べれば空き容量が分かりますか？"
        case .directories: return "ファイルシステムの使用率が高いとき、どのフォルダが大きいかはどう調べますか？"
        case .candidates: return "古いファイル名を一覧表示しただけで、削除してよいと判断できるでしょうか？"
        }
    }
    var reflectionExplanation: String {
        switch stage {
        case .filesystem: return "df は対象が載るファイルシステム全体の容量と使用状況を調べます。"
        case .directories: return "du は指定したファイルやフォルダごとのディスク使用量を集計します。"
        case .candidates: return "find は階層から条件に一致する対象を列挙できます。古いというだけでは削除してよいとは限りません。"
        }
    }

    var reasoningQuestion: ScenarioReasoningQuestion? {
        let available = capacity - used
        let shortage = exportGiB - available
        switch stage {
        case .filesystem:
            return ScenarioReasoningQuestion(
                prompt: "この模擬環境で必要な書き出し容量は \(exportGiB) GiB です。df の結果から、このまま書き出せるでしょうか？",
                choices: [
                    .init(text: "使用率が92%なので、必要な容量に関係なく書き出せない。", feedback: "使用率だけでは必要な容量との差は分かりません。空き容量 Avail と書き出しに必要な容量を比較しましょう。"),
                    .init(text: "空きが約 \(available) GiB なので、\(exportGiB) GiB の書き出しには不足する。", feedback: "この模擬値では必要量 \(exportGiB) GiB − 空き \(available) GiB = \(shortage) GiB の不足です。実端末の -h は丸め表示なので、正確な値と余裕も確認します。"),
                    .init(text: "合計容量が100 GiBなので、書き出せる。", feedback: "合計容量はすでに使用中の領域も含みます。新しく使える領域は Avail です。"),
                ],
                correctIndex: 1
            )
        case .directories:
            return nil
        case .candidates:
            return ScenarioReasoningQuestion(
                prompt: "archive は比較した中で最大でした。古いログも2件見つかりました。この2件だけで書き出し容量の不足を解決できると判断できますか？",
                choices: [
                    .init(text: "archive が35 GiBなので、この2件で不足分を必ず確保できる。", feedback: "35 GiB はディレクトリ全体の使用量です。候補2件それぞれの容量はまだ測っていません。"),
                    .init(text: "30日より古いログなので、すぐ削除できる。", feedback: "更新時刻は保存義務や削除の許可を示しません。必要な監査ログや使用中のログの可能性もあります。"),
                    .init(text: "まだ判断できない。各ログの容量、保持方針、利用状況と削除許可を確認する。", feedback: "find で分かったのは候補名・種別・更新時刻だけです。2件の容量も保持方針も不明なので、削除や \(shortage) GiB の確保は断定できません。必要な証拠と許可を確認し、対応後は df で空きを再確認します。"),
                ],
                correctIndex: 2
            )
        }
    }

    var simulatedOutput: String {
        switch stage {
        case .filesystem:
            return """
            learner@linux$ \(command)
            Filesystem Size Used Avail Use% Mounted on
            /dev/sdb1 \(capacity)G \(used)G \(capacity - used)G \(used * 100 / capacity)% /home
            [模擬確認] /home が載るファイルシステムの空きは \(capacity - used)G です。どの場所が大きいかは次に調べます。
            """
        case .directories:
            let rows = directories.map { "\($0.gigabytes)G\t\($0.name)" }.joined(separator: "\n")
            let largest = directories.max { $0.gigabytes < $1.gigabytes }
            return """
            learner@linux$ \(command)
            \(rows)
            [模擬確認] 比較した3か所では \(largest?.name ?? "") が最大です。ファイルシステム全体の容量とは別の情報です。
            """
        case .candidates:
            // -mtime +30 matches strictly more than 30 complete 24-hour periods.
            let matches = archiveEntries.filter {
                $0.regularFile && $0.path.hasSuffix(".log") && $0.fullDaysSinceModification > 30
            }.map(\.path)
            return """
            learner@linux$ \(command)
            \(matches.joined(separator: "\n"))
            [模擬確認] 条件に合う通常ファイルは \(matches.count) 件です。表示しただけで、削除はしていません。
            """
        }
    }

    func errorMessage(for input: String) -> String? {
        let parts = normalizedCommandLine(input).split(separator: " ").map(String.init)
        guard let verb = parts.first else { return "調査するコマンドを入力してください。" }
        if parts.contains(where: { $0.contains(";") || $0.contains(">") || $0.contains("|") || $0.contains("&") }) {
            return "今回は読み取りだけです。リダイレクトや追加操作を使わず、確認対象と条件を指定しましょう。"
        }
        switch stage {
        case .filesystem:
            if verb == "du" { return "du はディレクトリごとの使用量です。まず対象が載るファイルシステム全体の空き容量が必要です。" }
            if verb == "ls" { return "ls はファイル情報の一覧です。ファイルシステム全体の使用率や空きは分かりません。" }
            guard verb == "df" else { return "ファイルシステム全体の容量・空きを調べる操作を選びましょう。" }
            if parts == ["df", "-h", home] || parts == ["df", "--human-readable", home] || parts == ["df", "-h", home + "/"] { return nil }
            if parts == ["df", "-h"] { return "全ファイルシステムも確認できますが、今回は問題のある \(home) が載るものを指定します。" }
            if parts == ["df", home] { return "対象は合っています。今回は読みやすい単位の -h も指定します。" }
            return "読みやすい単位の -h と、調べたい場所 \(home) を指定しましょう。"
        case .directories:
            if verb == "df" { return "df は全体の空き容量です。今回はフォルダごとの使用量を比べます。" }
            if verb == "ls" { return "ls の表示サイズはフォルダの中の合計使用量とは異なります。" }
            guard verb == "du" else { return "フォルダ内を含めた使用量を集計する操作を選びましょう。" }
            let names = directories.map { $0.name }
            let flags = [["-sh"], ["-hs"], ["-s", "-h"], ["-h", "-s"]]
            if flags.contains(where: { parts == ["du"] + $0 + names }) { return nil }
            if parts.dropFirst().contains("*") || parts.dropFirst().contains(where: { $0.contains("*") }) {
                return "今回は比較する3つのフォルダを明示します。ワイルドカードでは隠しフォルダや別の候補が含まれないことがあります。"
            }
            return "各対象の合計を表す -s、読みやすい単位の -h と、downloads projects archive の3か所をこの順に指定します。"
        case .candidates:
            if verb == "rm" || parts.contains("-delete") || parts.contains("-exec") || parts.contains("-execdir") {
                return "古いログは候補の確認だけです。保存期間や使用状況を確認する前に削除・追加コマンドを実行しないでください。"
            }
            if verb == "grep" { return "grep はファイルの内容を検索します。今回は階層をたどり、ファイルの種類・名前・更新時刻で探します。" }
            if verb == "ls" { return "ls は一覧ですが、下位階層まで指定の条件で探索する操作が必要です。" }
            guard verb == "find" else { return "検索開始場所から条件に合うファイルを列挙する操作を使いましょう。" }
            var args = Array(parts.dropFirst())
            if args.last == "-print" { args.removeLast() }
            guard args.first == "archive" else { return "対象は今いる場所の archive 以下です。別の場所は検索しません。" }
            args.removeFirst()
            // Permit each of the three independent AND predicates in any order.
            guard args.count == 6 else { return "通常ファイル（-type f）、拡張子 .log（-name）、更新から30日より多い（-mtime +30）の3条件が必要です。" }
            var conditions: [String: String] = [:]
            for index in stride(from: 0, to: args.count, by: 2) {
                if conditions[args[index]] != nil { return "同じ条件が重複しています。3種類の条件を一つずつ指定しましょう。" }
                conditions[args[index]] = args[index + 1]
            }
            guard conditions["-type"] == "f" else { return "-type f で通常ファイルだけを指定します。名前が .log のディレクトリは除きます。" }
            guard let name = conditions["-name"], name == "'*.log'" || name == "\"*.log\"" else {
                return "-name '*.log' のようにワイルドカードを半角引用符で囲みます。シェルで先に展開せず、find の名前条件として渡します。"
            }
            guard conditions["-mtime"] == "+30" else {
                return "-mtime +30 は更新から30日より多い完全な24時間単位（今回31日以上）が経過したものです。+ を付けましょう。"
            }
            return nil
        }
    }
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

struct ScenarioReasoningQuestion {
    struct Choice {
        let text: String
        let feedback: String
    }
    let prompt: String
    let choices: [Choice]
    let correctIndex: Int
}

/// A result-interpretation checkpoint, separate from command grading and XP.
struct ScenarioReasoningProgress {
    private(set) var selectedIndex: Int?
    private(set) var revealed = false

    mutating func select(_ index: Int, for question: ScenarioReasoningQuestion) {
        guard !revealed, question.choices.indices.contains(index) else { return }
        selectedIndex = index
    }

    mutating func reveal(for question: ScenarioReasoningQuestion) {
        guard !revealed, let selectedIndex, question.choices.indices.contains(selectedIndex) else { return }
        revealed = true
    }

    func feedback(for question: ScenarioReasoningQuestion) -> String? {
        guard revealed, let selectedIndex, question.choices.indices.contains(selectedIndex) else { return nil }
        return question.choices[selectedIndex].feedback
    }

    func canAdvance(for question: ScenarioReasoningQuestion?) -> Bool {
        guard let question else { return true }
        return revealed && selectedIndex == question.correctIndex && question.choices.indices.contains(question.correctIndex)
    }

    mutating func retry() {
        selectedIndex = nil
        revealed = false
    }
}

struct ScenarioStep: Identifiable {
    let id = UUID()
    let prompt: String
    let hint: String
    let answer: String
    let options: [CommandOption]
    let simulatedOutput: String
    var typedPractice: (any TypedPractice)? = nil
    var reasoningQuestion: ScenarioReasoningQuestion? = nil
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
