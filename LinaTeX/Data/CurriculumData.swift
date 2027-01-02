import SwiftUI

// MARK: - Consolidated Curriculum
// Single source of truth for all course content
// Combines previously fragmented curriculum from multiple files

// MARK: - Basics Course
private let configCopyPractice = CopyPractice(source: "config.txt", destination: "config_backup.txt")
private let archiveMovePractice = MovePractice(source: "draft.log", directory: "records")
private let reportListPractice = ListDetailsPractice(directory: "reports")
private let scriptTouchPractice = TouchPractice(filename: "review.sh")
private let serviceGrepPractice = GrepPractice(pattern: "WARNING", filename: "service.log")
private let routingSedPractice = SedPreviewPractice(oldValue: "staging", newValue: "production", filename: "routing.conf")
private let locatePractice = WorkingDirectoryPractice(currentPath: "/home/learner/workshop")
private let enterExamplePractice = ChangeDirectoryPractice(currentPath: "/home/learner/workshop", directory: "examples")
private let logReadPractice = LogInspectionPractice(stage: .read, filename: "application.log")
private let logFilterPractice = LogInspectionPractice(stage: .filter, filename: "application.log")
private let logCountPractice = LogInspectionPractice(stage: .count, filename: "application.log")
private let teamIdentityPractice = IdentityPractice(username: "learner", uid: 1001, group: "qa", groupID: 1200)
private let teamPermissionPractice = PermissionPractice(filename: "audit.sh")
private let labSSHPractice = SSHLoginPractice(username: "trainee", hostname: "lab.example.test")
private let statusHTTPPractice = HTTPStatusPractice(endpoint: "https://api.example.test/status")
private let transferBackupPractice = FileOrganizationPractice(stage: .backup)
private let transferArchivePractice = FileOrganizationPractice(stage: .archive)
private let transferCleanupPractice = FileOrganizationPractice(stage: .cleanup)
private let publishPermissionPractice = PermissionPractice(filename: "publish.sh", before: "644", target: "755")
private let privatePermissionPractice = PermissionPractice(filename: "access-note.txt", before: "640", target: "400")
private let sharedPermissionPractice = PermissionPractice(filename: "review-notes.txt", before: "644", target: "660")
private let scriptPrepareTransfer = ScriptLifecyclePractice(stage: .prepare)
private let scriptPermissionTransfer = ScriptLifecyclePractice(stage: .permission)
private let scriptRunTransfer = ScriptLifecyclePractice(stage: .directRun)
private let networkConnectTransfer = NetworkInspectionPractice(stage: .connect)
private let networkBodyTransfer = NetworkInspectionPractice(stage: .fetchBody)
private let networkCountTransfer = NetworkInspectionPractice(stage: .selectCount)
private let storageFilesystemTransfer = StorageTriagePractice(stage: .filesystem)
private let storageDirectoryTransfer = StorageTriagePractice(stage: .directories)
private let storageCandidateTransfer = StorageTriagePractice(stage: .candidates)
let basicsCourseLessons: [Lesson] = [
    // cp - Copy Files
    Lesson(
        title: "cp - ファイルをコピー",
        emoji: "📋",
        estimatedMinutes: 8,
        content: .concept(ConceptLesson(
            headline: "ファイルを複製する",
            sections: [
                ConceptSection(
                    heading: "cp コマンドの役割",
                    body: "cp（Copy）は、既存のファイルを複製して、別の名前または別の場所に保存します。\n\n元のファイルは変わらず、新しいコピーが作成されます。バックアップを作成するとき、または複数の用途に分けるときに使用します。",
                    codeSample: "cp original.txt backup.txt\n# 元のファイルは変わらず、backup.txt が新しく作成される",
                    tip: "ディレクトリ全体をコピーする場合は cp -r を使用します"
                ),
                ConceptSection(
                    heading: "cp の使い方と注意点",
                    body: "• cp ファイル名 新しい名前: シンプルなコピー\n• cp ファイル ディレクトリ/: ディレクトリ内にコピー\n• cp -r ディレクトリ ディレクトリ: ディレクトリ全体をコピー（-r は recursive）\n\n⚠️ 既存ファイルと同じ名前でコピーすると上書きされます。cp -i でコマンド実行前に確認できます。",
                    codeSample: nil,
                    tip: nil
                )
            ]
        ))
    ),
    Lesson(
        title: "cp - ファイル複製クエスト",
        emoji: "🎯",
        estimatedMinutes: 6,
        content: .quest(QuestLesson(
            scenario: "プロジェクトの設定を変更する前に控えを作ります。現在のフォルダに config.txt があり、config_backup.txt はまだ存在しません。元の設定はそのまま残してください。",
            prompt: "config.txt と同じ内容の config_backup.txt を作る完全なコマンドを入力してください。実行後には、両方のファイルが存在することを確認します。",
            hint: "複製には cp を使います。1番目の引数はコピー元、2番目はコピー先の名前です。",
            answer: configCopyPractice.command,
            options: [],
            simulatedOutput: configCopyPractice.simulatedOutput,
            successMessage: "✅ 元の設定を残し、控えを作成しました",
            typedPractice: configCopyPractice
        ))
    ),
    // mv - Move/Rename Files
    Lesson(
        title: "mv - ファイルを移動・リネーム",
        emoji: "🚀",
        estimatedMinutes: 8,
        content: .concept(ConceptLesson(
            headline: "ファイルを移動する・名前を変える",
            sections: [
                ConceptSection(
                    heading: "mv コマンドの役割",
                    body: "mv（Move）は、ファイルを別の場所に移動したり、ファイルの名前を変えたりするコマンドです。\n\n重要な特徴: cp と異なり、元のファイルは残りません。ファイルは移動されます。同じディレクトリ内で使用すると、単なる「リネーム」になります。",
                    codeSample: "mv old_name.txt new_name.txt\n# 同じディレクトリ内では名前変更\nmv file.txt archive/\n# ディレクトリを指定すると移動",
                    tip: "cp コマンドとの最大の違いは、元のファイルが「置き換わる」点です"
                ),
                ConceptSection(
                    heading: "mv の使用シーン",
                    body: "• mv old_name.txt new_name.txt: ファイルをリネーム\n• mv file.txt directory/: ファイルを別のディレクトリに移動\n• mv directory/* archive/: ディレクトリ内の複数ファイルを移動\n• mv old_dir new_dir: ディレクトリ全体をリネーム・移動",
                    codeSample: nil,
                    tip: nil
                )
            ]
        ))
    ),
    Lesson(
        title: "mv - ファイル移動クエスト",
        emoji: "🎯",
        estimatedMinutes: 6,
        content: .quest(QuestLesson(
            scenario: "今のフォルダに draft.log と既存の records フォルダがあります。処理済みのログを整理し、元の場所には残さないことが目的です。",
            prompt: "draft.log を records/ に移す完全なコマンドを入力してください。移動後に元の場所と保管先を確認します。",
            hint: "移動には mv を使います。最初に移動元、次に移動先を指定します。",
            answer: archiveMovePractice.command,
            options: [],
            simulatedOutput: archiveMovePractice.simulatedOutput,
            successMessage: "✅ 元の場所に残さず records/ に移動しました",
            typedPractice: archiveMovePractice
        ))
    ),
    // rm - Remove Files
    Lesson(
        title: "rm - ファイルを削除",
        emoji: "🗑️",
        estimatedMinutes: 8,
        content: .concept(ConceptLesson(
            headline: "不要なファイルを消す",
            sections: [
                ConceptSection(
                    heading: "rm コマンドの役割",
                    body: "rm（Remove）は、ファイルを削除するコマンドです。\n\n⚠️ 非常に強力なコマンドです。通常のゴミ箱を経由せず、名前への参照が取り除かれます。他のハードリンクや開いているプロセスがあれば内容は残る場合があります。そのため、削除前に必ず確認することが重要です。実務では -i オプション（確認を求める）をよく使用します。",
                    codeSample: "ls old_file.txt\nrm -i old_file.txt\n# 模擬例：削除前に対象を表示し、本人の確認を求める",
                    tip: "削除する前に ls で対象ファイルを確認する習慣をつけましょう"
                ),
                ConceptSection(
                    heading: "rm の注意点と使い分け",
                    body: "• rm ファイル: 名前への参照を削除（通常の復元は保証されない）\n• rm -i ファイル: 確認してから削除\n• rm -r ディレクトリ: ディレクトリ全体を削除\n• rm -f: 強制削除（確認なし）- 危険！\n\n削除後の通常操作での復元は保証されません。重要データは別媒体・復元可能性・保持方針を確認して、必要な許可を得てから操作します。",
                    codeSample: nil,
                    tip: nil
                )
            ]
        ))
    ),
    Lesson(
        title: "rm - ファイル削除クエスト",
        emoji: "🎯",
        estimatedMinutes: 6,
        content: .quest(QuestLesson(
            scenario: "研修用の模擬フォルダで old_run.log 一件だけが不要と確認済みです。必要な他のログは残します。実ファイルには触れません。",
            prompt: "確認済みの old_run.log 一件だけを削除する完全なコマンドを選んでください。",
            hint: "rm old_run.log で削除できます。実務では rm -i で確認しながら削除することをお勧めします。",
            answer: "rm old_run.log",
            options: [
                CommandOption(label: "rm old_run.log", command: "rm old_run.log", icon: "trash"),
                CommandOption(label: "mv old_run.log archive/", command: "mv old_run.log archive/", icon: "arrow.right"),
                CommandOption(label: "rmdir old_run.log", command: "rmdir old_run.log", icon: "trash.fill"),
            ],
            simulatedOutput: "[模擬] $ rm old_run.log\n$ ls\nkeep.log  README.md",
            successMessage: "確認済みの不要ログだけを模擬環境で削除しました"
        ))
    ),
    // Combined scenario lesson
    Lesson(
        title: "ファイル操作の複合シナリオ",
        emoji: "📋",
        estimatedMinutes: 15,
        content: .scenario(ScenarioLesson(
            setup: "新しいレビュー用プロジェクトを整理します。settings.ini は後で編集するため控えが必要です。session.tmp は後で調査するので archive/ に保管し、scratch.log は確認済みの不要な試験ログです。README.md は残します。すべて模擬ファイルです。",
            goal: "残す・移す・取り除くという目的を見極め、控えの確認と削除対象の判断をしてから次の操作へ進む",
            steps: [
                ScenarioStep(
                    prompt: "編集前の settings.ini を残し、同じ中身の snapshot.ini を新しく用意します。実行後、元と控えは両方あるでしょうか？",
                    hint: "元を残す操作を選び、最初に元のファイル名、次に新しい控えの名前を指定します。",
                    answer: transferBackupPractice.command,
                    options: [],
                    simulatedOutput: transferBackupPractice.simulatedOutput,
                    typedPractice: transferBackupPractice,
                    reasoningQuestion: transferBackupPractice.reasoningQuestion
                ),
                ScenarioStep(
                    prompt: "session.tmp は後で調査します。元の場所には残さず、既存の archive/ に保管してください。設定と控えには触れません。",
                    hint: "後から必要なファイルなので削除はしません。二重に残さず、保管先のディレクトリを指定します。",
                    answer: transferArchivePractice.command,
                    options: [],
                    simulatedOutput: transferArchivePractice.simulatedOutput,
                    typedPractice: transferArchivePractice,
                    reasoningQuestion: transferArchivePractice.reasoningQuestion
                ),
                ScenarioStep(
                    prompt: "scratch.log は不要だと確認済みです。この1件だけを取り除き、設定・控え・README・保管したログは残してください。ワイルドカードや強制オプションは不要です。",
                    hint: "確認済みの不要ファイル名だけを明示します。実端末では確認やバックアップが大切です。この練習は模擬環境だけです。",
                    answer: transferCleanupPractice.command,
                    options: [],
                    simulatedOutput: transferCleanupPractice.simulatedOutput,
                    typedPractice: transferCleanupPractice
                ),
            ],
            finaleMessage: "✅ 目的ごとに操作を選び、必要なファイルを残せました！"
        ))
    ),
    // Basics quiz (Chapter 3)
    Lesson(
        title: "ファイル操作の深掘りテスト",
        emoji: "✅",
        estimatedMinutes: 12,
        content: .quiz(QuizLesson(
            questions: [
                QuizQuestion(
                    question: "cp -r src/ dst/ を実行した。src ディレクトリが存在して dst が存在しない場合、結果は？",
                    choices: [
                        "dst/ という名前のディレクトリが新規作成され、src の内容がコピーされる",
                        "エラーになる（dst がないため）",
                        "src が dst にリネームされる",
                        "src の内容が /tmp/dst に保存される"
                    ],
                    correctIndex: 0,
                    explanation: "cp -r は宛先が存在しない場合、宛先ディレクトリを新規作成してコピーします。一方、dst/ が既に存在する場合は dst/src/ というサブディレクトリが作られます。この挙動の違いは実務でよく混乱の原因になります。"
                ),
                QuizQuestion(
                    question: "mv a.txt b.txt を実行したとき、b.txt が既に存在していた場合どうなる？",
                    choices: [
                        "確認なしで b.txt は上書きされ、a.txt は削除される",
                        "エラーになりどちらも変わらない",
                        "a.txt と b.txt が両方残る",
                        "a.txt_bak という名前で保存される"
                    ],
                    correctIndex: 0,
                    explanation: "mv はデフォルトで確認なく上書きします。既存ファイルを誤って消す事故を防ぐには mv -i（interactive）オプションを使います。-i を付けると上書き前に確認を求めます。cp も同様です。"
                ),
                QuizQuestion(
                    question: "GNU rm のルート保護が有効な環境でも、利用者の重要な別フォルダが再帰削除の対象になる可能性はあるか？",
                    choices: [
                        "ある。ルート保護だけでは別の重要なパスを守れないため、対象・許可・保全を確認する",
                        "ない。すべての重要フォルダが自動的に保護される",
                        "ない。重要ファイルは常にゴミ箱へ移動する",
                        "ない。管理者なら削除の危険がなくなる"
                    ],
                    correctIndex: 0,
                    explanation: "GNU rm は既定でルートディレクトリそのものへの再帰削除を拒む保護がありますが、任意の重要なディレクトリの誤削除を防ぐ仕組みではありません。実行せず、対象・許可・バックアップ・復元可能性を先に確認します。"
                ),
                QuizQuestion(
                    question: "cp コマンドでファイルのタイムスタンプ・権限・オーナー情報も含めてコピーするオプションは？",
                    choices: [
                        "cp -p（preserve: 属性を保持）",
                        "cp -a（archive、再帰・リンク・属性保持を試みる）",
                        "どちらも属性保持を試みる（-a はさらに再帰・リンク等も対象）",
                        "cp -x"
                    ],
                    correctIndex: 2,
                    explanation: "cp -p はモード・所有者・時刻の保持を試みます。GNU cp -a は -dR --preserve=all 相当のアーカイブモードです。権限やファイルシステム差で保持できない属性もあります。コピーだけで完全なバックアップを保証しません。"
                ),
                QuizQuestion(
                    question: "rm でファイルを削除した後、同じ容量のファイルで回復を試みたが失敗した。なぜか？",
                    choices: [
                        "rm は名前とinodeの対応を取り除く。復元可能性は残るリンク・使用中のファイル・ストレージ等に依存する",
                        "rm はファイルを暗号化して削除するため",
                        "削除後は即座にディスクから消去されるため",
                        "ゴミ箱に移動されるが容量が足りないため"
                    ],
                    correctIndex: 0,
                    explanation: "rm はディレクトリエントリ（ファイル名→inodeの対応）を取り除きます。最後のハードリンクと開いている参照がなくなると領域が解放されますが、ストレージ・暗号化・TRIM等で状態は異なります。同容量の別ファイルを作っても元データが戻るとは限りません。重要ファイルは復元可能なバックアップから戻します。"
                ),
            ]
        ))
    ),
]

let basicsCourse = Course(
    level: .basics,
    title: "Linuxの基本",
    subtitle: "ターミナルの世界へようこそ",
    description: "Linuxの基礎から始めます。ターミナル操作、ファイルシステム、基本コマンドを習得します。",
    emoji: "🐧",
    estimatedMinutes: 90,
    chapters: [
        Chapter(
            number: 1,
            title: "Linuxの世界へようこそ",
            summary: "カーネル・ディストリビューション・シェルの仕組みを理解し、コマンド実行の本質を掴む",
            lessons: [
                // ─── 学習 1 ──────────────────────────────────────────────
                Lesson(
                    title: "カーネル・ディストリビューション・GNU",
                    emoji: "🐧",
                    estimatedMinutes: 8,
                    content: .concept(ConceptLesson(
                        headline: "「Linux」は厳密にはカーネルの名前",
                        sections: [
                            ConceptSection(
                                heading: "Linux カーネルとは",
                                body: "Linux（厳密には「Linuxカーネル」）は、ハードウェアとソフトウェアを仲介する OS の中核部品です。CPU・メモリ・ストレージ・ネットワークデバイスを直接制御し、プロセス管理・メモリ管理・ファイルシステムなどを担当します。\n\nLinus Torvalds が 1991 年に発表し、現在は世界規模のコミュニティで開発が続いています。",
                                codeSample: "uname -r\n# カーネルバージョンを確認: 5.15.0-91-generic",
                                tip: "「Linux を使う」というとき、実際には Linux カーネル + GNU ツール群 + パッケージ管理ツールなどがセットになった「ディストリビューション」を使っています"
                            ),
                            ConceptSection(
                                heading: "ディストリビューションとは",
                                body: "カーネルだけではコンピュータは操作できません。コマンドラインツール・パッケージ管理・デフォルト設定などをまとめてパッケージ化したものが「ディストリビューション（ディストロ）」です。\n\n主要なディストリビューション：\n• Ubuntu / Debian 系: apt でパッケージ管理。開発用途や企業サーバーで広く利用。\n• Red Hat Enterprise Linux (RHEL) / CentOS 系: yum/dnf でパッケージ管理。エンタープライズ本番環境で採用多数。\n• Fedora: RHEL の実験場。最新技術をいち早く試せる。\n• Arch Linux: 最小構成から自分でカスタマイズ。学習目的に人気。\n\n本番サーバーでは RHEL/Ubuntu が圧倒的シェアを持ちます。",
                                codeSample: "cat /etc/os-release\n# ディストリビューション名とバージョンを確認",
                                tip: nil
                            ),
                            ConceptSection(
                                heading: "GNU とフリーソフトウェア",
                                body: "GNU プロジェクト（Richard Stallman 主導）は、ls・cp・grep などの基本コマンドを自由に使えるよう開発しました。これらを「GNU ツール」と呼びます。\n\nGNU ツールと Linux カーネルを組み合わせた環境を GNU/Linux と呼ぶこともあります。すべての Linux 環境が GNU ツールに依存するわけではありません。\n\nGPL ライセンス（GNU General Public License）は利用・改変・再配布の自由を定め、対象コードの配布時には対応するソースの提供などの条件を課します。これが「オープンソース」の核心で、商用製品にも組み込みが可能なため、Linux は多くのサーバーや組み込み機器などで利用されています。",
                                codeSample: nil,
                                tip: "Android も Linux カーネルの上で動いています"
                            )
                        ]
                    ))
                ),
                // ─── 学習 2 ──────────────────────────────────────────────
                Lesson(
                    title: "シェルの種類とコマンド実行の仕組み",
                    emoji: "⌨️",
                    estimatedMinutes: 10,
                    content: .concept(ConceptLesson(
                        headline: "シェルはユーザーとカーネルを繋ぐ翻訳者",
                        sections: [
                            ConceptSection(
                                heading: "ターミナルとシェルの違い",
                                body: "混同されがちですが、役割が異なります。\n\n• ターミナル（端末エミュレータ）: 文字の入出力を行うウィンドウプログラム。画面に文字を表示するだけで、コマンドを解釈する能力はない。\n• シェル: コマンドを解釈し、カーネルへ命令を渡すプログラム。bash、sh、zsh などが「シェル」。\n\n「ターミナルを開く」→ ターミナルが bash などのシェルを起動→ ユーザーのコマンドをシェルが解釈 → カーネルへ渡す、という流れです。",
                                codeSample: "printf '%s\\n' \"$SHELL\"\n# 通常はログインシェルの設定値。現在実行中のシェルとは限らない\nps -p $$ -o comm=\n# 現在のシェルプロセスの名前を確認する一例",
                                tip: nil
                            ),
                            ConceptSection(
                                heading: "主要なシェルの種類",
                                body: "• sh（Bourne Shell）: 最も古い標準シェル。POSIX 標準に準拠。Ubuntu では /bin/sh → dash へのシンボリックリンク。\n• bash（Bourne Again Shell）: sh の機能拡張版。Linux のデフォルトで最も広く使われる。\n• zsh（Z Shell）: bash 互換 + 高機能補完・プロンプトカスタマイズ。macOS のデフォルト。\n• ksh（Korn Shell）: 商用 Unix での採用が多い。POSIX 準拠。\n• dash: Ubuntu の /bin/sh 実態。bash より高速で軽量。POSIX 準拠。\n\n「bash スクリプト」と「sh スクリプト」の互換性：POSIX sh の範囲で書けば通常 Bash でも動作しますが、Bash独自構文や環境依存の外部コマンドには互換性の保証がありません。",
                                codeSample: "#!/bin/bash   # bash で実行（bash 拡張機能が使える）\n#!/bin/sh      # POSIX sh で実行（最大の移植性）",
                                tip: "本番環境用の汎用スクリプトは #!/bin/sh を使うと、異なるディストリビューションでも動作します"
                            ),
                            ConceptSection(
                                heading: "コマンドが実行される仕組み（PATH）",
                                body: "ターミナルで「ls」と入力したとき、シェルはどうやって ls プログラムを見つけるのか？\n\n1. シェルはまず構文、エイリアス、シェル関数、組み込みコマンドなどを解決（動作順はシェルによる）\n2. 外部コマンドは PATH の順序やコマンド検索キャッシュを参照\n3. PATH に含まれるディレクトリでコマンドファイルを発見 → 実行\n\nPATH はコロン（:）区切りのディレクトリリスト。通常 /usr/bin:/bin:/usr/local/bin など。\n\n「command not found」エラーは「PATH 上にコマンドが存在しない」を意味します。",
                                codeSample: "echo $PATH\n# /usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin\ntype ls\n# ls is hashed (/bin/ls)  ← 外部コマンド\ntype cd\n# cd is a shell builtin  ← 組み込みコマンド",
                                tip: nil
                            )
                        ]
                    ))
                ),
                // ─── 学習 3 ──────────────────────────────────────────────
                Lesson(
                    title: "Linuxファイルシステム階層（FHS）",
                    emoji: "🗂️",
                    estimatedMinutes: 8,
                    content: .concept(ConceptLesson(
                        headline: "どこに何があるかを知る",
                        sections: [
                            ConceptSection(
                                heading: "FHS（Filesystem Hierarchy Standard）",
                                body: "Linux のディレクトリ構造は FHS という標準で定義されており、標準は配置の目安ですが、実際の場所はディストリビューション・設定・コンテナなどで異なります。\n\n主要なディレクトリ：\n• / （ルート）: 全ての起点\n• /bin: 基本コマンド（ls, cp, mv など）→ 多くの環境で /usr/bin へのリンク\n• /sbin: システム管理コマンド（fdisk, ifconfig など）\n• /etc: 設定ファイル（nginx.conf, sshd_config など）\n• /var: 変動するデータ（ログ /var/log, キャッシュ /var/cache など）\n• /home: ユーザーのホームディレクトリ（/home/user）\n• /root: root ユーザーのホームディレクトリ\n• /tmp: 一時ファイル（削除の時期は環境の方針による）\n• /usr: ユーザー向けプログラム（/usr/bin, /usr/lib, /usr/share）\n• /proc: プロセス情報（仮想ファイルシステム）\n• /dev: デバイスファイル",
                                codeSample: "ls /etc | head -10\n# 設定ファイルを確認\ntail -20 /var/log/syslog\n# システムログを確認",
                                tip: "/proc/cpuinfo や /proc/meminfo のように、カーネル情報がファイルとして見える「全てはファイル」という Unix 哲学が Linux にも受け継がれています"
                            ),
                            ConceptSection(
                                heading: "プロンプトを正確に読む",
                                body: "プロンプトの形式: ユーザー名@ホスト名:カレントディレクトリ 記号\n\n例: admin@web01:/etc/nginx$\n• admin: ログインユーザー名\n• web01: マシン名（ホスト名）\n• /etc/nginx: 現在いるディレクトリ（絶対パス）\n• $: 一般ユーザーの表示に多い（root は # が多い）\n\n⚠️ プロンプトは自由に変更できます。現在の有効UIDは id -u で確認し、0なら root です。表示だけで権限を断定しないでください。",
                                codeSample: "user@server:~$      # 一般ユーザー、ホームディレクトリ\nroot@server:/var#   # 典型的な表示例。実際の権限は id -u、現在地は pwd で確認",
                                tip: nil
                            )
                        ]
                    ))
                ),
                // ─── 問題 ─────────────────────────────────────────────────
                Lesson(
                    title: "Linux基礎・シェル・FHS 理解テスト",
                    emoji: "🎯",
                    estimatedMinutes: 12,
                    content: .quiz(QuizLesson(
                        questions: [
                            QuizQuestion(
                                question: "次のプロンプトを見てください。\n\nadmin@web01:/etc/nginx$\n\nこのユーザーは root 権限を持っているか？",
                                choices: [
                                    "持っていない（$ は一般ユーザーを示す）",
                                    "持っている（admin という名前だから）",
                                    "判断できない",
                                    "持っている（/etc ディレクトリにいるから）"
                                ],
                                correctIndex: 2,
                                explanation: "プロンプトは設定で変更でき、$ や # だけでは現在の有効UIDを証明できません。id -u で有効UIDが0かを確認します。sudo の許可範囲も別の情報です。"
                            ),
                            QuizQuestion(
                                question: "#!/bin/sh で始まるスクリプトを bash で実行したとき、動作は？",
                                choices: [
                                    "POSIX sh の範囲で書かれていれば通常動く（bash が内容を解釈する）",
                                    "必ず動かない（シェルが違うため）",
                                    "bash は sh スクリプトを読めない",
                                    "#!/bin/sh は bash を指定するシェバング"
                                ],
                                correctIndex: 0,
                                explanation: "bash は Bourne Again Shell の略で sh の機能を包含しています。sh 準拠で書かれたスクリプトは bash で実行しても基本的に動きます。逆に bash 固有の拡張機能（配列、[[ ]] など）を使うと sh では動きません。"
                            ),
                            QuizQuestion(
                                question: "システムの Nginx 設定ファイルを編集したい。どのディレクトリを探すべきか？",
                                choices: [
                                    "/etc",
                                    "/var/nginx",
                                    "/usr/bin",
                                    "/home/nginx"
                                ],
                                correctIndex: 0,
                                explanation: "/etc はシステム全体の設定ファイルを格納する FHS の標準ディレクトリです。Nginx の場合 /etc/nginx/nginx.conf、Apache なら /etc/apache2/ などに設定ファイルがあります。/var はログやキャッシュ、/usr/bin はコマンドの実体が置かれます。"
                            ),
                            QuizQuestion(
                                question: "type cd を実行したところ「cd is a shell builtin」と表示された。これは何を意味するか？",
                                choices: [
                                    "cd はシェルに組み込まれた命令で、ファイルとしてディスク上には存在しない",
                                    "cd は /bin/cd にある外部コマンド",
                                    "cd はインストールが必要なツール",
                                    "cd は使用不可能な状態にある"
                                ],
                                correctIndex: 0,
                                explanation: "cd・echo・type・export などは「シェル組み込みコマンド（built-in）」です。外部プロセスを起動せずシェル自身が処理するため高速です。一方 ls や cp は /bin/ls のような実ファイルを持つ「外部コマンド」で、シェルが新しいプロセスを fork して実行します。"
                            ),
                            QuizQuestion(
                                question: "コマンドを実行したら「command not found」になった。最も可能性が高い原因は？",
                                choices: [
                                    "コマンドが PATH の通ったディレクトリに存在しない（未インストール or パスが通っていない）",
                                    "メモリ不足",
                                    "ファイルの読み取り権限がない",
                                    "ディスクが満杯"
                                ],
                                correctIndex: 0,
                                explanation: "「command not found」はシェルが PATH 上のどのディレクトリを検索してもコマンドが見つからなかった場合に表示されます。コマンドが未インストール、または /usr/local/bin など PATH に含まれていないディレクトリにある場合に発生します。which コマンドや type コマンドでコマンドの場所を調べられます。"
                            ),
                            QuizQuestion(
                                question: "Ubuntu では /bin/sh の実態は bash ではなく dash である。その主な理由は？",
                                choices: [
                                    "dash は POSIX 準拠で bash より軽量・高速なため、システム起動スクリプトの実行が速くなる",
                                    "bash は Ubuntu にインストールされていないため",
                                    "dash の方が多くの機能を持つため",
                                    "bash は GPL ライセンスでない"
                                ],
                                correctIndex: 0,
                                explanation: "Ubuntu は起動速度改善のため /bin/sh → dash（Debian Almquist Shell）を使っています。dash は bash より大幅に小さく高速です。POSIX 準拠スクリプトであれば dash で問題なく動作します。bash は別途 /bin/bash として存在し、ユーザーのデフォルトシェルとして通常使われます。"
                            ),
                        ]
                    ))
                ),
            ]
        ),
        Chapter(
            number: 2,
            title: "ファイルシステムナビゲーション",
            summary: "pwd, ls, cd でファイルシステムを自由に移動する",
            lessons: [
                Lesson(
                    title: "pwd - 現在位置の確認",
                    emoji: "📍",
                    estimatedMinutes: 8,
                    content: .concept(ConceptLesson(
                        headline: "ファイルシステムはツリー構造",
                        sections: [
                            ConceptSection(
                                heading: "pwd コマンドの役割",
                                body: "pwd（Print Working Directory）は、現在いるディレクトリの絶対パスを表示します。\n\nLinux のファイルシステムはツリー構造で、常に「どこのフォルダにいるのか」を意識する必要があります。pwd を実行することで、現在位置を確認できます。",
                                codeSample: "pwd\n# 出力例: /home/user/Documents",
                                tip: "ディレクトリ移動後は pwd で現在位置を確認する習慣をつけましょう"
                            ),
                            ConceptSection(
                                heading: "絶対パスと相対パス",
                                body: "• 絶対パス: / から始まるパス（例: /home/user）\n• 相対パス: 現在位置から見たパス（例: Documents）\n\npwd は絶対パスを表示するため、現在の正確な位置を知ることができます。",
                                codeSample: nil,
                                tip: nil
                            )
                        ]
                    ))
                ),
                Lesson(
                    title: "pwd - 現在位置クエスト",
                    emoji: "🎯",
                    estimatedMinutes: 6,
                    content: .quest(QuestLesson(
                        scenario: "作業環境には同じ名前のメモが複数のフォルダにあります。編集する前に、いま作業している場所がどこか確認します。現在地はまだ分かっていません。",
                        prompt: "今いる場所を変更せずに絶対パスを表示するコマンドを入力してください。今回はファイル名を指定する必要はありません。",
                        hint: "現在の作業ディレクトリ（Print Working Directory）を表示する操作を使います。",
                        answer: locatePractice.command,
                        options: [],
                        simulatedOutput: locatePractice.simulatedOutput,
                        successMessage: "✅ 変更前に現在地を確認しました",
                        typedPractice: locatePractice
                    ))
                ),
                Lesson(
                    title: "ls - ファイル一覧表示",
                    emoji: "📂",
                    estimatedMinutes: 8,
                    content: .concept(ConceptLesson(
                        headline: "フォルダの内容を見る",
                        sections: [
                            ConceptSection(
                                heading: "ls コマンドの目的",
                                body: "ls（List）は、現在のディレクトリに含まれるファイルとフォルダの一覧を表示します。\n\nGUI では、フォルダをダブルクリックして中身を見ますが、CLI では ls コマンドで中身を確認します。",
                                codeSample: "ls\n# 出力例:\n# Desktop  Documents  Downloads  Music",
                                tip: "ls -l で詳細情報（権限、サイズ、更新日時など）を表示できます"
                            ),
                            ConceptSection(
                                heading: "よく使う ls のオプション",
                                body: "• ls: 基本的なファイル一覧\n• ls -l: 詳細情報付き（権限、所有者、サイズ、更新日）\n• ls -a: 隠しファイル（. で始まるファイル）も表示\n• ls -h: ファイルサイズを人間が読みやすい形式で表示",
                                codeSample: "ls -lh",
                                tip: nil
                            )
                        ]
                    ))
                ),
                Lesson(
                    title: "ls - ファイル一覧クエスト",
                    emoji: "🎯",
                    estimatedMinutes: 6,
                    content: .quest(QuestLesson(
                        scenario: "プロジェクト内の reports フォルダにあるファイルの権限・サイズを調べたい。現在の作業場所は変更しません。",
                        prompt: "reports の内容を長形式（-l）で表示する完全なコマンドを入力してください。今回は -l 単独を使います。",
                        hint: "一覧を表示するコマンドに長形式のオプション、対象フォルダを指定します。",
                        answer: reportListPractice.command,
                        options: [],
                        simulatedOutput: reportListPractice.simulatedOutput,
                        successMessage: "✅ reports の名前・権限・サイズを確認しました",
                        typedPractice: reportListPractice
                    ))
                ),
                Lesson(
                    title: "cd - ディレクトリ移動",
                    emoji: "🚀",
                    estimatedMinutes: 8,
                    content: .concept(ConceptLesson(
                        headline: "ファイルシステムを移動する",
                        sections: [
                            ConceptSection(
                                heading: "cd コマンドの役割",
                                body: "cd（Change Directory）は、現在のディレクトリを別のディレクトリに変更します。\n\nGUI では、フォルダをダブルクリックして開きますが、CLI では cd コマンドで移動します。移動後、pwd で現在位置を確認できます。",
                                codeSample: "cd Documents\n# 移動後\npwd\n# /home/user/Documents",
                                tip: "cd ~ でホームディレクトリに移動、cd .. で親ディレクトリに移動できます"
                            ),
                            ConceptSection(
                                heading: "cd の使い方と特殊パス",
                                body: "• cd フォルダ名: 指定フォルダに移動（相対パス）\n• cd /絶対パス: 絶対パスで移動\n• cd ~: ホームディレクトリに移動\n• cd ..: 親ディレクトリに移動\n• cd: ホームディレクトリに移動（引数なし）",
                                codeSample: nil,
                                tip: nil
                            )
                        ]
                    ))
                ),
                Lesson(
                    title: "cd - ナビゲーションクエスト",
                    emoji: "🎯",
                    estimatedMinutes: 6,
                    content: .quest(QuestLesson(
                        scenario: "現在は /home/learner/workshop にいます。その中に既存の examples フォルダがあります。次の作業の起点を examples に変更したい。ファイル自体は移動しません。",
                        prompt: "examples/ に作業場所を変更する完全なコマンドを入力してください。実行後に pwd と一覧で移動先を確認します。",
                        hint: "cd の後に、今いる場所を基準としたフォルダ名、または絶対パスを指定します。",
                        answer: enterExamplePractice.command,
                        options: [],
                        simulatedOutput: enterExamplePractice.simulatedOutput,
                        successMessage: "✅ examples に移動し、作業場所を確認しました",
                        typedPractice: enterExamplePractice
                    ))
                ),
                // ─── 問題（クイズ）────────────────────────────────────────
                Lesson(
                    title: "ナビゲーション 理解テスト",
                    emoji: "🗺️",
                    estimatedMinutes: 10,
                    content: .quiz(QuizLesson(
                        questions: [
                            QuizQuestion(
                                question: "ls -l の出力を見てください。\n\n-rw-r--r-- 2 alice web 4096 Jan 15 report.txt\n\n「2」は何を意味するか？",
                                choices: [
                                    "ハードリンク数（この inode を指すリンクが2つある）",
                                    "ファイルのバージョン番号",
                                    "グループに属するユーザー数",
                                    "書き込み権限のビット値"
                                ],
                                correctIndex: 0,
                                explanation: "ls -l では権限文字列に続く第2フィールドがハードリンク数です。通常ファイルでは同じinodeへの名前の数を表します。ディレクトリの数え方はファイルシステムによって異なります。"
                            ),
                            QuizQuestion(
                                question: "現在 /var/www/html/project にいる。\ncd ../../ を実行後、pwd が返す値は？",
                                choices: [
                                    "/var/www",
                                    "/var",
                                    "/var/www/html",
                                    "/"
                                ],
                                correctIndex: 0,
                                explanation: "cd .. は1段上の親ディレクトリへ移動します。cd ../../ は2段上なので、/var/www/html/project → /var/www/html → /var/www となります。パスを手で追って確認する習慣をつけましょう。"
                            ),
                            QuizQuestion(
                                question: "ls -l の出力の先頭文字が d で始まるエントリ（例: drwxr-xr-x）は何を示すか？",
                                choices: [
                                    "ディレクトリ",
                                    "ダイナミックリンクライブラリ",
                                    "削除済みファイル",
                                    "デバイスファイル"
                                ],
                                correctIndex: 0,
                                explanation: "ls -l の先頭文字はファイルタイプを示します。d=ディレクトリ、-=通常ファイル、l=シンボリックリンク、c=キャラクタデバイス、b=ブロックデバイス、p=パイプ、s=ソケット。実務で頻出の区別です。"
                            ),
                            QuizQuestion(
                                question: "ホームディレクトリ /home/alice にいるとき cd を引数なしで実行し、その後 pwd を実行した。結果は？",
                                choices: [
                                    "/home/alice（引数なし cd はホームへ戻る）",
                                    "/ （ルートへ移動）",
                                    "何も起きない（引数なしは無効）",
                                    "エラーになる"
                                ],
                                correctIndex: 0,
                                explanation: "cd を引数なしで実行すると、環境変数 HOME に設定されたディレクトリ（通常は /home/ユーザー名）へ移動します。cd ~ も同じ動作です。深いディレクトリにいて素早くホームへ戻りたい場合に使います。"
                            ),
                            QuizQuestion(
                                question: "ls を実行すると .bashrc が表示されなかった。原因は？",
                                choices: [
                                    ".（ドット）で始まるファイルは ls のデフォルト出力で非表示になる",
                                    ".bashrc はシステムファイルで通常ユーザーには見えない",
                                    "ファイルが存在しない",
                                    "ls は txt ファイルしか表示しない"
                                ],
                                correctIndex: 0,
                                explanation: "Linux では . で始まるファイル・ディレクトリは「隠しファイル」として扱われ、ls のデフォルト出力には含まれません。ls -a（または ls -la で詳細付き）で表示できます。.bashrc .gitignore .env などの設定ファイルに多く使われます。"
                            ),
                        ]
                    ))
                ),
            ]
        ),
        Chapter(
            number: 3,
            title: "ファイル操作マスター",
            summary: "cp, mv, rm を組み合わせて実践的なファイル管理",
            lessons: basicsCourseLessons
        ),
    ]
)

// MARK: - Standard Course
let standardCourse = Course(
    level: .standard,
    title: "テキスト処理と権限",
    subtitle: "grep, sed, chmod をマスター",
    description: "ファイル操作の応用、テキスト検索・処理、権限管理を学びます。",
    emoji: "⚙️",
    estimatedMinutes: 120,
    chapters: [
        Chapter(
            number: 4,
            title: "テキストを検索・操作する",
            summary: "grep, sed で強力なテキスト処理",
            lessons: [
                Lesson(
                    title: "grep - テキストを検索する",
                    emoji: "🔍",
                    estimatedMinutes: 8,
                    content: .concept(ConceptLesson(
                        headline: "ファイル内から特定の行を見つける",
                        sections: [
                            ConceptSection(
                                heading: "grep コマンドの役割",
                                body: "grep（Global Regular Expression Print）は、ファイルやパイプからテキストを検索し、マッチした行を表示するコマンドです。\n\nログファイルからエラーだけを抽出したり、ファイルから特定の単語を含む行を見つけたりするとき、grep は必須ツールです。",
                                codeSample: "grep ERROR application.log\n# 出力: ERROR を含む行だけが表示される\ngrep \"connection\" *.txt\n# 複数ファイルから検索",
                                tip: "grep は大文字小文字を区別します。区別したくない場合は -i オプション"
                            ),
                            ConceptSection(
                                heading: "よく使う grep のオプション",
                                body: "• grep パターン ファイル: パターンを含む行を表示\n• grep -i: 大文字小文字を区別しない\n• grep -r: ディレクトリ内を再帰的に検索\n• grep -n: マッチした行の行番号も表示\n• grep -v: パターンに「マッチしない」行を表示（逆マッチ）\n• grep -c: マッチした行の件数だけを表示",
                                codeSample: "grep -r \"TODO\" .\n# 現在のディレクトリ以下から \"TODO\" を含むファイル行を全て探す",
                                tip: nil
                            )
                        ]
                    ))
                ),
                Lesson(
                    title: "grep - テキスト検索クエスト",
                    emoji: "🎯",
                    estimatedMinutes: 6,
                    content: .quest(QuestLesson(
                        scenario: "service.log には複数の種類の記録が混在しています。調査のため、大文字の WARNING が含まれる行だけを抜き出したい。元のログは変更しません。",
                        prompt: "service.log から大文字の WARNING を含む行を表示する完全なコマンドを入力してください。今回は大文字と小文字を区別し、行だけを表示します。",
                        hint: "grep の後に探す文字、次に対象ファイルを指定します。大文字と小文字を区別するため -i は使いません。",
                        answer: serviceGrepPractice.command,
                        options: [],
                        simulatedOutput: serviceGrepPractice.simulatedOutput,
                        successMessage: "✅ WARNING の記録だけを確認しました",
                        typedPractice: serviceGrepPractice
                    ))
                ),
                Lesson(
                    title: "sed - テキストを置換する",
                    emoji: "✏️",
                    estimatedMinutes: 8,
                    content: .concept(ConceptLesson(
                        headline: "テキストを一括置換する",
                        sections: [
                            ConceptSection(
                                heading: "sed コマンドの役割",
                                body: "sed（Stream Editor）は、ファイルのテキストを検索して置換（または削除）するコマンドです。\n\nグローバル置換や条件付き置換、複数行の削除など、高度なテキスト処理ができます。ログファイルの機密情報を隠したり、設定ファイルの値を一括変更したりするときに使用します。",
                                codeSample: "sed 's/old/new/g' file.txt\n# file.txt 内の「old」を「new」に全て置換\nsed -i 's/old/new/g' file.txt\n# ファイルを直接編集(-i オプション)",
                                tip: "g フラグなしの場合、1行につき最初にマッチした1つだけが置換されます"
                            ),
                            ConceptSection(
                                heading: "sed の基本構文と g フラグ",
                                body: "• s/old/new/: 最初の1つだけを置換\n• s/old/new/g: 1行内の「全て」を置換（global）\n• sed '5s/old/new/': 5行目だけを置換\n• sed '1,10s/old/new/g': 1〜10行目を置換\n• sed 's/^/prefix-/': 行の先頭に追加\n• sed 's/$/-suffix/': 行の末尾に追加",
                                codeSample: nil,
                                tip: nil
                            )
                        ]
                    ))
                ),
                Lesson(
                    title: "sed - テキスト置換クエスト",
                    emoji: "🎯",
                    estimatedMinutes: 6,
                    content: .quest(QuestLesson(
                        scenario: "routing.conf には staging が一行に複数回出てくる設定があります。production へ変えた結果を事前に確認したい。まだ元の設定ファイルは変更しません。",
                        prompt: "routing.conf の staging をすべて production に置換した結果を表示する完全なコマンドを入力してください。",
                        hint: "sed の置換式は s/旧文字/新文字/g です。末尾の g で一行内のすべてを置換します。-i はファイルを直接編集するため今回は使いません。",
                        answer: routingSedPractice.command,
                        options: [],
                        simulatedOutput: routingSedPractice.simulatedOutput,
                        successMessage: "✅ 全置換の結果を確認し、元の設定を保持しました",
                        typedPractice: routingSedPractice
                    ))
                ),
                Lesson(
                    title: "grep 実践クイズ",
                    emoji: "🧪",
                    estimatedMinutes: 10,
                    content: .quiz(QuizLesson(
                        questions: [
                            QuizQuestion(
                                question: "次の2つのコマンドで出力が異なるのはどんな場合か？\n\nA: grep 'error' app.log\nB: grep -i 'error' app.log",
                                choices: [
                                    "ログに「Error」や「ERROR」が含まれる行がある場合（A は一致しないが B は一致する）",
                                    "常に同じ結果になる",
                                    "A の方がより多くの行を返す",
                                    "B はファイルを変更してしまう"
                                ],
                                correctIndex: 0,
                                explanation: "grep はデフォルトで大文字小文字を区別します。-i を付けると区別しなくなります。実務のログは ERROR、Error、error など表記が混在することがあるため、ログ解析では -i を使うことが多いです。"
                            ),
                            QuizQuestion(
                                question: "cat app.log | grep CRITICAL | wc -l を実行したら「0」と表示された。正確に何を意味するか？",
                                choices: [
                                    "wc に渡った改行が0個だった。一致なし・読み取りエラーなどの区別は別途確認が必要",
                                    "app.log が空ファイルだった",
                                    "grep が実行に失敗した",
                                    "wc -l は0を表示しない（最低1）"
                                ],
                                correctIndex: 0,
                                explanation: "wc -l は標準入力の改行を数えます。grep に一致する行がなければ通常0です。しかし読み取りエラーや条件の間違いでも0になり得ます。grepの終了状態や対象ログの読み取り・期間を確認し、0だけでサービス正常とは断定しません。"
                            ),
                            QuizQuestion(
                                question: "grep -l 'pattern' /var/log/*.log の出力は何か？",
                                choices: [
                                    "pattern を含む行ではなく、pattern を含むファイル名の一覧",
                                    "pattern を含む行と行番号",
                                    "pattern を含まないファイルの一覧",
                                    "pattern が何行あるかを各ファイルごとに表示"
                                ],
                                correctIndex: 0,
                                explanation: "-l（lowercase L）は list の意。マッチした行の内容ではなく、マッチが見つかったファイル名だけを表示します。複数のログファイルから「このパターンを含むログはどれか」を調べるときに便利です。-c はマッチ件数を、-n は行番号を表示します。"
                            ),
                        ]
                    ))
                ),
                Lesson(
                    title: "ログ解析の実務シナリオ",
                    emoji: "📊",
                    estimatedMinutes: 14,
                    content: .scenario(ScenarioLesson(
                        setup: "模擬サーバーの application.log について、担当者からエラー記録の状況を報告してほしいと頼まれました。ログを読み、予想し、結果から何を報告できるかを判断しましょう。元のログは変更しません。",
                        goal: "grep とパイプで一致行数を調べ、障害件数や復旧状況と区別して報告する",
                        steps: [
                            ScenarioStep(
                                prompt: "まず短い application.log の全文を表示してください。ERROR を含む行が何行あるか予想しながら読みましょう。",
                                hint: "cat の後にログのファイル名を指定します。",
                                answer: logReadPractice.command,
                                options: [],
                                simulatedOutput: logReadPractice.simulatedOutput,
                                typedPractice: logReadPractice,
                                reasoningQuestion: logReadPractice.reasoningQuestion
                            ),
                            ScenarioStep(
                                prompt: "今見たログから ERROR の行だけを取り出します。cat の出力を | で grep に渡してください。",
                                hint: "パイプの前でログを読み、後で grep と検索する文字を指定します。",
                                answer: logFilterPractice.command,
                                options: [],
                                simulatedOutput: logFilterPractice.simulatedOutput,
                                typedPractice: logFilterPractice
                            ),
                            ScenarioStep(
                                prompt: "先に ERROR だけへ絞り、最後にその行数を数えます。予想と結果を比較しましょう。",
                                hint: "読み取り→grep による絞り込み→wc -l の順に | でつなぎます。",
                                answer: logCountPractice.command,
                                options: [],
                                simulatedOutput: logCountPractice.simulatedOutput,
                                typedPractice: logCountPractice,
                                reasoningQuestion: logCountPractice.reasoningQuestion
                            ),
                        ],
                        finaleMessage: "✅ ログを読み、一致行数と報告できる範囲を確認しました"
                    ))
                ),
                Lesson(
                    title: "テキスト処理総合クイズ",
                    emoji: "🎯",
                    estimatedMinutes: 12,
                    content: .quiz(QuizLesson(
                        questions: [
                            QuizQuestion(
                                question: "1行に「apple」が3回現れるテキストに対して、以下2つの sed コマンドの出力の違いは？\n\nA: sed 's/apple/orange/' data.txt\nB: sed 's/apple/orange/g' data.txt",
                                choices: [
                                    "A は1行につき最初の1個だけ置換、B は全ての apple を置換する",
                                    "A と B は同じ結果になる",
                                    "A は全部、B は最後の1個だけ置換",
                                    "A は行を削除、B は置換"
                                ],
                                correctIndex: 0,
                                explanation: "g フラグ（global）なしの sed は1行につき最初にマッチした1箇所だけを置換します。3回 apple が出現する行でも A では最初の1個だけ orange に変わります。設定ファイルの一括置換では g フラグを忘れると一部だけが変わり、見つかりにくいバグの原因になります。"
                            ),
                            QuizQuestion(
                                question: "sed -i 's/DEBUG/INFO/g' app.log を実行した。元のファイルはどうなるか？",
                                choices: [
                                    "ファイルそのものが書き換えられる（-i はファイルをインプレースで編集）",
                                    "app.log は変更されず、結果が標準出力に表示される",
                                    "app.log.bak というバックアップが自動作成される",
                                    "エラーになる（-i は危険なため使用不可）"
                                ],
                                correctIndex: 0,
                                explanation: "-i（in-place）オプションはファイルを直接書き換えます。バックアップなしで上書きされるため元に戻せません。安全のため sed -i.bak 's/DEBUG/INFO/g' app.log のようにバックアップ拡張子を指定するとよいです（app.log.bak が作成されます）。"
                            ),
                            QuizQuestion(
                                question: "パイプで繋いだコマンド A | B | C がある。コマンド B がエラー終了した場合、デフォルトで C は実行されるか？",
                                choices: [
                                    "される（デフォルトでパイプはエラーを伝播しない。C は B の出力を受け取り実行される）",
                                    "されない（エラーで即時中断）",
                                    "A だけ再実行される",
                                    "C はエラーコードを受け取って実行される"
                                ],
                                correctIndex: 0,
                                explanation: "bash のデフォルト動作では、パイプライン中のコマンドがエラー終了しても次のコマンドは実行されます。パイプライン全体の終了コードは最後のコマンド（C）のものになります。B のエラーに気づかず処理を続けるため、set -o pipefail を設定するか、各ステップで終了コードをチェックする習慣が重要です。"
                            ),
                        ]
                    ))
                ),
            ]
        ),
        Chapter(
            number: 5,
            title: "ファイル権限を管理する",
            summary: "chmod で権限設定をマスター",
            lessons: [
                Lesson(
                    title: "chmod - ファイル権限の基本",
                    emoji: "🔑",
                    estimatedMinutes: 10,
                    content: .concept(ConceptLesson(
                        headline: "ファイルアクセス権限を設定する",
                        sections: [
                            ConceptSection(
                                heading: "chmod コマンドの役割",
                                body: "chmod（Change Mode）は、ファイルやディレクトリのアクセス権限を変更するコマンドです。\n\nLinux では全てのファイルに「所有者」「グループ」「その他」の3つの対象に対して「読み（r）」「書き（w）」「実行（x）」の3つの権限があります。chmod でこれらを制御します。",
                                codeSample: "chmod 755 script.sh\nls -l script.sh\n# 確認例: -rwxr-xr-x ... script.sh\n# 所有者: 読み書き実行、グループ: 読み実行、他: 読み実行",
                                tip: "644・755はよくある設定例です。用途・所有者・グループ・umaskに合わせて必要な権限だけを設定します。"
                            ),
                            ConceptSection(
                                heading: "権限の数値表記（8進数）",
                                body: "権限は8進数（0〜7）で表されます。各桁は3つの権限（読み4 + 書き2 + 実行1）の合計です：\n\n• 7 = 4+2+1 = 読み書き実行（rwx）\n• 6 = 4+2   = 読み書き（rw-）\n• 5 = 4   +1 = 読み実行（r-x）\n• 4 = 4       = 読みのみ（r--）\n• 0           = 権限なし（---）\n\n例: 755 = 所有者7（rwx）, グループ5（r-x）, 他5（r-x）",
                                codeSample: "chmod 644 file.txt   # 読み書き、読み、読み\nchmod 755 script.sh  # 読み書き実行、読み実行、読み実行",
                                tip: nil
                            )
                        ]
                    ))
                ),
                Lesson(
                    title: "chmod - 権限設定クエスト",
                    emoji: "🎯",
                    estimatedMinutes: 8,
                    content: .quest(QuestLesson(
                        scenario: "あなたが所有する audit.sh は QA チームで使う確認スクリプトです。現在の権限は rw-r-----（640）。所有者は読み書き実行、所属グループ qa は読み実行、チーム外の人は権限なしにします。",
                        prompt: "読み4・書き2・実行1を使って3桁の権限を考え、audit.sh の権限を設定する完全なコマンドを入力してください。所有者とファイル内容は変更しません。",
                        hint: "chmod の後に、所有者・グループ・その他の順で各権限の合計を並べた数値、次にファイル名を指定します。",
                        answer: teamPermissionPractice.command,
                        options: [],
                        simulatedOutput: teamPermissionPractice.simulatedOutput,
                        successMessage: "✅ 必要なチームだけに実行権限を設定しました",
                        typedPractice: teamPermissionPractice
                    ))
                ),
                Lesson(
                    title: "chmod 実践シナリオ",
                    emoji: "🔐",
                    estimatedMinutes: 12,
                    content: .scenario(ScenarioLesson(
                        setup: "研修用の共有フォルダには、全利用者が実行するスクリプト、所有者だけが参照するメモ、チームで編集するレビュー資料があります。ファイルはすべて自分が所有し、内容や所有者は変えず、それぞれ目的に合う権限を設定します。実ファイルは使いません。",
                        goal: "同じ chmod でも、公開・非公開・グループ共有で必要な権限を自分で計算し、表示から利用者に許される操作と追加の確認事項を判断する",
                        steps: [
                            ScenarioStep(
                                prompt: "publish.sh は全利用者が読む・実行する研修スクリプトです。所有者だけが変更できるようにし、グループとその他には読み・実行だけを許可してください。現在は 644 です。",
                                hint: "所有者には読み4＋書き2＋実行1、グループとその他には読み4＋実行1。3桁を自分で組み立て、ファイル名と一緒に指定します。",
                                answer: publishPermissionPractice.command,
                                options: [],
                                simulatedOutput: publishPermissionPractice.simulatedOutput,
                                typedPractice: publishPermissionPractice,
                                reasoningQuestion: publishPermissionPractice.reasoningQuestion
                            ),
                            ScenarioStep(
                                prompt: "access-note.txt は所有者だけが読む参照用メモです。誤編集を避けるため所有者にも書き込み・実行は付けず、グループとその他からはすべての権限を外してください。現在は 640 です。",
                                hint: "読み取りだけの所有者、権限なしのグループ・その他。必要なビットだけを足した3桁を指定します。",
                                answer: privatePermissionPractice.command,
                                options: [],
                                simulatedOutput: privatePermissionPractice.simulatedOutput,
                                typedPractice: privatePermissionPractice
                            ),
                            ScenarioStep(
                                prompt: "review-notes.txt は所有者と同じチームの人が一緒に編集する文章です。所有者とグループには読み書き、その他には一切許可しません。実行は不要です。現在は 644 です。",
                                hint: "文書には実行権限は不要です。所有者とグループに読み4＋書き2、その他は権限なしを指定します。",
                                answer: sharedPermissionPractice.command,
                                options: [],
                                simulatedOutput: sharedPermissionPractice.simulatedOutput,
                                typedPractice: sharedPermissionPractice,
                                reasoningQuestion: sharedPermissionPractice.reasoningQuestion
                            ),
                        ],
                        finaleMessage: "✅ 三つの用途に合わせ、必要な権限だけを設定できました！"
                    ))
                ),
                Lesson(
                    title: "権限管理の深掘りテスト",
                    emoji: "🔑",
                    estimatedMinutes: 12,
                    content: .quiz(QuizLesson(
                        questions: [
                            QuizQuestion(
                                question: "アプリが通常ファイルの作成時に0666を要求し、追加ACLがない環境で umask 022 の場合、作成されるモードは？",
                                choices: [
                                    "644（rw-r--r--）",
                                    "755（rwxr-xr-x）",
                                    "777（rwxrwxrwx）",
                                    "022（--------w-w）"
                                ],
                                correctIndex: 0,
                                explanation: "umask は新規作成時に要求された権限ビットを取り除くマスクです。0666 & ~0022 = 0644。0777を要求するディレクトリなら0755です。単純な引き算ではなく、実際の要求モードや既定ACLにも依存します。umask はセキュリティの観点で重要な設定です。"
                            ),
                            QuizQuestion(
                                question: "ls -l の出力が '-rwsr-xr-x' となっているファイルがあった。's' が示すのは？",
                                choices: [
                                    "Set UID ビット：このファイルを実行すると、所有者の権限でプロセスが動く",
                                    "Sticky ビット：ファイルが常にメモリに残る",
                                    "シンボリックリンクを示す",
                                    "書き込み専用ファイル"
                                ],
                                correctIndex: 0,
                                explanation: "Set UID（SUID）ビットが設定されたコマンドは、実行者ではなくファイル所有者の権限で動作します。代表例は /usr/bin/passwd：一般ユーザーが実行しても /etc/shadow を書き換えられるのは SUID で root 権限で動くためです。SUID ファイルは攻撃者に悪用されることもあるため、不用意な設定は危険です。"
                            ),
                            QuizQuestion(
                                question: "ディレクトリに chmod 1777 を設定した。最初の '1' は何を意味するか？",
                                choices: [
                                    "スティッキービット：そのディレクトリ内のファイルは所有者か root しか削除できない",
                                    "Set UID：ディレクトリ内のファイルの所有者を固定",
                                    "読み専用フラグ",
                                    "バージョン番号"
                                ],
                                correctIndex: 0,
                                explanation: "スティッキービット（Sticky bit）は /tmp のようなパブリックな書き込みディレクトリで使われます。1777 を設定すると、全員がファイルを作成できても、自分のファイルしか削除できません。ls -l では drwxrwxrwt のように t で表示されます（T は実行権限なし）。"
                            ),
                            QuizQuestion(
                                question: "chmod g-w,o-r script.sh を実行した。このコマンドの意味は？",
                                choices: [
                                    "グループの書き込み権限を削除し、他のユーザーの読み取り権限を削除する",
                                    "グループに書き込みを追加し、他に読み取りを追加する",
                                    "グループのみ全権限を削除する",
                                    "エラー（カンマで複数指定はできない）"
                                ],
                                correctIndex: 0,
                                explanation: "chmod のシンボリック表記では対象（u/g/o/a）、操作（+/-/=）、権限（r/w/x）を組み合わせます。カンマで複数の変更を一度に指定できます。g-w はグループから書き込みを引く、o-r は他から読み取りを引く、という意味です。"
                            ),
                        ]
                    ))
                ),
            ]
        ),
    ]
)

// MARK: - Advanced Course
let advancedCourse = Course(
    level: .advanced,
    title: "シェルスクリプトとネットワーク",
    subtitle: "自動化と遠隔操作を極める",
    description: "bash スクリプト、SSH、ネットワークコマンドで実務レベルのスキルを習得。",
    emoji: "🚀",
    estimatedMinutes: 90,
    chapters: [
        Chapter(
            number: 6,
            title: "シェルスクリプトで自動化",
            summary: "bash で効率的な自動化スクリプト",
            lessons: [
                Lesson(
                    title: "bash スクリプトの基礎",
                    emoji: "📚",
                    estimatedMinutes: 10,
                    content: .concept(ConceptLesson(
                        headline: "シェルスクリプトで自動化を実現",
                        sections: [
                            ConceptSection(
                                heading: "bash スクリプトとは",
                                body: "bash スクリプトは、Linux コマンドを複数組み合わせて、一度に実行するファイルです。\n\nターミナルで1行ずつ入力する代わりに、スクリプトファイルに書いた複数のコマンドが順番に実行されます。バックアップ、ログ処理、定期メンテナンスなど、日常の繰り返し作業を自動化できます。",
                                codeSample: "#!/bin/bash\necho \"バックアップを開始します\"\ncp -r /home/user/documents /backup/\necho \"バックアップが完了しました\"",
                                tip: "スクリプトの最初の行 #!/bin/bash（shebang）は必須。これがないと実行時にどのインタプリタを使うか判断できません"
                            ),
                            ConceptSection(
                                heading: "スクリプト実行の流れ",
                                body: "1. スクリプトファイルを作成（例: backup.sh）\n2. chmod +x で実行可能にする\n3. ./backup.sh で実行\n\n• ./backup.sh: シェバング指定で自動的に bash を選択\n• bash backup.sh: bash コマンドで明示的に実行\n• sh backup.sh: 標準シェルで実行\n\n実行権限がない場合、「Permission denied」エラーが出ます。",
                                codeSample: "chmod +x script.sh  # 実行可能にする\n./script.sh          # 実行",
                                tip: nil
                            )
                        ]
                    ))
                ),
                Lesson(
                    title: "bash スクリプト作成クエスト",
                    emoji: "🎯",
                    estimatedMinutes: 8,
                    content: .quest(QuestLesson(
                        scenario: "後でスクリプトを書くために、新しい review.sh を用意します。まだそのファイルは存在しません。今は内容を書いたり実行したりする必要はありません。",
                        prompt: "現在のフォルダに空の review.sh を作る完全なコマンドを入力してください。",
                        hint: "touch は、存在しないファイル名を指定すると空のファイルを作ります。",
                        answer: scriptTouchPractice.command,
                        options: [],
                        simulatedOutput: scriptTouchPractice.simulatedOutput,
                        successMessage: "✅ 空のスクリプトファイルを用意しました",
                        typedPractice: scriptTouchPractice
                    ))
                ),
                Lesson(
                    title: "スクリプト作成の実践",
                    emoji: "📝",
                    estimatedMinutes: 15,
                    content: .scenario(ScenarioLesson(
                        setup: "自分用の短い確認スクリプト report.sh を用意し、実行可能にして結果を確認します。空ファイルの作成・処理内容の保存・実行権限・直接実行はそれぞれ別の操作です。処理内容は教材が用意する2行だけで、実ファイルや実際のシェルは使いません。",
                        goal: "空ファイルを用意し、確認済みの内容を保存した想定で、自分のみの実行権限と直接実行の結果を確認する",
                        steps: [
                            ScenarioStep(
                                prompt: "まず存在しない report.sh を空ファイルとして用意します。まだ内容はありません。実行しても処理できない理由を考えてください。",
                                hint: "空のファイルを作るコマンドに、新しいファイル名を指定します。",
                                answer: scriptPrepareTransfer.command,
                                options: [],
                                simulatedOutput: scriptPrepareTransfer.simulatedOutput,
                                typedPractice: scriptPrepareTransfer
                            ),
                            ScenarioStep(
                                prompt: "ここからは教材が提供する2行を保存済みの想定です。先頭は #!/bin/bash、次の行は echo 'Review ready'。現在の権限は 600（自分だけ読み書き）です。自分の実行権限だけを追加してください。",
                                hint: "実行権限 x を、所有者 u だけに追加します。他の利用者の権限を変える必要はありません。",
                                answer: scriptPermissionTransfer.command,
                                options: [],
                                simulatedOutput: scriptPermissionTransfer.simulatedOutput,
                                typedPractice: scriptPermissionTransfer
                            ),
                            ScenarioStep(
                                prompt: "内容と権限を確認できました。今いるフォルダの report.sh 自体を直接実行してください。どんな文字が表示されるか予想して、結果と比較しましょう。",
                                hint: "現在のフォルダを表す ./ をファイル名の前に付けます。bash へファイルを渡す方法とは区別します。",
                                answer: scriptRunTransfer.command,
                                options: [],
                                simulatedOutput: scriptRunTransfer.simulatedOutput,
                                typedPractice: scriptRunTransfer
                            ),
                        ],
                        finaleMessage: "✅ 作成・内容確認・権限・実行結果を区別できました！"
                    ))
                ),
                Lesson(
                    title: "シェルスクリプト知識クイズ",
                    emoji: "💭",
                    estimatedMinutes: 12,
                    content: .quiz(QuizLesson(
                        questions: [
                            QuizQuestion(
                                question: "次のスクリプトに set -e が先頭に書かれている。cp が失敗した場合、スクリプトはどう動くか？\n\nset -e\ncp source.txt /nonexistent/\necho 'コピー成功'",
                                choices: [
                                    "cp が失敗した時点でスクリプトが即座に終了し、echo は実行されない",
                                    "cp が失敗してもスクリプトは続行し、echo が実行される",
                                    "set -e はエラーメッセージを抑制する",
                                    "cp はエラーを無視して成功扱いにする"
                                ],
                                correctIndex: 0,
                                explanation: "この例のような単純なコマンドが非ゼロ終了すると set -e により後続の echo へ進まず終了します。ただし if の条件、&&/|| の一部、パイプライン等には例外があります。Bash では set -o pipefail でパイプラインの終了状態も変わります。重要な操作では明示的に結果を確認します。"
                            ),
                            QuizQuestion(
                                question: "スクリプト内で $? が 0 以外の値を示していた。何を意味するか？",
                                choices: [
                                    "直前のコマンドが失敗した（終了コードが0でない = エラー）",
                                    "スクリプトが正常完了した",
                                    "$? は常に 0 を返す",
                                    "変数が未定義"
                                ],
                                correctIndex: 0,
                                explanation: "$? は直前のコマンドの終了コードを保持する特殊変数です。0は通常成功、非ゼロは失敗や別状態を示し、意味はコマンドごとに異なります（grepの1は一致なし）。if [ $? -eq 0 ]; then ... の形で条件分岐に使います。ただし $? は次のコマンドを実行すると上書きされるため、必要なら変数に保存します。"
                            ),
                            QuizQuestion(
                                question: "次の2つの変数展開の違いは？\n\nA: echo \"$HOME/backup\"\nB: echo '$HOME/backup'",
                                choices: [
                                    "A は変数展開され /home/user/backup と表示、B はリテラルで $HOME/backup と表示",
                                    "A と B は同じ結果",
                                    "B の方が変数展開される",
                                    "どちらもエラー"
                                ],
                                correctIndex: 0,
                                explanation: "bash では二重引用符（\"\"）の中では変数展開・コマンド置換が行われます。単引用符（''）の中では全てのメタ文字が文字通りに扱われ、変数展開は行われません。パスワードや正規表現を含む文字列に単引用符を使うとトラブルを避けられます。"
                            ),
                        ]
                    ))
                ),
            ]
        ),
        Chapter(
            number: 7,
            title: "ネットワークと遠隔操作",
            summary: "SSH、curl で外部システムと連携",
            lessons: [
                Lesson(
                    title: "SSH - リモートサーバーに接続",
                    emoji: "🔒",
                    estimatedMinutes: 10,
                    content: .concept(ConceptLesson(
                        headline: "安全にリモートサーバーを操作する",
                        sections: [
                            ConceptSection(
                                heading: "SSH の役割",
                                body: "SSH（Secure Shell）は、インターネット経由でリモートサーバーに安全に接続して、コマンドを実行するプロトコルです。\n\nネットワーク通信が暗号化されるため、盗聴や改ざんから保護されます。Telnet のような古いプロトコルとは異なり、SSH は本番環境やセキュリティが必要な場面で標準的に使われます。",
                                codeSample: "ssh user@example.com\n# example.com に user でログイン\nssh -i ~/.ssh/id_rsa user@example.com\n# SSH鍵を使用して接続",
                                tip: "鍵認証でも秘密鍵の管理やパスフレーズ、ホスト鍵検証が必要です。認証方法は環境の方針に従います"
                            ),
                            ConceptSection(
                                heading: "SSH の接続方法",
                                body: "• ssh user@host: 利用者名と接続先を指定（使用する認証方式は設定・サーバーに依存）\n• ssh -i keyfile user@host: SSH鍵で接続\n• ssh -p 2222 user@host: 非標準ポート（22以外）で接続\n• ssh -X user@host: X11 フォワーディング（GUI アプリ実行）\n\nSSH 鍵認証は以下の利点があります：\n• パスワード不要（スクリプト自動化が容易）\n• パスワード盗聴の心配がない\n• ブルートフォース攻撃に強い",
                                codeSample: nil,
                                tip: nil
                            )
                        ]
                    ))
                ),
                Lesson(
                    title: "SSH - リモート接続クエスト",
                    emoji: "🎯",
                    estimatedMinutes: 8,
                    content: .quest(QuestLesson(
                        scenario: "認可された研修用ホスト lab.example.test に利用者 trainee として接続する想定です。標準ポート22を使い、管理者から確認済みのホスト鍵が登録されています。接続も認証も実際には行わない模擬練習です。",
                        prompt: "利用者名と接続先を指定して、暗号化されたリモートシェルを開くための完全なコマンドを入力してください。",
                        hint: "ssh の後に、利用者名@接続先を指定します。認証情報を入力したり、ホスト鍵の検証を無効にしたりする必要はありません。",
                        answer: labSSHPractice.command,
                        options: [],
                        simulatedOutput: labSSHPractice.simulatedOutput,
                        successMessage: "✅ 模擬ホストと認証後のプロンプトを確認しました",
                        typedPractice: labSSHPractice
                    ))
                ),
                Lesson(
                    title: "curl - Web API データ取得",
                    emoji: "📡",
                    estimatedMinutes: 10,
                    content: .concept(ConceptLesson(
                        headline: "インターネットからデータを取得・送信",
                        sections: [
                            ConceptSection(
                                heading: "curl コマンドの役割",
                                body: "curl は、HTTP/HTTPS 通信でインターネットからデータを取得・送信するコマンドです。\n\nWeb ページのダウンロード、REST API との通信、ファイルのアップロード、ヘッダー情報の確認など、Web 関連の様々な操作ができます。API 統合やデータ取得の自動化に必須のツールです。",
                                codeSample: "curl https://api.example.com/users\n# JSON 形式のレスポンスを取得\ncurl -X POST -d '{\"name\":\"John\"}' https://api.example.com/users\n# POST リクエストを送信",
                                tip: "curl の出力を jq でパースすると、JSON データを見やすく整形・抽出できます"
                            ),
                            ConceptSection(
                                heading: "curl の基本的な使用方法",
                                body: "• curl URL: GET リクエストでページを取得\n• curl -X POST URL: POST リクエストを送信\n• curl -d 'data' URL: ボディデータを送信\n• curl -H 'Header: value' URL: ヘッダーを指定\n• curl -o file.txt URL: ファイルに保存\n• curl -i URL: レスポンスヘッダーも表示\n\n出力をパイプして jq に渡すことで、JSON の整形・フィルタリングができます。",
                                codeSample: "curl https://api.example.com/data | jq '.users[]'",
                                tip: nil
                            )
                        ]
                    ))
                ),
                Lesson(
                    title: "curl - API データ取得クエスト",
                    emoji: "🎯",
                    estimatedMinutes: 8,
                    content: .quest(QuestLesson(
                        scenario: "研修用の模擬 API https://api.example.test/status が正常に応答しているか調べます。JSON 本文だけでなく HTTP ステータスと Content-Type も端末に表示し、保存やデータ更新はしません。",
                        prompt: "模擬 API に読み取りの GET を行い、ヘッダーと本文を両方表示する完全なコマンドを入力してください。",
                        hint: "curl の小文字の -i はヘッダーを含めて表示します。大文字の -I は通常 HEAD で本文を取得しません。次に URL を指定します。",
                        answer: statusHTTPPractice.command,
                        options: [],
                        simulatedOutput: statusHTTPPractice.simulatedOutput,
                        successMessage: "✅ 模擬 HTTP ステータスと JSON 本文を確認しました",
                        typedPractice: statusHTTPPractice
                    ))
                ),
                Lesson(
                    title: "ネットワークコマンド実践",
                    emoji: "🌐",
                    estimatedMinutes: 14,
                    content: .scenario(ScenarioLesson(
                        setup: "認可済みの研修用ホスト review.example.test に analyst として接続した想定で、レビューAPIの失敗件数を確認します。ホスト鍵は管理者から照合済みです。接続・認証・HTTPは実際には行わず、固定のJSONを使う模擬練習です。",
                        goal: "安全な遠隔接続とHTTP本文取得を区別し、JSONの構造から必要な失敗件数だけを取り出す",
                        steps: [
                            ScenarioStep(
                                prompt: "標準ポート22の review.example.test に、許可された analyst としてリモートシェルを開く想定です。ユーザー名と接続先を明示してください。",
                                hint: "暗号化された遠隔シェルへ接続する操作に利用者名@ホストを指定します。パスワードやホスト鍵の検証を無効化する設定は不要です。",
                                answer: networkConnectTransfer.command,
                                options: [],
                                simulatedOutput: networkConnectTransfer.simulatedOutput,
                                typedPractice: networkConnectTransfer
                            ),
                            ScenarioStep(
                                prompt: "https://api.example.test/review のJSON本文を読み取り、内容を観察します。次の手順でJSONとして処理するのでHTTPヘッダーは混ぜず、保存・更新はしません。",
                                hint: "curl の通常の出力は本文です。進捗表示だけ抑える場合は -sS（silent と show-error）を使えます。",
                                answer: networkBodyTransfer.command,
                                options: [],
                                simulatedOutput: networkBodyTransfer.simulatedOutput,
                                typedPractice: networkBodyTransfer
                            ),
                            ScenarioStep(
                                prompt: "先ほどのJSONでは summary の中に failed と completed がありました。今度はAPI本文をパイプで jq に渡し、失敗件数だけを表示してください。",
                                hint: "本文を取得するコマンドの後に | で jq をつなぎ、summary の中の failed をドットで指定します。",
                                answer: networkCountTransfer.command,
                                options: [],
                                simulatedOutput: networkCountTransfer.simulatedOutput,
                                typedPractice: networkCountTransfer
                            ),
                        ],
                        finaleMessage: "✅ 遠隔接続・HTTP本文・JSONの値の抽出を区別できました！"
                    ))
                ),
                Lesson(
                    title: "ネットワーク・セキュリティクイズ",
                    emoji: "🔒",
                    estimatedMinutes: 12,
                    content: .quiz(QuizLesson(
                        questions: [
                            QuizQuestion(
                                question: "SSH 接続時に「Host key verification failed」エラーが表示された。最も可能性が高い原因は？",
                                choices: [
                                    "~/.ssh/known_hosts の記録と実際のサーバーの公開鍵が異なる（OS 再インストールや MITM 攻撃の可能性）",
                                    "パスワードが間違っている",
                                    "SSH サーバーが停止している",
                                    "ネットワークが切断されている"
                                ],
                                correctIndex: 0,
                                explanation: "SSH は保存済みのホスト鍵と接続先の鍵が一致しないと警告を出します。サーバーの再構築や正当な鍵の更新もあり得ますが、予期しない変更は中間者攻撃の可能性もあります。まず接続を止め、管理者など信頼できる別経路で新しい鍵の指紋を照合します。正当な更新だと確認できた場合だけ、古い記録を更新します。検証を無効にして接続しないことが大切です。"
                            ),
                            QuizQuestion(
                                question: "curl で HTTP POST リクエストを送り、JSON データを含めるコマンドはどれか？",
                                choices: [
                                    "curl -X POST -H 'Content-Type: application/json' -d '{\"key\":\"value\"}' https://api.example.com",
                                    "curl POST https://api.example.com -json '{\"key\":\"value\"}'",
                                    "curl --post '{\"key\":\"value\"}' https://api.example.com",
                                    "curl -r https://api.example.com '{\"key\":\"value\"}'"
                                ],
                                correctIndex: 0,
                                explanation: "-X POST でメソッドを指定、-H でヘッダーを付加、-d でリクエストボディを指定します。Content-Type: application/json を指定しないとサーバーが JSON と認識しない場合があります。実務での API テストや自動化で頻出のパターンです。"
                            ),
                            QuizQuestion(
                                question: "ssh -L 8080:localhost:3306 user@db-server.example.com の意味は？",
                                choices: [
                                    "ローカルの 8080 番ポートを db-server の 3306 番（MySQL）にフォワーディング",
                                    "リモートサーバーのポート 8080 を開放する",
                                    "SSH 接続を 8080 番ポートで確立する",
                                    "ポート 8080 でリモートサーバーを起動する"
                                ],
                                correctIndex: 0,
                                explanation: "ssh -L はローカルポートフォワーディングです。-L 8080:localhost:3306 は「ローカルの 8080 番へのアクセスを、SSHトンネル経由でリモートサーバーの 3306 番に転送」します。ファイアウォールで直接アクセスできないデータベースに安全に接続するために使われます。"
                            ),
                        ]
                    ))
                ),
            ]
        ),
    ]
)

// MARK: - Expert/Professional Course 1 - User and Group Management
let expertCourse1 = Course(
    level: .expert,
    title: "ユーザー・グループ管理と権限制御",
    subtitle: "複雑な権限体系をマスター",
    description: "ユーザー・グループの作成・管理、sudo 権限、高度な権限設定を学ぶ",
    emoji: "👥",
    estimatedMinutes: 150,
    chapters: [
        Chapter(
            number: 8,
            title: "ユーザーとグループの基礎",
            summary: "useradd, groupadd, id, su, sudo の実践",
            lessons: [
                Lesson(
                    title: "ユーザーとグループの概念",
                    emoji: "👥",
                    estimatedMinutes: 10,
                    content: .concept(ConceptLesson(
                        headline: "Linux のマルチユーザー構造を理解",
                        sections: [
                            ConceptSection(
                                heading: "ユーザーとグループの役割",
                                body: "Linux はマルチユーザー・マルチタスク OS です。複数のユーザーが同時にシステムを利用できます。\n\n各ユーザーには：\n• UID（ユーザーID）: ユーザーを一意に識別する数値\n• GID（グループID）: ユーザーが属するグループの識別番号\n• ホームディレクトリ: ユーザー専用のファイル保存領域\n\nグループにより、複数ユーザーでのファイル共有や権限管理が容易になります。",
                                codeSample: "id\n# uid=1000(user) gid=1000(user) groups=1000(user),4(adm)",
                                tip: "UID 0 は root（スーパーユーザー）で、管理者権限を持ちます"
                            ),
                            ConceptSection(
                                heading: "ユーザー・グループ管理コマンド",
                                body: "• useradd: ユーザー作成\n• usermod: ユーザー情報修正\n• userdel: ユーザー削除\n• groupadd: グループ作成\n• groupdel: グループ削除\n• id: 現在のユーザーID・グループID確認\n• whoami: 現在のユーザー名確認\n• su: ユーザー切り替え\n• sudo: 管理者権限でコマンド実行",
                                codeSample: "sudo useradd -m newuser\n# -m: ホームディレクトリを作成\nsudo usermod -aG review newuser\n# -a: 既存グループに追加\n# -G: グループを指定",
                                tip: nil
                            )
                        ]
                    ))
                ),
                Lesson(
                    title: "ユーザー情報の確認",
                    emoji: "🔍",
                    estimatedMinutes: 10,
                    content: .quest(QuestLesson(
                        scenario: "QA チームの共有フォルダに入れない原因を調べます。まず現在の利用者の UID、主グループの GID、補助グループをすべて確認します。アカウント設定は変更しません。",
                        prompt: "現在の利用者情報を一度に表示するコマンドを入力してください。利用者名はまだ分かっていません。",
                        hint: "ユーザーID・グループID・所属グループを確認する操作を、引数やオプションなしで使います。",
                        answer: teamIdentityPractice.command,
                        options: [],
                        simulatedOutput: teamIdentityPractice.simulatedOutput,
                        successMessage: "✅ 変更前に利用者と所属グループを確認しました",
                        typedPractice: teamIdentityPractice
                    ))
                ),
                Lesson(
                    title: "ユーザー作成のシナリオ",
                    emoji: "➕",
                    estimatedMinutes: 15,
                    content: .scenario(ScenarioLesson(
                        setup: "管理者の許可がある架空の研修端末を想定します。appuser のアカウント、認証手順、review グループ所属を確認します。実アカウント・パスワードは変更しません。",
                        goal: "アカウント作成・認証手順・必要最小限の共有グループを区別する",
                        steps: [
                            ScenarioStep(
                                prompt: "新しいユーザー appuser を作成します（ホームディレクトリ付き）",
                                hint: "管理者の模擬シェルで useradd -m appuser",
                                answer: "useradd -m appuser",
                                options: [
                                    CommandOption(label: "useradd -m appuser", command: "useradd -m appuser", icon: "person.badge.plus"),
                                    CommandOption(label: "id appuser", command: "id appuser", icon: "person.badge.plus"),
                                    CommandOption(label: "usermod -aG review appuser", command: "usermod -aG review appuser", icon: "person.fill"),
                                ],
                                simulatedOutput: "[模擬] $ useradd -m appuser\n$ id appuser\nuid=1003(appuser) gid=1003(appuser) groups=1003(appuser)"
                            ),
                            ScenarioStep(
                                prompt: "管理者が本人への安全な初期認証設定を開始するコマンドを選びます。ここでは実パスワードを入力しません。",
                                hint: "対話型の passwd と対象利用者を指定します。",
                                answer: "passwd appuser",
                                options: [
                                    CommandOption(label: "passwd appuser", command: "passwd appuser", icon: "lock"),
                                    CommandOption(label: "id appuser", command: "id appuser", icon: "person.fill"),
                                    CommandOption(label: "whoami", command: "whoami", icon: "key"),
                                ],
                                simulatedOutput: "[模擬] $ passwd appuser\nNew password: [対話入力待ち・実入力なし]"
                            ),
                            ScenarioStep(
                                prompt: "次に、既存の補助グループを維持したまま、許可済みの review グループに appuser を追加する手順を選びます。管理権限は付与しません。",
                                hint: "usermod -aG review appuser（既存の所属を保持）",
                                answer: "usermod -aG review appuser",
                                options: [
                                    CommandOption(label: "usermod -aG review appuser", command: "usermod -aG review appuser", icon: "person.fill"),
                                    CommandOption(label: "usermod -G review appuser", command: "usermod -G review appuser", icon: "person.2.plus"),
                                    CommandOption(label: "groupadd review", command: "groupadd review", icon: "lock.open"),
                                ],
                                simulatedOutput: "[模擬] $ usermod -aG review appuser\n$ id appuser\ngroups=1003(appuser),1200(review)"
                            ),
                        ],
                        finaleMessage: "✅ ユーザー管理のマスター！"
                    ))
                ),
                Lesson(
                    title: "ユーザー管理の深掘りテスト",
                    emoji: "🎯",
                    estimatedMinutes: 12,
                    content: .quiz(QuizLesson(
                        questions: [
                            QuizQuestion(
                                question: "usermod -G review alice を実行した（-a なし）。何が起きるか？",
                                choices: [
                                    "alice の補助グループ一覧が review のみに更新される（主グループは変更しない）",
                                    "alice が review グループに追加される（既存グループは維持）",
                                    "エラーになる",
                                    "review グループ自体が削除される"
                                ],
                                correctIndex: 0,
                                explanation: "-G は補助グループ一覧を設定します。以前の補助グループを維持して review を追加するなら -aG を使います。主グループは別です。管理権限の付与は環境の方針に従い、変更前後に所属を確認します。"
                            ),
                            QuizQuestion(
                                question: "/etc/passwd の各フィールドの順序と意味は？\n\nalice:x:1001:1001:Alice Smith:/home/alice:/bin/bash",
                                choices: [
                                    "ユーザー名:パスワード(x=シャドウ化):UID:GID:GECOS(コメント):ホームディレクトリ:デフォルトシェル",
                                    "ユーザー名:実パスワード:GID:UID:ホームディレクトリ:シェル:コメント",
                                    "UID:GID:ユーザー名:パスワード:シェル:ホームディレクトリ:コメント",
                                    "ユーザー名:UID:GID:パスワード:ホームディレクトリ:シェル:有効期限"
                                ],
                                correctIndex: 0,
                                explanation: "/etc/passwd の形式: ユーザー名:パスワード:UID:GID:GECOS:ホームディレクトリ:シェル。パスワードフィールドの x はパスワードが /etc/shadow に分離管理されていることを示します（セキュリティ強化）。/etc/shadow は root のみが読めます。"
                            ),
                            QuizQuestion(
                                question: "su - alice と su alice の動作の違いは？",
                                choices: [
                                    "su - alice はログインシェルを起動し alice の環境変数を完全に引き継ぐ。su alice は現在の環境変数を保持したまま alice に切り替える",
                                    "どちらも同じ動作",
                                    "su - alice は root のみ実行可能",
                                    "su alice はパスワードが不要"
                                ],
                                correctIndex: 0,
                                explanation: "su - はログインシェル（login shell）として切り替えるため、ホームディレクトリへの移動・環境変数の初期化・シェル設定ファイルの読み込みが行われます。su のみは非ログインシェルで、現在の環境変数が引き継がれます。本番環境での作業やデバッグには su - を使う方が環境の差異によるトラブルを防げます。"
                            ),
                        ]
                    ))
                ),
            ]
        ),
    ]
)

// MARK: - Expert/Professional Course 2 - Package Management & System Administration
let expertCourse2 = Course(
    level: .expert,
    title: "パッケージ管理とシステム管理",
    subtitle: "ソフトウェア管理とサービス制御",
    description: "apt/yum によるパッケージ管理、systemctl によるサービス制御を学ぶ",
    emoji: "📦",
    estimatedMinutes: 150,
    chapters: [
        Chapter(
            number: 9,
            title: "パッケージ管理システム",
            summary: "apt, yum, dpkg, rpm を使いこなす",
            lessons: [
                Lesson(
                    title: "パッケージ管理コマンド入門",
                    emoji: "📥",
                    estimatedMinutes: 10,
                    content: .concept(ConceptLesson(
                        headline: "Linux のパッケージ管理",
                        sections: [
                            ConceptSection(
                                heading: "主要なパッケージマネージャー",
                                body: "Debian/Ubuntu: apt, dpkg\nRed Hat/CentOS: yum, rpm\n\n• apt: 高レベルのパッケージマネージャー（依存関係自動解決）\n• dpkg: 低レベルのパッケージマネージャー（Debian パッケージ）\n• yum: Red Hat 系のパッケージマネージャー\n• rpm: Red Hat パッケージ形式",
                                codeSample: nil,
                                tip: "apt は yum と異なり、Ubuntu/Debian 系で使用。yum は CentOS/RHEL で使用"
                            ),
                            ConceptSection(
                                heading: "apt の基本コマンド",
                                body: "apt update: パッケージリスト更新\napt upgrade: インストール済みパッケージを更新\napt install パッケージ名: パッケージをインストール\napt remove パッケージ名: パッケージを削除\napt search キーワード: パッケージを検索",
                                codeSample: "apt list --upgradable\n# 候補を確認。許可なく更新しない",
                                tip: nil
                            )
                        ]
                    ))
                ),
                Lesson(
                    title: "apt による実務パッケージ管理",
                    emoji: "⚙️",
                    estimatedMinutes: 15,
                    content: .scenario(ScenarioLesson(
                        setup: "許可された架空Debian系研修端末で curl の導入を行う手順を学びます。索引・導入・確認の違いを考えます。実際の変更や通信はありません。",
                        goal: "apt で段階的にパッケージを管理",
                        steps: [
                            ScenarioStep(
                                prompt: "パッケージリストを最新に更新します。",
                                hint: "管理者の模擬シェルで apt update",
                                answer: "apt update",
                                options: [
                                    CommandOption(label: "apt update", command: "apt update", icon: "arrow.clockwise"),
                                    CommandOption(label: "apt upgrade", command: "apt upgrade", icon: "arrow.up"),
                                    CommandOption(label: "apt install curl", command: "apt install curl", icon: "plus.circle"),
                                ],
                                simulatedOutput: "[模擬] $ apt update\nReading package lists... Done\n[索引を更新しました。インストール済みパッケージは変更していません]"
                            ),
                            ScenarioStep(
                                prompt: "curl は未導入。候補の依存関係・導入容量を確認して、承認済みの導入を開始するコマンドを選びます。",
                                hint: "apt install curl（確認を省略する -y は付けない）",
                                answer: "apt install curl",
                                options: [
                                    CommandOption(label: "apt install curl", command: "apt install curl", icon: "plus.circle"),
                                    CommandOption(label: "apt update", command: "apt update", icon: "arrow.clockwise"),
                                    CommandOption(label: "apt search curl", command: "apt search curl", icon: "magnifyingglass"),
                                ],
                                simulatedOutput: "[模擬] $ apt install curl\n依存関係・必要容量を確認 → 研修条件で承認済み\nSetting up curl ..."
                            ),
                            ScenarioStep(
                                prompt: "curl がインストール済みとして登録されたか、パッケージ名を限定して確認します。",
                                hint: "apt list --installed curl",
                                answer: "apt list --installed curl",
                                options: [
                                    CommandOption(label: "apt list --installed curl", command: "apt list --installed curl", icon: "list.bullet"),
                                    CommandOption(label: "apt search curl", command: "apt search curl", icon: "list.dash"),
                                    CommandOption(label: "which curl", command: "which curl", icon: "magnifyingglass"),
                                ],
                                simulatedOutput: "curl/focal,now 7.68.0-1ubuntu1.14 amd64 [installed]"
                            ),
                        ],
                        finaleMessage: "✅ パッケージ管理のプロ！"
                    ))
                ),
                Lesson(
                    title: "パッケージ管理の深掘りテスト",
                    emoji: "📦",
                    estimatedMinutes: 10,
                    content: .quiz(QuizLesson(questions: [
                        QuizQuestion(
                            question: "sudo apt update を実行したのにパッケージがまだ古いバージョンでした。次に実行すべきコマンドは？",
                            choices: ["sudo apt upgrade", "sudo apt install --refresh", "sudo apt sync", "sudo apt reload"],
                            correctIndex: 0,
                            explanation: "apt update はパッケージリスト（利用可能なバージョン情報）を更新するだけで、実際のパッケージはアップグレードしません。インストール済みパッケージを新バージョンに更新するには apt upgrade が必要です。update → upgrade の順序は基本中の基本です。"
                        ),
                        QuizQuestion(
                            question: "apt remove nginx でパッケージを削除したが、/etc/nginx に設定ファイルが残っていた。設定ファイルも含めて完全削除するには？",
                            choices: ["apt purge nginx", "apt remove --all nginx", "dpkg --delete nginx", "apt clean nginx"],
                            correctIndex: 0,
                            explanation: "apt remove はバイナリのみ削除し、設定ファイルは保持します。apt purge はパッケージと設定ファイルを両方削除します。再インストール時に設定を引き継ぎたいなら remove、クリーンな再設定をしたいなら purge を選びます。"
                        ),
                        QuizQuestion(
                            question: "dpkg -l の出力で先頭列が 'rc' と表示されているパッケージの状態は？",
                            choices: ["パッケージは削除済みだが設定ファイルが残っている", "正常にインストール済み", "インストールに失敗した", "インストール保留中"],
                            correctIndex: 0,
                            explanation: "dpkg -l の状態フラグは2文字で表されます。'ii' = 正常インストール済み、'rc' = removed（削除済み）+ config-files（設定ファイル残存）を意味します。apt purge で設定ファイルごと削除するか、apt install で再インストールする判断に使います。"
                        ),
                        QuizQuestion(
                            question: "apt install python3 で「E: Unable to locate package python3」エラーが出た。最初にすべき対処は？",
                            choices: ["sudo apt update を実行してパッケージリストを更新する", "sudo apt upgrade を実行する", "/etc/apt/sources.list を削除して再作成する", "dpkg --configure -a を実行する"],
                            correctIndex: 0,
                            explanation: "「Unable to locate package」はローカルのパッケージリストにそのパッケージが見つからないことを意味します。apt update でリポジトリサーバーから最新リストを取得すれば解決することが多いです。インターネット接続の問題なら apt update 自体が失敗するので次の手順で判別できます。"
                        ),
                    ]))
                ),
            ]
        ),
        Chapter(
            number: 10,
            title: "systemd とサービス管理",
            summary: "systemctl でサービスを制御",
            lessons: [
                Lesson(
                    title: "systemd とサービスの基本",
                    emoji: "⚙️",
                    estimatedMinutes: 10,
                    content: .concept(ConceptLesson(
                        headline: "Linux サービスの生命サイクル管理",
                        sections: [
                            ConceptSection(
                                heading: "systemd とは",
                                body: "systemd はモダンな Linux 初期化システムで、システム起動時にサービスを管理し、実行時にもサービス制御を行います。\n\n従来の SysVinit に代わり、並列起動による高速ブート、サービス間の依存関係管理、自動再起動などの機能を提供します。ほぼ全ての現代的な Linux ディストリビューションで標準採用されています。",
                                codeSample: "systemctl status nginx\n# サービスの状態確認\nsystemctl start nginx\n# サービス開始",
                                tip: "systemctl は /etc/systemd/system/ のユニットファイルを読み込んでサービスを管理します"
                            ),
                            ConceptSection(
                                heading: "主要な systemctl コマンド",
                                body: "• systemctl start サービス名: サービスを開始\n• systemctl stop サービス名: サービスを停止\n• systemctl restart サービス名: サービスを再起動\n• systemctl reload サービス名: 設定を再読み込み\n• systemctl status サービス名: サービスの状態確認\n• systemctl enable サービス名: 起動時に自動実行\n• systemctl disable サービス名: 自動実行を無効化\n• systemctl list-units --type=service: 全サービスリスト",
                                codeSample: "sudo systemctl enable nginx\n# 起動時に nginx を自動実行\nsudo systemctl reload nginx\n# 設定変更後に再読み込み",
                                tip: nil
                            )
                        ]
                    ))
                ),
                Lesson(
                    title: "systemctl コマンドの実践",
                    emoji: "🔧",
                    estimatedMinutes: 12,
                    content: .scenario(ScenarioLesson(
                        setup: "架空のsystemd研修環境で nginx の現在状態と自動起動設定を区別します。再起動は検証済み設定・承認済み停止枠がある想定で、実サービスは変更しません。",
                        goal: "systemctl で段階的にサービスを制御",
                        steps: [
                            ScenarioStep(
                                prompt: "nginx サービスが実行中か確認します。",
                                hint: "systemctl status nginx",
                                answer: "systemctl status nginx",
                                options: [
                                    CommandOption(label: "systemctl status nginx", command: "systemctl status nginx", icon: "checkmark.circle"),
                                    CommandOption(label: "systemctl start nginx", command: "systemctl start nginx", icon: "play.fill"),
                                    CommandOption(label: "systemctl stop nginx", command: "systemctl stop nginx", icon: "stop.fill"),
                                ],
                                simulatedOutput: "● nginx.service - A high performance web server\n   Loaded: loaded (/lib/systemd/system/nginx.service)\n   Active: active (running)"
                            ),
                            ScenarioStep(
                                prompt: "設定確認と停止影響の評価が済み、承認された保守枠に入りました。今回は reload ではなく再起動が必要な変更です。",
                                hint: "管理者の模擬シェルで systemctl restart nginx",
                                answer: "systemctl restart nginx",
                                options: [
                                    CommandOption(label: "systemctl restart nginx", command: "systemctl restart nginx", icon: "arrow.clockwise"),
                                    CommandOption(label: "systemctl reload nginx", command: "systemctl reload nginx", icon: "goforward"),
                                    CommandOption(label: "systemctl start nginx", command: "systemctl start nginx", icon: "play.fill"),
                                ],
                                simulatedOutput: "[模擬] $ systemctl restart nginx\n$ systemctl status nginx\nActive: active (running)\n[HTTP応答も別途確認が必要]"
                            ),
                            ScenarioStep(
                                prompt: "nginx をシステム起動時に自動開始するよう設定します。",
                                hint: "管理者の模擬シェルで systemctl enable nginx",
                                answer: "systemctl enable nginx",
                                options: [
                                    CommandOption(label: "systemctl enable nginx", command: "systemctl enable nginx", icon: "checkmark.square"),
                                    CommandOption(label: "systemctl disable nginx", command: "systemctl disable nginx", icon: "xmark.square"),
                                    CommandOption(label: "systemctl start nginx", command: "systemctl start nginx", icon: "play.fill"),
                                ],
                                simulatedOutput: "[模擬] $ systemctl enable nginx\n$ systemctl is-enabled nginx\nenabled"
                            ),
                        ],
                        finaleMessage: "✅ サービス管理のエキスパート！"
                    ))
                ),
                Lesson(
                    title: "systemd 深掘りクイズ",
                    emoji: "🎓",
                    estimatedMinutes: 12,
                    content: .quiz(QuizLesson(
                        questions: [
                            QuizQuestion(
                                question: "systemctl enable nginx を実行したが、nginx は起動していない。なぜか？",
                                choices: [
                                    "enable は次回起動時の自動実行を設定するだけ。現時点での起動には systemctl start が別途必要",
                                    "enable はサービスを開始する",
                                    "nginx がインストールされていない",
                                    "enable の後は自動的に起動する"
                                ],
                                correctIndex: 0,
                                explanation: "enable は「次回のシステム起動時に自動実行するよう登録」する設定で、即座にサービスを起動しません。現在のセッションでも起動したい場合は systemctl enable --now nginx または systemctl enable nginx && systemctl start nginx のようにします。enable と start の役割の違いは重要な概念です。"
                            ),
                            QuizQuestion(
                                question: "nginx の設定ファイルを編集した後、設定を適用するために最も適切なコマンドはどれか？",
                                choices: [
                                    "設定検証と承認後、reload対応なら reload。必要なrestartは停止影響を評価して行う",
                                    "systemctl stop nginx && systemctl start nginx",
                                    "systemctl status nginx",
                                    "systemctl daemon-reload"
                                ],
                                correctIndex: 0,
                                explanation: "nginx -t で設定を検証して影響・許可を確認し、reload対応なら再読み込みを行います。グレースフルな動作でも無停止を保証しません。restart は停止枠で行い、処理後は状態・ログ・HTTP応答を確認します。daemon-reload はsystemdのユニット定義を変更した場合です。"
                            ),
                            QuizQuestion(
                                question: "systemctl status nginx の出力で「Active: failed (Result: exit-code)」と表示された。次に何を確認すべきか？",
                                choices: [
                                    "journalctl -u nginx -n 50 でサービスのログを確認する",
                                    "systemctl enable nginx を再実行する",
                                    "nginx をアンインストールして再インストールする",
                                    "サーバーを再起動する"
                                ],
                                correctIndex: 0,
                                explanation: "failed 状態はサービスが起動に失敗したことを示します。journalctl -u nginx でサービス固有のログ、-n 50 で直近50行を表示できます。-e オプションで末尾（最新ログ）から確認します。設定ファイルのミス、ポートの競合、依存サービスの問題などが原因として多いです。"
                            ),
                        ]
                    ))
                ),
            ]
        ),
    ]
)

// MARK: - Expert/Professional Course 3 - Advanced Networking and Filesystem
let expertCourse3 = Course(
    level: .expert,
    title: "ネットワーク設定とファイルシステム管理",
    subtitle: "ネットワークとストレージの実務管理",
    description: "ネットワーク設定、パーティション管理、ログ管理を学ぶ",
    emoji: "🌐",
    estimatedMinutes: 150,
    chapters: [
        Chapter(
            number: 11,
            title: "ネットワーク設定とトラブルシューティング",
            summary: "ip, ifconfig, ping, hostname などを使いこなす",
            lessons: [
                Lesson(
                    title: "ネットワークの基本概念",
                    emoji: "🌐",
                    estimatedMinutes: 10,
                    content: .concept(ConceptLesson(
                        headline: "Linux ネットワーク設定を理解する",
                        sections: [
                            ConceptSection(
                                heading: "ネットワークインターフェース",
                                body: "Linux では、各ネットワークインターフェース（NIC）に IP アドレス、サブネットマスク、ゲートウェイなどの設定が必要です。\n\n• eth0, eth1: 有線ネットワークインターフェース（Ethernet）\n• lo: ループバックインターフェース（localhost, 127.0.0.1）\n• IPv4: 従来のインターネットプロトコル（例: 192.168.1.100）\n• IPv6: 次世代プロトコル（例: fe80::1）\n\nネットワーク診断では、IP アドレス、ルーティング情報、開放ポートなどを確認します。",
                                codeSample: "ip addr show\n# 全ネットワークインターフェースと IP アドレス確認\nip route show\n# ルーティング情報確認",
                                tip: "ip コマンドが最新の推奨方式。ifconfig は古いコマンドで、いくつかのディストリビューションでは非推奨"
                            ),
                            ConceptSection(
                                heading: "ネットワーク診断コマンド",
                                body: "• ping: ホストの疎通確認（ICMP エコー）\n• traceroute: ネットワーク経路の可視化\n• netstat/ss: ネットワークソケットの接続状態確認\n• nslookup/dig: DNS 名前解決確認\n• curl/wget: HTTP 通信テスト\n• iptables/ufw: ファイアウォール設定\n\n自サーバーに SSH で接続できない場合：\n1. ping でネットワーク接続確認\n2. netstat で SSH ポート確認\n3. ファイアウォール設定確認",
                                codeSample: "ping -c 4 8.8.8.8\ntraceroute example.com\nnetstat -tuln | grep LISTEN",
                                tip: nil
                            )
                        ]
                    ))
                ),
                Lesson(
                    title: "ネットワークインターフェース確認",
                    emoji: "🖧",
                    estimatedMinutes: 10,
                    content: .quest(QuestLesson(
                        scenario: "サーバーのネットワーク設定を確認する必要があります。",
                        prompt: "システムのネットワークインターフェースと IP アドレスを確認するコマンドは？",
                        hint: "ip addr show または ip a",
                        answer: "ip addr show",
                        options: [
                            CommandOption(label: "ip addr show", command: "ip addr show", icon: "globe"),
                            CommandOption(label: "ip route", command: "ip route", icon: "network"),
                            CommandOption(label: "hostname", command: "hostname", icon: "host.rectangle"),
                        ],
                        simulatedOutput: "1: lo: <LOOPBACK> mtu 65536\n2: eth0: <BROADCAST,MULTICAST,UP> mtu 1500\n    inet 192.168.1.100/24",
                        successMessage: "✅ ネットワーク設定が確認できました"
                    ))
                ),
                Lesson(
                    title: "ネットワークトラブルシューティング",
                    emoji: "🔌",
                    estimatedMinutes: 15,
                    content: .scenario(ScenarioLesson(
                        setup: "架空の宛先（文書用IPアドレス）を使い、ICMP・経路・ローカルソケットの違いを調べます。通信は実行しません。",
                        goal: "ping, traceroute, netstat でネットワーク診断",
                        steps: [
                            ScenarioStep(
                                prompt: "架空の宛先 192.0.2.20 から ICMP 応答が返るか、4回だけ確認する操作を選びます。",
                                hint: "ping -c 4 192.0.2.20",
                                answer: "ping -c 4 192.0.2.20",
                                options: [
                                    CommandOption(label: "ping -c 4 192.0.2.20", command: "ping -c 4 192.0.2.20", icon: "radio.fill"),
                                    CommandOption(label: "traceroute 192.0.2.20", command: "traceroute 192.0.2.20", icon: "arrow.uturn.right"),
                                    CommandOption(label: "ip route", command: "ip route", icon: "network"),
                                ],
                                simulatedOutput: "[模擬] PING 192.0.2.20\n4 packets transmitted, 4 received, 0% packet loss\n[HTTPの動作は未確認]"
                            ),
                            ScenarioStep(
                                prompt: "同じ架空宛先までの応答する経路上のホップを確認します。",
                                hint: "traceroute 192.0.2.20",
                                answer: "traceroute 192.0.2.20",
                                options: [
                                    CommandOption(label: "traceroute 192.0.2.20", command: "traceroute 192.0.2.20", icon: "arrow.uturn.right"),
                                    CommandOption(label: "ping -c 4 192.0.2.20", command: "ping -c 4 192.0.2.20", icon: "radio.fill"),
                                    CommandOption(label: "ip addr show", command: "ip addr show", icon: "arrow.left.arrow.right"),
                                ],
                                simulatedOutput: "[模擬] traceroute to 192.0.2.20\n1 192.0.2.1 1 ms\n2 * * *\n3 192.0.2.20 20 ms"
                            ),
                            ScenarioStep(
                                prompt: "ローカルで待ち受けるTCP/UDPソケットを名前解決なしで一覧表示します。今回は netstat の形式を確認します。",
                                hint: "netstat -tuln",
                                answer: "netstat -tuln",
                                options: [
                                    CommandOption(label: "netstat -tuln", command: "netstat -tuln", icon: "chart.bar"),
                                    CommandOption(label: "ip addr show", command: "ip addr show", icon: "square.grid.2x2"),
                                    CommandOption(label: "ip route", command: "ip route", icon: "list.bullet"),
                                ],
                                simulatedOutput: "[模擬] $ netstat -tuln\nProto Local Address Foreign Address State\ntcp 0.0.0.0:22 0.0.0.0:* LISTEN\ntcp 127.0.0.1:80 0.0.0.0:* LISTEN"
                            ),
                        ],
                        finaleMessage: "✅ ネットワーク診断のマスター！"
                    ))
                ),
                Lesson(
                    title: "ネットワーク・トラブルシューティング深掘りテスト",
                    emoji: "🌐",
                    estimatedMinutes: 10,
                    content: .quiz(QuizLesson(questions: [
                        QuizQuestion(
                            question: "netstat -tuln の各オプションの意味として正しいのは？",
                            choices: ["-t: TCP, -u: UDP, -l: LISTEN状態のみ, -n: 数値形式（名前解決しない）", "-t: TCP, -u: UDP, -l: ローカルアドレス, -n: 通常モード", "-t: タイムアウト, -u: UDP, -l: LISTEN, -n: 数値", "-t: TCPのみ, -u: ユーザー空間, -l: ログ出力, -n: 最新順"],
                            correctIndex: 0,
                            explanation: "netstat -tuln は最も頻出の組み合わせです。-t(TCP) -u(UDP) でプロトコルを絞り、-l で LISTEN 中のポートのみ表示、-n で名前解決をスキップして数値で高速表示します。サービスが特定ポートで待ち受けているか確認する定番コマンドです。"
                        ),
                        QuizQuestion(
                            question: "ip addr show の出力に 'lo' インターフェース（127.0.0.1/8）が表示されています。このインターフェースの役割は？",
                            choices: ["ループバック。同一ホスト内のプロセス間通信に使われ、外部ネットワークには出ない", "ローカルエリアネットワーク接続用の物理インターフェース", "VPN接続用の仮想インターフェース", "IPv6専用のインターフェース"],
                            correctIndex: 0,
                            explanation: "lo（ループバック）インターフェースは 127.0.0.1 に割り当てられ、パケットがNICを経由せず同一ホスト内で折り返します。データベースサーバーが 127.0.0.1 のみでリッスンしている場合、外部からはアクセスできず、同一サーバー上のアプリケーションのみが接続できます。"
                        ),
                        QuizQuestion(
                            question: "同一の架空宛先についてIP指定の ping は成功するが、ホスト名の ping が「名前解決に失敗」と表示する。最初に調べるべき範囲は？",
                            choices: ["名前解決の設定・DNS到達性・ローカルの名前解決経路", "ファイアウォールがICMPをブロックしている", "ネットワークインターフェースが停止している", "デフォルトゲートウェイが設定されていない"],
                            correctIndex: 0,
                            explanation: "同じ宛先へのIP指定が成功し、ホスト名の解決自体が失敗するなら名前解決を疑います。異なる宛先へのpingだけではDNS障害とは断定できません。/etc/resolv.conf の nameserver 設定、または DNS サーバーへの到達性を確認します。ゲートウェイ問題なら IP アドレス直打ちも失敗します。これはネットワーク障害の切り分けで必須の知識です。"
                        ),
                        QuizQuestion(
                            question: "/etc/hosts ファイルに '192.168.1.100 myserver' と記述されています。この設定の効果は？",
                            choices: ["myserver のローカル名前解決候補として192.168.1.100を定義する", "192.168.1.100 からのアクセスを myserver ユーザーに制限する", "myserver というホスト名のSSH接続設定を行う", "myserver へのルーティングを追加する"],
                            correctIndex: 0,
                            explanation: "/etc/hosts はローカルの名前とアドレスの対応表です。名前解決で参照される順序は /etc/nsswitch.conf やアプリの実装などによって異なります。DNSより必ず先とは限らず、getent hosts などで結果を確認します。"
                        ),
                    ]))
                ),
            ]
        ),
        Chapter(
            number: 12,
            title: "ストレージとログ管理",
            summary: "df, du, mount, journalctl を使いこなす",
            lessons: [
                Lesson(
                    title: "ディスクとログ管理の基礎",
                    emoji: "📝",
                    estimatedMinutes: 10,
                    content: .concept(ConceptLesson(
                        headline: "ストレージとログでシステムを監視管理する",
                        sections: [
                            ConceptSection(
                                heading: "ディスク使用量の管理",
                                body: "Linux システムでは、ディスク容量が満杯になるとシステム停止につながる深刻な障害になります。定期的な監視と不要なファイルの削除が重要です。\n\n• df: ファイルシステムの容量表示（全体的な状況）\n• du: ディレクトリのサイズ表示（詳細な容量確認）\n• mount: ファイルシステムのマウント状態確認\n\nディスクを圧迫している要因：\n• ログファイルの肥大化\n• キャッシュの蓄積\n• 古いバックアップファイル\n• テンポラリファイル",
                                codeSample: "df -h\n# 全ファイルシステムの容量確認（人間が読みやすいフォーマット）\ndu -sh /var/log\n# /var/log ディレクトリのサイズ確認",
                                tip: "-h オプションは \"human-readable\" の意で、容量を GB、MB で表示します"
                            ),
                            ConceptSection(
                                heading: "ログ管理とシステム監視",
                                body: "• journalctl: systemd ジャーナルの確認（最新のディストリビューション）\n• tail -f: ログファイルのリアルタイム監視\n• logrotate: ログファイルの自動ローテーション（古いログを圧縮・削除）\n• /var/log: システムログの標準保存場所\n\nログ分析の例：\n• エラーログ: アプリケーションの問題検出\n• アクセスログ: セキュリティ監視\n• システムログ: 起動シーケンス、デバイス情報\n\nLogrotate により、ログファイルが自動的に古い順に削除され、容量爆発を防ぎます。",
                                codeSample: "journalctl -u nginx\n# nginx サービスのジャーナル確認\ntail -f /var/log/syslog\n# システムログをリアルタイム監視",
                                tip: nil
                            )
                        ]
                    ))
                ),
                Lesson(
                    title: "ディスク容量の管理",
                    emoji: "💾",
                    estimatedMinutes: 12,
                    content: .scenario(ScenarioLesson(
                        setup: "研修用の模擬端末で /home/learner に10 GiBのデータを書き出す予定です。必要な空き容量があるか、何が容量を使っているか、古いログが候補になるかを順に調べます。容量は教材の固定値で、実際の削除・移動・書き出しは行いません。",
                        goal: "df の全体容量、du の対象別使用量、find の条件付き探索を区別して、安全な調査を行う",
                        steps: [
                            ScenarioStep(
                                prompt: "/home/learner が載るファイルシステムの容量・空き・使用率を読みやすい単位で表示します。ほかのファイルシステムではなく、問題の場所を指定してください。",
                                hint: "ファイルシステム全体を表示する操作に、読みやすい単位 -h と対象のパスを指定します。",
                                answer: storageFilesystemTransfer.command,
                                options: [],
                                simulatedOutput: storageFilesystemTransfer.simulatedOutput,
                                typedPractice: storageFilesystemTransfer,
                                reasoningQuestion: storageFilesystemTransfer.reasoningQuestion
                            ),
                            ScenarioStep(
                                prompt: "現在地は /home/learner です。存在する downloads、projects、archive の3フォルダそれぞれの合計使用量を、この順に読みやすい単位で表示して最大の場所を判断します。",
                                hint: "フォルダごとの使用量を集計する操作に、合計 -s と読みやすい -h、対象3つを指定します。",
                                answer: storageDirectoryTransfer.command,
                                options: [],
                                simulatedOutput: storageDirectoryTransfer.simulatedOutput,
                                typedPractice: storageDirectoryTransfer
                            ),
                            ScenarioStep(
                                prompt: "archive 以下から、通常ファイルで拡張子 .log、最終更新から30日より多い完全な24時間単位（31日以上）が経過したものを列挙します。名前のワイルドカードは引用符で囲み、削除はしません。",
                                hint: "find の開始場所 archive に、通常ファイル -type f、名前 -name '*.log'、更新時刻 -mtime +30 の条件を追加します。",
                                answer: storageCandidateTransfer.command,
                                options: [],
                                simulatedOutput: storageCandidateTransfer.simulatedOutput,
                                typedPractice: storageCandidateTransfer,
                                reasoningQuestion: storageCandidateTransfer.reasoningQuestion
                            ),
                        ],
                        finaleMessage: "✅ 容量・使用場所・調査候補を区別して確認できました！"
                    ))
                ),
                Lesson(
                    title: "ログ管理とシステムログ",
                    emoji: "📝",
                    estimatedMinutes: 12,
                    content: .scenario(ScenarioLesson(
                        setup: "systemd の架空ジャーナルを時刻・対象ユニット・優先度で読み取り、障害の手掛かりを探します。",
                        goal: "journalctl, tail でログを分析",
                        steps: [
                            ScenarioStep(
                                prompt: "システムジャーナルの直近20件を選びます。",
                                hint: "journalctl -n 20",
                                answer: "journalctl -n 20",
                                options: [
                                    CommandOption(label: "journalctl -n 20", command: "journalctl -n 20", icon: "doc.text.magnifyingglass"),
                                    CommandOption(label: "journalctl -u nginx -n 10", command: "journalctl -u nginx -n 10", icon: "text.alignleft"),
                                    CommandOption(label: "journalctl -p err -S today", command: "journalctl -p err -S today", icon: "speaker.wave.2"),
                                ],
                                simulatedOutput: "May 11 10:23:45 server kernel: [1234.567] CPU0: Package temperature WARNING\nMay 11 10:24:01 server systemd[1]: Started Session c1"
                            ),
                            ScenarioStep(
                                prompt: "特定のサービス（nginx）のログのみを表示します。",
                                hint: "journalctl -u nginx -n 10",
                                answer: "journalctl -u nginx -n 10",
                                options: [
                                    CommandOption(label: "journalctl -u nginx -n 10", command: "journalctl -u nginx -n 10", icon: "doc.text.magnifyingglass"),
                                    CommandOption(label: "journalctl -n 20", command: "journalctl -n 20", icon: "magnifyingglass"),
                                    CommandOption(label: "journalctl -p err -S today", command: "journalctl -p err -S today", icon: "text.alignleft"),
                                ],
                                simulatedOutput: "May 11 10:25:30 server nginx[1234]: Connection from 192.168.1.50 port 54321\nMay 11 10:25:35 server nginx[1234]: HTTP/1.1 200 OK"
                            ),
                            ScenarioStep(
                                prompt: "今日の err 以上の重要度（err, crit, alert, emerg）のログを絞り込みます。",
                                hint: "journalctl -p err -S today",
                                answer: "journalctl -p err -S today",
                                options: [
                                    CommandOption(label: "journalctl -p err -S today", command: "journalctl -p err -S today", icon: "doc.text.magnifyingglass"),
                                    CommandOption(label: "journalctl -n 20", command: "journalctl -n 20", icon: "magnifyingglass"),
                                    CommandOption(label: "journalctl -u nginx -n 10", command: "journalctl -u nginx -n 10", icon: "text.alignleft"),
                                ],
                                simulatedOutput: "May 11 11:45:23 server sshd[5678]: Invalid user admin from 192.168.1.100\nMay 11 12:10:11 server kernel: Out of memory"
                            ),
                        ],
                        finaleMessage: "✅ ログ分析のプロになりました！"
                    ))
                ),
                Lesson(
                    title: "ストレージ・ログ管理の深掘りテスト",
                    emoji: "💾",
                    estimatedMinutes: 10,
                    content: .quiz(QuizLesson(questions: [
                        QuizQuestion(
                            question: "df -h と du -sh /home の値が大きく異なります（df は 80% 使用中、du は合計 20GB 程度）。この乖離の最もありえる原因は？",
                            choices: ["削除されたがプロセスがオープンし続けているファイルがある", "du の計算にバグがある", "df のキャッシュが古い", "/home 以外のファイルシステムを df が含めていない"],
                            correctIndex: 0,
                            explanation: "Linux でファイルを削除しても、プロセスがそのファイルのファイルディスクリプタを開いたままにしていると、inode と領域は解放されません。df（ファイルシステム使用量）には現れるが du（ディレクトリツリーの合計）には現れないという乖離が生じます。lsof | grep deleted で確認できます。"
                        ),
                        QuizQuestion(
                            question: "journalctl -p err -S '2024-01-01' -U '2024-01-31' コマンドの説明として正しいのは？",
                            choices: ["2024年1月中のエラー以上のログのみを表示する", "2024年1月1日からのすべてのログを削除する", "エラーログをファイルにエクスポートする", "2024年1月のログをアーカイブする"],
                            correctIndex: 0,
                            explanation: "-p err はプライオリティがerr以上（err, crit, alert, emerg）のログのみ表示、-S(--since) と -U(--until) で期間絞り込みです。journalctl は強力なフィルタリング機能を持ち、LinuC/LPIC のログ管理問題で頻出の組み合わせです。"
                        ),
                        QuizQuestion(
                            question: "容量調査で古いアーカイブ済みジャーナルが大きいと確認しました。保存方針を確認し、担当者から古い記録の整理を許可された場合、指定サイズを目安にアーカイブ済みジャーナルを削減する操作は？",
                            choices: ["journalctl --vacuum-size=100M で古いアーカイブ済みジャーナルを整理する", "すべてのシステムファイルを削除する", "すべてのプロセスを強制終了する", "再起動すれば必ず100MBになる"],
                            correctIndex: 0,
                            explanation: "journalctl --vacuum-size=100M は古いアーカイブ済みジャーナルファイルを削除して使用量を減らす操作です。圧縮する操作ではなく、アクティブなジャーナルは対象外なので全体が必ず100MB以内になるわけではありません。診断・監査に必要な記録の保存方針と許可を確認し、実行後は容量を再確認します。容量不足の原因が別にある場合は別の対処が必要です。"
                        ),
                        QuizQuestion(
                            question: "logrotate の主な役割として正しいのは？",
                            choices: ["古いログファイルを自動的に圧縮・削除し、新しいログファイルを作成するローテーション管理", "ログをリアルタイムでリモートサーバーに転送する", "ログの内容を解析してアラートを送信する", "ログファイルの暗号化を行う"],
                            correctIndex: 0,
                            explanation: "logrotate は /etc/logrotate.conf と /etc/logrotate.d/ の設定に基づき、ログファイルを定期的にローテーションします。古いファイルを連番で保持（例: syslog.1, syslog.2.gz）し、指定世代以上を削除します。これにより /var/log の肥大化を防ぎます。cron から定期実行されます。"
                        ),
                    ]))
                ),
            ]
        ),
    ]
)

// MARK: - Expert/Professional Course 4 - Process Management and Performance
let expertCourse4 = Course(
    level: .expert,
    title: "プロセス管理とシステムパフォーマンス",
    subtitle: "プロセス制御と監視を極める",
    description: "ps, top, kill, bg, fg によるプロセス管理とパフォーマンス監視を学ぶ",
    emoji: "⚡",
    estimatedMinutes: 120,
    chapters: [
        Chapter(
            number: 13,
            title: "プロセスの確認と制御",
            summary: "ps, top, kill でプロセスを管理",
            lessons: [
                Lesson(
                    title: "プロセス管理の基礎",
                    emoji: "⚙️",
                    estimatedMinutes: 10,
                    content: .concept(ConceptLesson(
                        headline: "Linux のプロセスと実行管理",
                        sections: [
                            ConceptSection(
                                heading: "プロセスとは",
                                body: "プロセスは、実行中のプログラムのインスタンスです。各プロセスには：\n\n• PID（プロセスID）: プロセスを一意に識別する数値\n• PPID（親プロセスID）: プロセスを起動した親プロセスの ID\n• UID/GID: プロセスを実行しているユーザーとグループ\n• 状態: Running（実行中）、Sleeping（待機中）、Zombie（終了待ち）など\n\nシステム上では多数のプロセスが同時実行され、CPU がタイムスライスで各プロセスに機会を提供（マルチタスキング）します。",
                                codeSample: "ps aux\n# 全プロセスをリスト表示\ntop\n# CPU、メモリ使用率でリアルタイム監視",
                                tip: "初期化プロセス（PID 1）がシステムの最初のプロセスで、他の全プロセスの祖先です"
                            ),
                            ConceptSection(
                                heading: "プロセス管理コマンド",
                                body: "• ps: プロセスのスナップショット表示\n• top: リアルタイムプロセス監視\n• kill: プロセスにシグナルを送信\n• bg/fg: バックグラウンド/フォアグラウンドで実行\n• jobs: シェルのジョブリスト表示\n\nシグナルの種類：\n• SIGTERM（-15）: 正常終了要求（プロセスがキャッチ可能）\n• SIGKILL（-9）: 強制終了（プロセスがキャッチ不可）\n• SIGSTOP（-19）: 一時停止\n• SIGCONT（-18）: 再開\n\n対象・所有者・PIDの再確認、停止許可と影響を確認し、まず通常の終了手順やTERMを検討します。応答がない場合は状態と原因を調査し、必要なら管理者へ相談。KILLは最後の手段で直ちに終了する保証はありません。",
                                codeSample: "ps -p 1234 -o pid,user,stat,cmd\n# 対象と状態を確認する（停止操作は行わない）",
                                tip: nil
                            )
                        ]
                    ))
                ),
                Lesson(
                    title: "実行中のプロセス確認",
                    emoji: "🏃",
                    estimatedMinutes: 10,
                    content: .quest(QuestLesson(
                        scenario: "システムで実行中のプロセスを確認する必要があります。",
                        prompt: "全プロセスを詳細表示するコマンドは？",
                        hint: "ps aux で全プロセスをリスト表示",
                        answer: "ps aux",
                        options: [
                            CommandOption(label: "ps aux", command: "ps aux", icon: "rectangle.stack"),
                            CommandOption(label: "top", command: "top", icon: "chart.bar.fill"),
                            CommandOption(label: "jobs", command: "jobs", icon: "briefcase.fill"),
                        ],
                        simulatedOutput: "USER  PID %CPU %MEM VSZ RSS COMMAND\nroot  1   0.0  0.1 225504 9616 /sbin/init\nuser 1234 0.5  2.3 1234567 89012 python script.py",
                        successMessage: "✅ プロセス一覧が確認できました"
                    ))
                ),
                Lesson(
                    title: "プロセス管理の実務シナリオ",
                    emoji: "🛑",
                    estimatedMinutes: 14,
                    content: .scenario(ScenarioLesson(
                        setup: "架空の研修端末で負荷の高い自分のテスト処理を特定します。PID・所有者・対象の承認を確認して終了要求を送る手順を学び、実プロセスは停止しません。",
                        goal: "ps, kill で段階的にプロセスを制御",
                        steps: [
                            ScenarioStep(
                                prompt: "利用者 learner のプロセスを一覧表示します。",
                                hint: "ps -u learner",
                                answer: "ps -u learner",
                                options: [
                                    CommandOption(label: "ps -u learner", command: "ps -u learner", icon: "rectangle.stack"),
                                    CommandOption(label: "top", command: "top", icon: "chart.bar.fill"),
                                    CommandOption(label: "pgrep -f stress-test-app", command: "pgrep -f stress-test-app", icon: "magnifyingglass"),
                                ],
                                simulatedOutput: "PID TTY STAT TIME COMMAND\n1234 ? S 0:05 /usr/bin/python script.py\n1235 ? R 5:23 stress-test-app"
                            ),
                            ScenarioStep(
                                prompt: "stress-test-app（PID 1235）を検索します。",
                                hint: "pgrep -f stress-test-app",
                                answer: "pgrep -f stress-test-app",
                                options: [
                                    CommandOption(label: "pgrep -f stress-test-app", command: "pgrep -f stress-test-app", icon: "magnifyingglass"),
                                    CommandOption(label: "grep stress-test-app", command: "grep stress-test-app", icon: "magnifyingglass"),
                                    CommandOption(label: "ps -u learner", command: "ps -u learner", icon: "number"),
                                ],
                                simulatedOutput: "1235"
                            ),
                            ScenarioStep(
                                prompt: "PID 1235 は対象の自分の研修処理であると再確認済み、終了の許可も得ています。まず TERM の終了要求を送るコマンドを選びます。",
                                hint: "kill -TERM 1235",
                                answer: "kill -TERM 1235",
                                options: [
                                    CommandOption(label: "kill -TERM 1235", command: "kill -TERM 1235", icon: "xmark.circle"),
                                    CommandOption(label: "ps -p 1235", command: "ps -p 1235", icon: "xmark.circle.fill"),
                                    CommandOption(label: "pgrep -f stress-test-app", command: "pgrep -f stress-test-app", icon: "xmark"),
                                ],
                                simulatedOutput: "[模擬] $ kill -TERM 1235\n終了要求を送信（終了したとはまだ断定しない）。状態と所有者を再確認します。"
                            ),
                        ],
                        finaleMessage: "✅ プロセス制御のエキスパート！"
                    ))
                ),
                Lesson(
                    title: "プロセス管理の深掘りクイズ",
                    emoji: "💭",
                    estimatedMinutes: 12,
                    content: .quiz(QuizLesson(
                        questions: [
                            QuizQuestion(
                                question: "ps aux で STAT 列が「Z」のプロセスが多数表示されている。これは何を示すか？",
                                choices: [
                                    "ゾンビプロセス：プロセス自体は終了しているが、親プロセスが wait() を呼んでいないためプロセステーブルに残っている",
                                    "一時停止中のプロセス",
                                    "スリープ中のプロセス",
                                    "システムクリティカルなプロセス"
                                ],
                                correctIndex: 0,
                                explanation: "ゾンビプロセス（defunct）はプロセスが終了した後も、親プロセスが wait() システムコールで終了ステータスを回収するまでプロセステーブルに残ります。ゾンビ自体はリソースをほとんど消費しませんが、PID を占有します。大量のゾンビは親プロセスのバグを示し、解決策は親プロセスを再起動することです（親が終了すると init/systemd がゾンビを回収します）。"
                            ),
                            QuizQuestion(
                                question: "プロセスに kill -15（SIGTERM）を送ったが反応がなかった。次の行動として正しい順序は？",
                                choices: [
                                    "対象・所有者・PID・状態と停止影響を再確認し、必要なら管理者へ相談。強制終了は許可された最後の手段",
                                    "即座に kill -9 を送る（-15 が効かない場合は -9 しかない）",
                                    "プロセスを無視する（自然に終了するまで待つ）",
                                    "サーバーを再起動する"
                                ],
                                correctIndex: 0,
                                explanation: "TERMは終了要求で、処理側が後処理や無視を選ぶ場合があります。PIDが再利用されていないか、権限・状態（Dなど）・サービス管理者を再確認します。KILLは捕捉できないシグナルですが、割り込み不能な待機状態等では直ちに終了するとは限らず、権限不足では送信できません。データやサービスへの影響があるので、通常の停止手段を優先し、許可のある最後の手段とします。"
                            ),
                            QuizQuestion(
                                question: "nice -n 10 ./heavy-task.sh を実行した。このコマンドの効果は？",
                                choices: [
                                    "heavy-task.sh を優先度を下げて実行（他プロセスにCPU時間を譲りやすくなる）",
                                    "heavy-task.sh を最高優先度で実行",
                                    "10 分後に heavy-task.sh を実行",
                                    "heavy-task.sh を 10 回実行"
                                ],
                                correctIndex: 0,
                                explanation: "nice コマンドはプロセスの優先度（nice値）を設定します。nice値の範囲は -20（最高優先度）〜 19（最低優先度）で、デフォルトは 0 です。nice -n 10 は通常より低い優先度で実行するため、システムの他の作業（WebサーバーなどI/O待ちが多いプロセス）へのCPU影響を減らせます。バックグラウンドのバックアップや圧縮処理に有効です。renice コマンドで実行中のプロセスの優先度を変更できます。"
                            ),
                        ]
                    ))
                ),
            ]
        ),
    ]
)

// MARK: - Public Curriculum Array
var comprehensiveAllCourses: [Course] {
    [basicsCourse, standardCourse, advancedCourse, expertCourse1, expertCourse2, expertCourse3, expertCourse4]
}

// MARK: - Instructor-led worked examples
// Different sample names from graded practice. All transcripts are illustrative;
// this app never invokes these commands on a device or remote host.
enum TeachingCurriculum {
    private static let commands: [String: TeachingWorkedExample] = [
        "pwd": .init(
            "ターミナルで今いるディレクトリを作業ディレクトリと呼びます。menu.txt のような相対パスはそこを起点に解決されます。pwd は現在地を絶対パスで表示するだけで、ファイルも現在地も変更しません。",
            "別プロジェクトにも menu.txt がある。今は料理メモのフォルダにいる。",
            "pwd", "/home/teacher/recipes",
            "現在地を確認できたので、次の相対パスは /home/teacher/recipes から解決されると判断できます。"),
        "ls": .init(
            "ls は名前の一覧を取得します。場所を引数に渡せば移動せずに中を確認できます。-l は種類・権限・所有者・サイズなどの詳細を表示し、-a は隠しファイルも含めます。",
            "letters/ に mail.txt と .draft があり、その中身は未確認。",
            "ls -l letters/", "-rw-r--r-- 1 teacher staff 42 Jan 2 09:00 mail.txt",
            "先頭の - は通常ファイル、42 はバイト数。-l だけでは .draft は表示されません。中身を読むなら cat などが別に必要です。"),
        "cd": .init(
            "cd はシェルの作業ディレクトリを変える組み込み操作です。相対パスは今いる場所から、/ で始まる絶対パスはルートから探します。フォルダ自体を動かすのではありません。",
            "現在地 /home/teacher、documents/ が存在する。",
            "cd documents\npwd", "/home/teacher/documents",
            "pwd で移動を確認できました。cd .. は親へ戻ります。対象がなければ移動せずエラーになります。"),
        "cp": .init(
            "cp は第1引数に既存のコピー元、第2引数にコピー先を取ります。複製なので元は残ります。編集前の控えを別名で作ると、後から比較・復元するための材料になります。",
            "lesson.txt の内容は color=blue。lesson.bak はまだない。",
            "cp lesson.txt lesson.bak\nls\ncat lesson.bak",
            "lesson.txt  lesson.bak\ncolor=blue",
            "両方の名前が残り、複製先の内容も一致しています。元を残したい目的に mv は合いません。",
            "同名のコピー先があれば上書きの可能性があります。実務で重要なデータは別媒体や復元可能性も確認します。"),
        "mv": .init(
            "mv は第1引数から第2引数へ移動または改名します。第2引数が既存ディレクトリなら、その中に元の名前で入ります。cp と違って成功後は元の場所に残りません。",
            "memo.txt と既存の archive/ がある。archive/ は空。",
            "mv memo.txt archive/\nls\nls archive/",
            "archive/\nmemo.txt",
            "現在地の一覧から memo.txt が消え、保管先に存在します。コピーだと二重に残るため、今回の整理目的とは異なります。",
            "移動先の同名ファイル、権限、元の場所を事前に確認します。"),
        "rm": .init(
            "rm はファイル名を指定してディレクトリエントリを削除する操作です。通常のゴミ箱を経由しません。不要と確認した1件を正確に指定し、-i で削除前の対話確認を要求できます。",
            "研修用フォルダに old-test.log と keep.log。前者だけ不要と確認済み。",
            "ls old-test.log\nrm -i old-test.log",
            "old-test.log\nrm: remove regular file 'old-test.log'? [確認待ち]",
            "ここでは確認待ちで、まだ削除されていません。対象が正しいと判断した本人だけが確認に応答します。",
            "実際の削除を試す例ではありません。ワイルドカード・強制・再帰削除を安易に使わないでください。"),
        "mkdir": .init(
            "mkdir はディレクトリという入れ物を作ります。touch は通常ファイルを作るため役割が異なります。-p は必要な親ディレクトリも作る指定です。",
            "作業場所には原稿 paper.txt だけがあり、保管用 drafts/ がない。",
            "mkdir drafts\nls", "drafts  paper.txt",
            "drafts は空のディレクトリで、paper.txt は元のままです。移動は別操作です。"),
        "touch": .init(
            "touch は対象がなければ空の通常ファイルを作り、既存なら既定でアクセス・更新時刻を現在に変更します。文字を書き込む操作ではありません。",
            "notes.txt は中身あり。new.sh はまだない。",
            "touch new.sh\nls -l new.sh",
            "-rw-r--r-- 1 teacher staff 0 Jan 2 09:00 new.sh",
            "サイズ0バイトなので入れ物だけができました。スクリプトの内容や実行ビットは別に用意します。"),
        "cat": .init(
            "cat は指定した短いファイルの内容を標準出力に送ります。標準出力は既定では画面で、パイプで別コマンドの標準入力にも渡せます。単独ではファイルを編集しません。",
            "colors.txt の1行目が red、2行目が blue。",
            "cat colors.txt", "red\nblue",
            "全行をそのまま確認できます。巨大なファイルには head、tail、less などを目的に応じて使用します。"),
        "grep": .init(
            "grep はパターンに一致した行全体を出力します。既定は大文字と小文字を区別し、-i で区別しない検索、-F で正規表現ではなく固定文字列検索になります。",
            "events.txt に OK start / Warning retry / WARNING timeout / OK end の4行。",
            "grep -i 'warning' events.txt",
            "Warning retry\nWARNING timeout",
            "警告を含む2行だけが残り、ファイルは変更されません。内容を探す grep とファイル名を探す find は別です。"),
        "sed": .init(
            "sed は入力を行単位に変換し、既定では変換結果を標準出力へ送ります。s/old/new/ は各行最初の一致を置換し、末尾の g はその行のすべての一致を置換します。",
            "colors.txt の1行が red red blue。",
            "sed 's/red/green/g' colors.txt",
            "green green blue",
            "g により2つの red が変わります。g なしなら green red blue。元の colors.txt は red red blue のままです。",
            "実ファイルを編集する -i や > は今回使いません。"),
        "wc": .init(
            "wc -l は入力の改行数を数えます。各記録が改行で終わるログなら行数と一致します。-w は単語数、-c はバイト数です。",
            "events.txt は alpha、beta、gamma の3行で各行末に改行あり。",
            "cat events.txt | wc -l", "3",
            "パイプ右側には cat の出力3行が入り、改行3個が数えられました。最終行に改行がなければ表示上の行数とずれる場合があります。"),
        "chmod": .init(
            "権限の3桁は所有者(u)、所属グループ(g)、その他(o)。各桁は読み r=4、書き w=2、実行 x=1 の合計です。chmod はファイル内容や所有者を変えず、権限を変えます。",
            "draft.txt: -rw-r--r-- (644)。所有者は読み書き、他の人は読みのみ。",
            "chmod 640 draft.txt\nls -l draft.txt",
            "-rw-r----- 1 teacher staff 42 Jan 2 09:00 draft.txt",
            "6=4+2、4=読み、0=なし。所有者の読み書きとグループの読みを残し、その他のアクセスを外しました。u+x は所有者の実行ビットだけを追加する別形式です。",
            "実際のアクセスは親ディレクトリ・ACL等にも依存し、777でむやみに解決しません。"),
        "bash": .init(
            "Bash は入力を解釈してプログラムを実行するシェルです。bash file.sh は Bash にスクリプトを読ませるため、通常スクリプトの読み取り権限は必要ですが実行ビットは不要です。",
            "sample.sh の内容は echo 'Ready'。読み取り可能だが実行ビットなし。",
            "bash sample.sh", "Ready",
            "Bash がファイルを読み、echo を実行しました。cat は内容の表示だけで、実行しません。",
            "自分で内容を確認したスクリプトだけを実行します。"),
        "./script": .init(
            "./ は今いるディレクトリを明示する相対パスです。./sample.sh はファイル自身を直接起動します。通常は実行権限と適切なshebang（先頭のインタプリタ指定）が必要です。",
            "sample.sh: #!/bin/sh と echo Ready、所有者に実行ビットあり。現在地に存在。",
            "./sample.sh", "Ready",
            "PATH の検索に頼らず意図したファイルを直接実行できました。bash sample.sh は Bash に読み込ませる別の方法です。"),
        "ssh": .init(
            "SSH は暗号化された通信で遠隔サーバーのシェルを開く仕組みです。user@host は利用者名と接続先です。ホスト鍵で相手を確認し、認証後にリモート側の作業場所になります。",
            "許可済みの架空検証サーバー、登録済みのホスト鍵、利用者 reviewer。",
            "ssh reviewer@demo.example.test",
            "[模擬] 登録済みホスト鍵と一致\nreviewer@demo:~$",
            "プロンプトがリモートへ変わりました。新しい接続先か確認してから操作し、exit で接続を終了します。",
            "未知のホスト鍵は管理者の信頼できる情報と別経路で照合。教材は接続・認証を実行しません。"),
        "curl": .init(
            "curl はURLへリクエストを送って応答を受けるツールです。通常のHTTP GETでは本文が表示されます。-i はヘッダーも表示し、-I（大文字）は通常HEADで本文がありません。",
            "架空APIの応答が成功したか、形式と本文を確認したい。",
            "curl -i https://demo.example.test/health",
            "HTTP/1.1 200 OK\nContent-Type: application/json\n\n{\"ready\":true}",
            "200はHTTP上の成功、Content-Typeは形式の情報です。JSON内容が期待した状態かはさらに判断します。",
            "例示用ドメインです。認証情報や実通信は使用しません。"),
        "jq": .init(
            "jq はJSONの構造を解析して必要な値を取り出します。.summary.failed は summary オブジェクト内の failed キーをたどる式です。文字列を含む行を探す grep とは役割が違います。",
            "report.json: {\"summary\":{\"failed\":3,\"total\":7}}",
            "jq '.summary.failed' report.json", "3",
            "取り出したのは failed の値3で、totalの7とは違います。存在しないキーなら通常 null、無効なJSONなら解析エラーを確認します。"),
        "df": .init(
            "df はファイルシステムの総容量・使用量・利用可能量を確認します。-h は読みやすい二進単位表示、場所を指定するとその場所が載るファイルシステムを調べます。",
            "12 GiBのデータを書き出す予定。対象は /work。",
            "df -h /work",
            "Filesystem Size Used Avail Use% Mounted on\n/dev/sda2 80G 60G 20G 75% /work",
            "Availの約20Gと必要な12 GiBを比較します。使用率だけでなく余裕や丸めも確認します。容量を使う場所の特定は du です。"),
        "du": .init(
            "du は指定したファイル・ディレクトリが使用するディスク量を集計します。-s は指定した各対象の合計、-h は読みやすい単位です。df が示すファイルシステム全体の空きとは異なります。",
            "work/ の images と drafts のどちらが大きいか知りたい。",
            "du -sh images drafts", "12G images\n3G drafts",
            "比較した範囲では images が大きいと分かります。容量の大きさだけでは不要かどうか判断できません。"),
        "ps": .init(
            "ps は実行中プロセスの一時点の情報を表示します。PIDはプロセス識別子です。ps -ef は広い範囲のプロセスと情報を表示する一形式です。",
            "同名の作業が複数ある。まず処理を識別したい。",
            "ps -ef", "UID PID PPID ... CMD\nteacher 421 ... render\nteacher 422 ... render",
            "同名でもPID 421と422は別の処理。停止の前に対象と所有者、影響を確認します。"),
        "pgrep": .init(
            "pgrep はプロセス名などの条件に一致するPIDを探します。-a はPIDに加えコマンドラインを表示します。見つかるPIDが複数あることもあります。",
            "renderという名前の処理が二つある。",
            "pgrep -a render", "421 render draft\n422 render final",
            "候補を区別するにはPIDと起動引数などの確認が必要。検索だけではプロセスを停止しません。"),
        "kill": .init(
            "kill はPIDにシグナルを送ります。既定のTERMは終了要求で、必ず直ちに停止するわけではありません。KILLは強制終了で保存処理等ができないため最後の手段です。",
            "許可された研修用処理PID 421だけを終了する想定。対象をpsで確認済み。",
            "kill -TERM 421", "[模擬] 終了要求を送信（通常は成功時に出力なし）",
            "シグナル送信と実際の終了は別なので、再度状態を確認します。",
            "実プロセスは停止しない説明例です。別の利用者やサービスのPIDに試しません。"),
        "find": .init(
            "find は指定した開始場所以下を探索します。-type f は通常ファイル、-name は名前の条件、-mtime は丸められた24時間単位の更新時刻です。ワイルドカードは引用してシェルで展開させないようにします。",
            "drafts/ に old.txt、new.txt、old.log。old.txt は40日、new.txt は1日前に更新。",
            "find drafts -type f -name '*.txt' -mtime +30",
            "drafts/old.txt",
            "条件をすべて満たす名前だけが表示されます。+30 は完全な24時間単位で31日以上が対象。確認だけで削除しません。"),
        "journalctl": .init(
            "journalctl は systemd ジャーナルに記録されたイベントを調べます。-u は対象ユニット、--since は期間、-n は直近件数を絞ります。ログが存在し読み取り権限があることが前提です。",
            "架空サービス example.service の今朝の失敗を調べたい。",
            "journalctl -u example.service --since today -n 3",
            "09:02 example.service: started\n09:06 example.service: timeout\n09:07 example.service: retry",
            "時系列から原因候補が見えますが、ログだけで原因を断定しません。状態変更は行いません。"),
        "id": .init(
            "id は数値のユーザーID（UID）、主グループID（GID）、補助グループなどを表示します。名前だけを返す whoami と違い、現在のプロセスの所属グループを調べるのに役立ちます。",
            "共有メモの読み取り権限が staff グループにある。",
            "id", "uid=1002(teacher) gid=1002(teacher) groups=1002(teacher),1201(staff)",
            "staff 所属が確認できました。ファイルの所有・権限と親ディレクトリの通過権限を別に確認します。"),
        "ip": .init(
            "ip addr show はLinux上のインターフェースと割り当てアドレスを確認します。ip route は宛先に使う経路表です。調査の最初に設定を変更せず現状を確認します。",
            "自端末のネットワーク接続が疑わしい。",
            "ip addr show", "2: eth0: ... state UP\n    inet 192.0.2.10/24 ...",
            "eth0に例示用アドレスが割り当てられています。これだけではインターネットやWebサービスに接続できるとは言えません。"),
        "ping": .init(
            "ping はICMPの要求に対する応答を調べます。-c 3 は3回で終了する指定です。ICMPが制限される環境もあるため、応答なしとホスト不存在・HTTP停止は同じではありません。",
            "架空の宛先からICMPの応答が返るかを調べたい。",
            "ping -c 3 192.0.2.20", "3 packets transmitted, 0 received, 100% packet loss",
            "この計測では応答がなかったことだけが分かります。経路・応答制限・サービス状態を別に確認します。",
            "教材の模擬出力です。ネットワーク通信は行いません。"),
        "apt": .init(
            "apt はDebian系のパッケージ管理ツールです。search はパッケージ情報の検索、update は索引の取得、install は導入を行います。導入や更新には環境・権限・影響の確認が必要です。",
            "まだインストールせず、JSON処理ツールの候補を調べたい。",
            "apt search jq", "jq/... command-line JSON processor",
            "名前と説明の候補が分かります。実際の導入は配布元、バージョン、依存関係と許可を確認してから行います。"),
        "traceroute": .init(
            "traceroute はTTL（到達可能なホップ数）などを段階的に変えて経路上の応答を観察します。経路や応答は環境に依存し、一部の応答なしは通信断とは限りません。",
            "架空の遠隔サービスまでの経路を調べたい。",
            "traceroute 192.0.2.20", "1  192.0.2.1  1 ms\n2  * * *\n3  192.0.2.20  20 ms",
            "2番目の応答は得られませんでしたが、3番目には到達しています。単独の * で経路障害を断定しません。",
            "模擬例です。実通信を行いません。環境により別途ツールが必要です。"),
        "netstat": .init(
            "netstat -an はソケットや接続先を数値形式で表示します。名前解決を避ける -n と、一覧範囲を広げる -a です。Linuxでは ss が利用されることもあります。",
            "ローカルのアプリが8080番ポートで待ち受けているか確認。",
            "netstat -an", "tcp ... 127.0.0.1:8080 ... LISTEN",
            "ループバックに待ち受けが見えます。外部公開やサービスが正常応答することまでは保証しません。"),
        "useradd": .init(
            "useradd は既存のLinux環境に利用者アカウントを追加する管理操作です。ホーム作成は設定や -m などに依存します。作成後のパスワードや所属、権限は別の確認事項です。",
            "許可された研修環境で専用アカウントを追加する想定。",
            "useradd -m trainee\nid trainee", "[模擬] uid=1003(trainee) gid=1003(trainee) groups=...",
            "id でアカウントの存在・ID・所属を確認します。IDの具体値は環境依存です。",
            "実端末のアカウント変更は行いません。管理者の許可と方針が必要です。"),
        "usermod": .init(
            "usermod は既存利用者の属性を変更します。-G は補助グループの指定、-aG は既存補助グループを保持しながら追加する形式です。-aなしの-Gは既存所属を失わせる可能性があります。",
            "trainee は design に所属。許可を得て review を追加する想定。",
            "usermod -aG review trainee\nid trainee",
            "[模擬] groups=... design,review",
            "旧所属と新所属を確認します。ログイン中のセッションには変更が直ちに反映されない場合があります。",
            "管理操作の説明例であり、実際の利用者やアクセスは変更しません。"),
        "passwd": .init(
            "passwd はアカウントの認証用パスワードを変更する対話型コマンドです。パスワードはコマンドライン引数や履歴に残さず、本人が安全な対話入力で扱います。",
            "許可された自分のアカウントの認証情報を変更する想定。",
            "passwd", "[模擬] Current password: [秘密の入力待ち]",
            "ここでは入力待ちで変更はしていません。実端末では本人が安全な欄で入力します。",
            "教材では秘密の入力・保存・認証操作を行いません。"),
        "systemctl": .init(
            "systemctl はsystemdのユニットを管理します。statusは現状の表示、restartは状態の変更、enableは通常起動時の自動起動設定です。状態確認と変更を区別します。",
            "架空のWebサービスの稼働状態を確認したい。",
            "systemctl status example.service",
            "● example.service\n  Active: active (running)",
            "systemd上の状態はrunningですが、利用者へのHTTP応答までは保証しません。必要ならログや応答を追加確認します。",
            "架空サービスです。再起動等は許可・影響を確認してから行います。")
    ]

    static func workedExample(for commandKey: String) -> TeachingWorkedExample? { commands[commandKey] }

    static func conceptWorkedExample(for title: String) -> TeachingWorkedExample? {
        switch title {
        case "カーネル・ディストリビューション・GNU":
            return .init("カーネルはCPU・メモリ・機器とのやり取りを管理する中核です。ディストリビューションはカーネルにユーザー空間の道具、パッケージ管理、初期設定などを組み合わせた配布環境です。GNUは多くのユーザー空間ツールを提供します。",
                         "同じLinuxカーネルを使う架空のUbuntu系とFedora系端末。",
                         "uname -s\ncat /etc/os-release",
                         "Linux\nNAME=Ubuntu（端末例）",
                         "カーネル名はLinux、配布環境はUbuntuです。コマンドやパッケージ管理が同じとは限りません。")
        case "シェルの種類とコマンド実行の仕組み":
            return .init("ターミナルは文字入出力の窓口、シェルは文法を解釈して組み込みや外部プログラムを実行する道具、カーネルは実行に必要な資源・機器を管理します。",
                         "ターミナルでBashが動いている架空の端末。",
                         "type cd\ntype ls",
                         "cd is a shell builtin\nls is /usr/bin/ls（例）",
                         "cd はシェル自身の作業場所を変える組み込み、ls は通常外部プログラムです。ターミナルがコマンドを直接実行するわけではありません。")
        case "Linuxファイルシステム階層（FHS）":
            return .init("すべての絶対パスは / を起点にします。/etc は多くのシステム設定、/var は変動するデータ、ホームは個人資料、/tmp は一時ファイルが主用途です。環境で配置や削除方針が異なります。",
                         "自分の個人メモを長く保管したい。",
                         "pwd\nprintf '%s\\n' \"$HOME\"",
                         "/home/teacher\n/home/teacher",
                         "自分のホームと現在地が確認できました。設定用 /etc や一時用 /tmp に個人資料を置く理由はありません。")
        case "ユーザーとグループの概念": return commands["id"]
        case "パッケージ管理コマンド入門": return commands["apt"]
        case "systemd とサービスの基本": return commands["systemctl"]
        case "ネットワークの基本概念": return commands["ip"]
        case "ディスクとログ管理の基礎": return commands["df"]
        case "ログ管理とシステムログ": return commands["journalctl"]
        case "プロセス管理の基礎": return commands["ps"]
        default: return nil
        }
    }



    /// Each typed practice has a worked example that teaches the exact operation
    /// or prerequisite, but never presents the full graded input as the example.
    static func practiceWorkedExample(for practice: any TypedPractice) -> TeachingWorkedExample? {
        switch practice {
        case is CopyPractice: return commands["cp"]
        case is MovePractice: return commands["mv"]
        case is ListDetailsPractice: return commands["ls"]
        case is TouchPractice: return commands["touch"]
        case is GrepPractice: return commands["grep"]
        case is SedPreviewPractice: return commands["sed"]
        case is WorkingDirectoryPractice: return commands["pwd"]
        case is ChangeDirectoryPractice: return commands["cd"]
        case is IdentityPractice: return commands["id"]
        case let permission as PermissionPractice:
            switch permission.filename {
            case "access-note.txt":
                return .init("所有者だけに読み取りを許し、書き込みと実行を外すには所有者4、グループ0、その他0を指定します。既存モードを明示的に置き換える指定です。",
                             "reference.txt は -rw-r-----。所有者の誤編集を防ぎたい。",
                             "chmod 400 reference.txt\nls -l reference.txt", "-r-------- ... reference.txt",
                             "表示上は所有者の読みのみです。ファイル削除や実際のアクセスは親ディレクトリの権限等にも依存します。")
            case "review-notes.txt":
                return .init("読み書きは4+2=6、実行不要なら1は加えません。所有者とグループのみ読み書きの場合は660です。",
                             "team.txt の所有者と既存グループに共同編集を認める想定。",
                             "chmod 660 team.txt\nls -l team.txt", "-rw-rw---- 1 teacher review ... team.txt",
                             "所有者・reviewの権限は読み書き、それ以外はなし。利用者の所属自体は id などで別に確認します。")
            case "publish.sh":
                return .init("所有者は読み書き実行7、他には読み実行5だけなら755です。実行xは内容の編集wとは独立です。",
                             "training.sh は読み書き可能な所有者だけが管理し、他は読み・実行を許可する。",
                             "chmod 755 training.sh\nls -l training.sh", "-rwxr-xr-x ... training.sh",
                             "中央・右側にwがないため内容変更は許していません。実行できるかは権限とファイル内容等で確認します。")
            default:
                return .init("自分は読み書き実行7、同じチームには読み実行5、チーム外には権限なし0。必要な権限の合計を3桁に並べます。",
                             "team-task.sh はチームだけに公開する確認済みスクリプト。",
                             "chmod 750 team-task.sh\nls -l team-task.sh", "-rwxr-x--- ... team-task.sh",
                             "所有者とグループだけ実行ビットあり。その他の権限はありません。")
            }
        case is SSHLoginPractice: return commands["ssh"]
        case is HTTPStatusPractice: return commands["curl"]
        case let log as LogInspectionPractice:
            switch log.stage {
            case .read: return commands["cat"]
            case .filter: return pipelineExample(count: false)
            case .count: return pipelineExample(count: true)
            }
        case let files as FileOrganizationPractice:
            switch files.stage {
            case .backup: return commands["cp"]
            case .archive: return commands["mv"]
            case .cleanup: return commands["rm"]
            }
        case let script as ScriptLifecyclePractice:
            switch script.stage {
            case .prepare: return commands["touch"]
            case .permission: return .init("実行ビット x は読み取りや書き込みと別です。自分だけの実行を許すなら、他の権限を変えない u+x を使います。",
                                           "sample.sh は内容とshebang確認済み、-rw-------。",
                                           "chmod u+x sample.sh\nls -l sample.sh", "-rwx------ ... sample.sh",
                                           "所有者の実行権限だけ増えました。まだ実行はしていません。")
            case .directRun: return commands["./script"]
            }
        case let network as NetworkInspectionPractice:
            switch network.stage {
            case .connect: return commands["ssh"]
            case .fetchBody: return .init("HTTP GETの本文だけを使うなら通常の curl を使用します。-i はヘッダーも含み、-I は通常HEADなので本文が得られません。",
                                          "架空APIのJSON本文を次の解析に渡したい。",
                                          "curl https://demo.example.test/report", "{\"summary\":{\"failed\":3}}",
                                          "画面にJSON本文だけが出ました。状態コードを確認するときは別途ヘッダー等を調べます。")
            case .selectCount: return .init("パイプは左の標準出力を右の標準入力へ渡します。curl のJSON本文を jq で構造に沿って選ぶと、特定の値だけ取り出せます。",
                                            "架空APIが {\"summary\":{\"failed\":3,\"total\":7}} を返す。",
                                            "curl https://demo.example.test/report | jq '.summary.failed'", "3",
                                            "failed は3で total は7。HTTPの成功とJSONの内容は別に確認します。")
            }
        case let storage as StorageTriagePractice:
            switch storage.stage {
            case .filesystem: return commands["df"]
            case .directories: return commands["du"]
            case .candidates: return commands["find"]
            }
        default: return nil
        }
    }

    private static func pipelineExample(count: Bool) -> TeachingWorkedExample {
        .init("パイプ | は左の出力を右の入力へ接続します。cat で全行を出し、grep で含む行だけに絞った後、必要なら wc -l で改行数を数えます。",
              "example.log は INFO start / ERROR timeout / INFO done の3行（各行末に改行）。",
              count ? "cat example.log | grep ERROR | wc -l" : "cat example.log | grep ERROR",
              count ? "1" : "ERROR timeout",
              count ? "一致する行は1行です。1行は独立した障害1件と同義ではありません。" : "全3行のうち、ERROR に一致した1行だけが出力されます。")
    }

    static func scenarioOverview(for lesson: Lesson) -> TeachingWorkedExample? {
        switch lesson.title {
        case "ファイル操作の複合シナリオ":
            return .init("作業の目的を先に分けます。残すには cp、場所だけ変えるには mv、不要と確認した1件だけ取り除くには rm。操作前後の一覧と、必要に応じて内容を比較します。",
                         "recipe.txt は編集前の控えが必要。draft.tmp は保管。old.log は不要と確認済み。",
                         "cp recipe.txt recipe.bak\nmv draft.tmp archive/\nls old.log",
                         "recipe.txt と recipe.bak が残る。archive/draft.tmp に移動。old.log はまだ削除していない。",
                         "控えの内容一致・保管先の存在・削除前の対象と許可を順番に確認します。")
        case "ログ解析の実務シナリオ": return pipelineExample(count: true)
        case "chmod 実践シナリオ":
            return .init("権限は所有者・グループ・その他の順。r=4、w=2、x=1を別々に合計し、必要な用途だけ許可します。ファイルの種類記号（先頭の - など）と9個の権限文字を区別して読みます。",
                         "sample.sh はownerだけ編集、他は実行・読み取り。note.txt は共有メモで実行不要。",
                         "chmod 755 sample.sh\nchmod 640 note.txt",
                         "sample.sh: -rwxr-xr-x\nnote.txt: -rw-r-----",
                         "スクリプトと参照文書で必要な権限は異なります。ファイルのグループ表示だけでは利用者の所属は分かりません。")
        case "スクリプト作成の実践":
            return .init("スクリプト作業は入れ物の作成、内容の保存、実行権限、実行の順です。touch だけで実行できる処理が書かれるわけではありません。",
                         "sample.sh がない。教材で保存する内容は #!/bin/sh と echo Ready。",
                         "touch sample.sh\n[内容を保存]\nchmod u+x sample.sh\n./sample.sh",
                         "Ready",
                         "最後に出力を確認します。空ファイルを実行するだけでは目的の処理を実現できません。")
        case "ネットワークコマンド実践":
            return .init("遠隔シェルを開くSSH、HTTP本文を読むcurl、JSON値を抽出するjqは異なる役割を担います。接続先・ホスト鍵の確認、HTTP応答、JSON構造を順に理解します。",
                         "許可済みの架空ホストと、failed=3を含むJSONの架空API。",
                         "ssh reviewer@demo.example.test\ncurl https://demo.example.test/report | jq '.summary.failed'",
                         "[模擬] 接続済み\n3",
                         "必要な値を抽出できました。SSH成功・HTTP成功・業務上の成功は同義ではありません。",
                         "実際の接続・認証・通信は行いません。")
        case "ディスク容量の管理":
            return .init("容量調査は df で対象ファイルシステムの空き、du で使用量が大きい場所、find で条件に合うファイル候補の順に進めます。候補の存在は削除許可や空き容量の回復を意味しません。",
                         "/workに12 GiBを保存予定。空き約20G、imagesが12G、draftsが3G。",
                         "df -h /work\ndu -sh images drafts\nfind drafts -type f -name '*.txt' -mtime +30",
                         "Avail 20G\n12G images\n3G drafts\ndrafts/old.txt",
                         "必要量と空きを比較し、さらに候補の個別容量・利用状況・保持方針・許可を確認します。read-onlyの調査です。")
        case "ユーザー作成のシナリオ":
            return .init("利用者管理は本人の識別と必要最小限のアクセスが目的です。新規作成、認証手順、補助グループの追加を分け、主グループと既存所属も確認します。",
                         "架空の研修アカウント trainee を作成し、許可済みの review グループだけ追加する。",
                         "useradd -m trainee\nid trainee\nusermod -aG review trainee",
                         "[模擬] trainee のUID、ホーム、既存所属と review の追加を確認",
                         "passwdは別の対話手順。実アカウントや秘密は扱わず、管理権限は安易に付与しません。")
        case "apt による実務パッケージ管理":
            return .init("検索・索引更新・導入済み確認は別操作です。apt update は索引を取得し、apt install は依存関係や容量を確認して導入します。変更後は対象を限定して登録状態を確認します。",
                         "架空Debian系端末で jq は未導入。",
                         "apt search jq\napt update\napt install jq\napt list --installed jq",
                         "[模擬] 利用可能な候補→索引更新→承認後の導入→[installed]",
                         "update だけでは既存ソフトは更新されません。実端末では許可、配布元、容量・依存関係を確認します。")
        case "systemctl コマンドの実践":
            return .init("サービスの状態・開始停止・起動時設定は独立した情報です。status で状態を読み、必要なら保守枠と権限の確認後に変更します。",
                         "架空の demo.service は active だが disabled。",
                         "systemctl status demo.service\nsystemctl is-enabled demo.service",
                         "Active: active (running)\ndisabled",
                         "現在稼働中でも自動起動設定は無効なことがあります。enable と start は同義ではなく、restart は停止を伴う可能性があります。")
        case "ネットワークトラブルシューティング":
            return .init("通信調査では自端末アドレス、宛先へのICMP応答、経路、待ち受けソケットの観測を分けます。どれか一つだけではサービスの正常性を証明できません。",
                         "文書用宛先 192.0.2.30 とローカル待受を調べる架空例。",
                         "ping -c 2 192.0.2.30\ntraceroute 192.0.2.30\nnetstat -an",
                         "[模擬] ICMP応答2件、一部ホップ無応答、127.0.0.1:8080 LISTEN",
                         "無応答のホップがあっても終点に到達することがあります。ローカル待受は外部アクセスやHTTP成功を意味しません。")
        case "ログ管理とシステムログ":
            return .init("journalctl の基本は記録の読み取り。-n で件数、-u で対象サービス、-p で重要度、--since/-S で時間を絞ります。複数条件を組み合わせると検索範囲が狭まります。",
                         "架空 demo.service の今日のエラー記録を読みたい。",
                         "journalctl -u demo.service -p err --since today",
                         "09:06 demo.service: timeout",
                         "対象・時間・重要度を限定した記録です。err はより重大な優先度も含みます。ログの読み取り権限や保存状況に依存します。")
        case "プロセス管理の実務シナリオ":
            return .init("プロセス終了前に PID、所有者、起動内容、状態を照合します。TERM は終了要求で、終了したかは再確認します。PIDの再利用や共有サービスへの影響もあるため、無応答だけで強制終了しません。",
                         "許可された架空のテスト処理 render PID421 と別処理422が存在。",
                         "ps -p 421 -o pid,user,stat,cmd\npgrep -a render",
                         "421 teacher R render draft\n422 teacher S render final",
                         "同名でも対象は421だけです。停止許可・影響を確認し、通常の終了手順を優先します。")
        default: return nil
        }
    }
}
