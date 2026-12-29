import SwiftUI

// MARK: - Dialogue lesson model (local, deterministic, no network)

struct LessonDialogueTurn: Identifiable {
    let id: Int
    let situation: String
    let prompt: String
    let choices: [String]
    let correctChoice: Int?
    let explanation: String
    let example: String?
    let caution: String?
}

struct LessonDialogueProgress: Codable, Equatable {
    var index = 0
    var selectedChoice: Int?
    var revealed = false
    var finished = false

    /// Reject stale or invalid stored state rather than skipping a teaching turn.
    func isValid(for turns: [LessonDialogueTurn]) -> Bool {
        guard turns.indices.contains(index) else { return false }
        let turn = turns[index]
        if let selectedChoice, !turn.choices.indices.contains(selectedChoice) { return false }
        if revealed && !turn.choices.isEmpty && selectedChoice == nil { return false }
        if finished && (index != turns.count - 1 || !revealed) { return false }
        return true
    }

    mutating func reveal(turn: LessonDialogueTurn) {
        guard !revealed, !finished, turn.id == index else { return }
        if !turn.choices.isEmpty {
            guard let selectedChoice, turn.choices.indices.contains(selectedChoice) else { return }
        }
        revealed = true
    }

    mutating func advance(count: Int) {
        guard revealed, !finished, count > 0 else { return }
        if index + 1 >= count {
            finished = true
        } else {
            index += 1
            selectedChoice = nil
            revealed = false
        }
    }
}

// A command's purpose comes before its spelling. Examples teach the real shell;
// the existing practice tab separately provides a local, scripted simulation.
private struct CommandTeachingNote {
    let situation: String
    let question: String
    let choices: [String]
    let correct: Int
    let why: String
    let example: String
    let caution: String?

    init(_ situation: String, _ question: String, _ choices: [String], _ correct: Int,
         _ why: String, _ example: String, _ caution: String? = nil) {
        self.situation = situation
        self.question = question
        self.choices = choices
        self.correct = correct
        self.why = why
        self.example = example
        self.caution = caution
    }
}

private let commandTeachingNotes: [String: CommandTeachingNote] = [
    "pwd": .init("共同作業中、今どこで作業しているかわからなくなりました。", "ファイルを変更する前に何を確認しますか？", ["現在のディレクトリの絶対パス", "ファイルの内容", "全ユーザーの一覧"], 0, "pwd は現在のディレクトリを絶対パスで示します。相対パスはそこが起点なので、先に確認すると別の場所のファイルを誤操作しにくくなります。", "pwd"),
    "ls": .init("資料フォルダに、名前のわからないファイルを探しに来ました。", "内容を開く前に、まず何を知りたいですか？", ["ファイルを削除できるか", "フォルダ内にどんな名前があるか", "自分のユーザー名"], 1, "ls はディレクトリ内の名前を一覧表示します。ls -l は詳細、ls -a は隠しファイルも表示します。まず一覧で対象を確認すれば、推測で名前を入力せずに済みます。", "ls -la"),
    "cd": .init("ホームにいる状態で、別のプロジェクトの作業を始めたい。", "別の場所にあるファイルを扱うには、最初に何を変えますか？", ["ファイル名", "管理者権限", "今いるディレクトリ"], 2, "cd はシェルの作業ディレクトリを移動します。以降の相対パスの基準が変わります。ファイル自体を移動する mv とは異なります。", "cd Documents\npwd"),
    "cp": .init("設定を書き換える前に、元の状態を残しておきたい。", "作業後も元ファイルを残すには？", ["別名に移動する", "複製してから編集する", "元を削除する"], 1, "cp は元を残したまま複製します。設定変更前の控えや、試作用のコピーを作るときに使います。第1引数がコピー元、第2引数がコピー先です。", "cp notes.txt notes.bak\nls", "コピー先が存在すると上書きされることがあります。先に ls で確認し、必要なら -i を使います。"),
    "mv": .init("メモを整理用のフォルダへ移したい。複製は不要です。", "実行後、元の場所にメモを残す必要はありますか？", ["残す必要はない", "元と同じものが二つ必要", "内容だけ読みたい"], 0, "mv は移動や名前変更に使います。コピーとは違い、元の名前・場所には残りません。整理やリネームでは余計な複製を作らずに済みます。", "mv memo.txt archive/\nls archive", "移動先の同名ファイルの上書きに注意します。"),
    "rm": .init("不要になった試験用ログだけを片付けたい。", "安全に削除する前に何をしますか？", ["すべてのログを一括削除する", "対象ファイル名を確認する", "権限を誰にでも付ける"], 1, "rm は対象を削除し、通常のゴミ箱には入りません。まず ls で対象を確認し、必要ならバックアップを取ります。", "ls old-test.log\nrm -i old-test.log", "実際の端末で重要ファイルを試しに削除しないでください。教材内の練習は模擬出力です。"),
    "mkdir": .init("授業の資料を保存する場所を用意したい。", "まだ存在しない保存先を作るには？", ["空のディレクトリを作る", "現在地を移動する", "ファイルを複製する"], 0, "mkdir はディレクトリを作ります。用途ごとにフォルダを分けると、ファイルを整理しやすくなります。", "mkdir lesson-notes\nls"),
    "touch": .init("後から内容を書き込むファイルを用意したい。", "touch が既存ファイルに対して行うことは？", ["必ず中身を消す", "名前を変更する", "更新時刻を変更する"], 2, "touch は存在しないファイルを空で作成し、既存ファイルの時刻を更新します。中身を編集するコマンドではありません。", "touch notes.txt"),
    "cat": .init("短い設定ファイルを読んで、値を確認したい。", "設定を変更せずに見たいときは？", ["ファイル名だけを見る", "テキストの中身を出力する", "ファイルを移動する"], 1, "cat はファイル内容を標準出力へ送ります。短いテキストをすぐ確認したり、他のコマンドへ渡したりするのに便利です。", "cat notes.txt", "大きなログでは less や head などが読みやすいことがあります。"),
    "grep": .init("長いログの中で ERROR の行だけ知りたい。", "全部の行を読む代わりに何をすれば効率的でしょう？", ["対象の文字列に一致する行だけ抽出する", "ファイルを複製する", "ファイルを削除する"], 0, "grep は指定パターンに一致する行を抽出します。ログからエラーが起きた時刻や内容を探す用途に適しています。", "grep 'ERROR' app.log"),
    "sed": .init("テキスト中の旧名称を新名称に置き換えた結果を確認したい。", "安全に置換を試す段階では？", ["元を即削除する", "結果だけ表示して確認する", "ネットワークへ送る"], 1, "sed は行単位のテキスト変換に使います。次の例は置換結果を表示するだけで、元のファイルを編集しません。", "sed 's/old/new/g' notes.txt", "実ファイルを書き換えるオプションはバックアップと確認後に使います。"),
    "wc": .init("ログが何行あるか集計したい。", "全行を目で数える代わりに、何を指定しますか？", ["権限", "コピー先", "数える単位"], 2, "wc は行数、単語数、バイト数を集計できます。-l は行数（正確には改行数）を指定します。", "wc -l app.log"),
    "chmod": .init("自分が書いたスクリプトを実行できないと表示されました。", "まず何を確認しますか？", ["そのファイルの権限", "全ファイルの削除", "サーバーの時刻"], 0, "chmod はファイルの読み・書き・実行権限を変更します。実行が必要な場合も、対象と必要な権限だけを変更します。", "ls -l demo.sh\nchmod u+x demo.sh", "誰でも書ける権限を安易に付けないでください。"),
    "bash": .init("同じ手順を毎日繰り返していて、確認漏れが発生しています。", "再利用できる手順にするには？", ["毎回すべて思い出す", "手順をスクリプトにまとめる", "作業ディレクトリを削除する"], 1, "bash はコマンドを解釈するシェルです。繰り返しの作業をスクリプト化することで再現性を高められます。", "bash demo.sh", "実行前にスクリプトの内容と作業ディレクトリを確認します。"),
    "./script": .init("自分で確認済みのスクリプトが現在のフォルダにあります。", "名前の前の ./ は何を指すでしょう？", ["ルートディレクトリ", "リモートホスト", "現在のディレクトリ"], 2, "./ は現在のディレクトリを明示します。実行には対象ファイルの実行権限と適切なインタプリタが必要です。", "./demo.sh", "出所不明のスクリプトは実行しないでください。"),
    "ssh": .init("手元ではなく管理権限のある検証サーバーで作業する必要があります。", "遠隔のシェルを使うには何が必要ですか？", ["接続先と認証", "ローカルのファイル名のみ", "すべての端末の権限"], 0, "ssh は暗号化されたリモート接続を提供します。接続先と認証を確認することで、別のサーバーへの誤接続を防ぎます。", "ssh user@example.test", "例示用ホストです。教材から実際の接続は行いません。"),
    "curl": .init("API のレスポンスが返るか調べたい。", "ブラウザを開かずに HTTP リクエストを試すには？", ["ローカルファイルを削除する", "URL に対してデータ取得を行う", "フォルダを作る"], 1, "curl は URL を指定してデータを送受信するコマンドです。API の動作確認で、本文や HTTP ヘッダなどが調べられます。", "curl -I https://example.com", "認証情報をログやコマンド履歴に残さないよう注意します。"),
    "jq": .init("API の JSON から目的の項目だけ読みたい。", "複雑な JSON の値を扱うには？", ["名前を変更する", "すべてを単なる文字列として置換する", "JSON の構造に従って値を抽出する"], 2, "jq は JSON を構造として扱い、整形や値の取り出しができます。文字列検索よりも目的のキーを正確に選べます。", "jq '.name' data.json"),
    "df": .init("ディスクが満杯という通知が来ました。", "最初に調べたい単位は？", ["ファイルシステム全体の空き容量", "ファイルの読み取り権限", "ファイルの文字数"], 0, "df はファイルシステムの使用量と空き容量を確認します。個々のファイル・ディレクトリの使用量を調べる du とは役割が異なります。", "df -h"),
    "du": .init("空き容量が少ないので、どのフォルダが大きいか特定したい。", "何を比較しますか？", ["各ユーザーの名前", "ディレクトリごとのディスク使用量", "ネットワーク接続数"], 1, "du はファイルやディレクトリのディスク使用量を集計します。-h は読みやすい単位、-s は合計を示します。", "du -sh Documents"),
    "ps": .init("アプリが動いているか、まず状態を知りたい。", "停止操作の前に必要な情報は？", ["サービスの名前だけ", "ファイルの内容", "実行中のプロセスと PID"], 2, "ps は実行中プロセスの情報を表示します。PID を把握すると、対象を取り違えずに状態を調べられます。", "ps"),
    "pgrep": .init("目的のアプリのプロセス ID を確認したい。", "プロセス名で探すと得られる情報は？", ["一致する PID", "空きディスク容量", "ファイルのアクセス権"], 0, "pgrep は条件に一致するプロセスの PID を探します。後続操作の前に一致結果を検証します。", "pgrep editor"),
    "kill": .init("終了したいプロセスがあるけれど、別の処理も動いています。", "操作前に確認すべきなのは？", ["現在の時刻だけ", "終了対象の PID と影響", "任意のプロセス"], 1, "kill は指定したプロセスにシグナルを送ります。通常は正常終了を求め、必要なプロセスかを確認してから操作します。", "ps", "この例は確認のみです。実際のプロセスを不用意に止めないでください。"),
    "find": .init("ファイルがどの下位フォルダにあるか分からない。", "階層をたどって探すには？", ["行の内容を検索する", "ネットワークを確認する", "開始場所とファイル名条件を指定する"], 2, "find は指定したディレクトリから階層をたどり、名前などの条件に合うファイルを検索します。", "find . -name 'notes.txt'"),
    "journalctl": .init("サービスの調子が悪いので原因を調べたい。", "いきなり再起動する前に？", ["ログからいつ何が起きたか確認する", "全ログを削除する", "ファイルをコピーする"], 0, "journalctl は systemd のジャーナルを参照します。サービスの記録を読み取ることで、障害原因を調べる手掛かりが得られます。", "journalctl -n 20"),
    "id": .init("共有フォルダが開けないので、所属グループを調べたい。", "先に知りたいのは？", ["ディスク容量", "現在ユーザーの ID とグループ", "ファイルの中身"], 1, "id はユーザー ID、グループ ID、所属グループを表示します。権限の問題を調べるときに役立ちます。", "id"),
    "ip": .init("ネットにつながらない。端末が IP アドレスを持っているか確かめたい。", "最初にどの情報を調べますか？", ["プロセスの PID", "ログの行数", "インターフェースとアドレス"], 2, "ip はネットワークインターフェースやアドレスなどの状態を調べられます。設定変更の前に現状を観察します。", "ip addr show"),
    "ping": .init("接続先に届くか確かめたい。", "応答がないとき、何を断定できますか？", ["これだけでは原因を断定できない", "必ずサーバーが停止している", "パスワードが間違っている"], 0, "ping は ICMP 応答を用いて疎通を調べる一手段です。応答がない場合、通信経路やファイアウォール等も原因になり得ます。", "ping -c 3 example.com", "教材では通信を実行しません。"),
    "apt": .init("必要なツールを導入する前に、利用できるパッケージを調べたい。", "ディストリビューションによって異なるのは？", ["ファイル名だけ", "パッケージ管理ツール", "シェルの現在地"], 1, "apt は Debian 系でパッケージの検索・管理を行います。利用する OS と実行する操作を確認してから導入します。", "apt search jq"),
    "traceroute": .init("接続先までの通信経路がどこを通るのか調べたい。", "疎通だけでなく、途中の経路の目安を知るためには？", ["ファイルを移動する", "経由するホップを調べる", "ディスク容量を確認する"], 1, "traceroute は通信経路上の応答を観察するツールです。応答しないホップがあっても、必ずしも通信断とは限りません。", "traceroute example.com", "この教材では通信を実行しません。環境によっては別途インストールが必要です。"),
    "netstat": .init("接続や待ち受け状態の情報を確認したい。", "今の接続状況を調べるには？", ["ネットワークソケットの一覧", "学習記録の一覧", "ファイルの更新日"], 0, "netstat は接続状況などを確認する従来のツールです。新しい Linux では ss が代替として使われることもあります。", "netstat -an"),
    "useradd": .init("検証端末で新しい利用者の作業領域を分けたい。", "利用者ごとのアカウントがあると何が変わりますか？", ["すべての人が管理者になる", "同じアカウントを共有する", "利用者の識別と権限管理がしやすくなる"], 2, "useradd はユーザーアカウントを作成する管理操作です。ホームディレクトリの作成などは設定・オプションに依存します。", "id", "例は確認だけです。実端末のユーザー追加は管理者の許可を得て行います。"),
    "usermod": .init("既存の利用者が必要な共有グループに所属していない。", "変更の前に調べるべきなのは？", ["現在の所属グループと必要なアクセス", "ファイルの文字数", "全アカウントのパスワード"], 0, "usermod は既存ユーザーの属性を変更します。追加するグループや変更対象を確認し、既存の必要な権限を失わせないようにします。", "id", "管理操作です。教材の模擬出力以外では、この例を変更コマンドとして実行しません。"),
    "passwd": .init("利用者自身が認証用パスワードを変更したい。", "安全に変更する際に避けるべき操作は？", ["本人が入力する", "パスワードを平文で記録する", "変更後に認証を確認する"], 1, "passwd はユーザーのパスワードを変更するためのコマンドです。秘密は端末の入力欄に入れ、会話やログに記録しないようにします。", "passwd", "この教材は実際のアカウントの変更やパスワード入力を行いません。"),
    "systemctl": .init("サービスが稼働中か確認したい。", "設定変更なしで状態を知る操作は？", ["restart", "enable", "status"], 2, "systemctl は systemd のユニットを管理します。status は状態を確認する操作で、再起動や起動時の設定変更とは別です。", "systemctl status example.service", "架空のサービス名です。実際のサービスの変更は管理権限と影響の確認後に行います。")
]

private let conceptTeachingNotes: [String: CommandTeachingNote] = [
    "カーネル・ディストリビューション・GNU": .init("同じ Linux でも異なる製品名があって迷っています。", "ハードウェアとソフトウェアを橋渡しする中核はどれでしょう？", ["カーネル", "デスクトップの壁紙", "パッケージ名"], 0, "カーネルはCPU・メモリ・機器などを管理します。ディストリビューションはカーネルやツールを組み合わせて、使いやすいOS環境として提供します。", "uname -s"),
    "シェルの種類とコマンド実行の仕組み": .init("ターミナルに入力した文字が、どうやって処理されるのか疑問です。", "入力を解釈してコマンドの起動などを担うのは？", ["ファイル名", "シェル", "画面解像度"], 1, "シェルが入力を解釈し、必要に応じてプログラムを起動します。ターミナルは文字の入出力を扱う窓口です。", "echo hello"),
    "Linuxファイルシステム階層（FHS）": .init("自分の資料とシステム設定を、どこに置くべきか迷いました。", "個人の作業ファイルを置くのに通常適している場所は？", ["/etc", "/boot", "自分のホームディレクトリ"], 2, "ホームはユーザー自身の資料、/etc は多くのシステム設定に使われます。役割を意識して場所を選ぶと、他の利用者やシステムへの影響を減らせます。", "pwd"),
    "ユーザーとグループの概念": .init("複数人が同じシステムを使うことになりました。", "共有ファイルへのアクセスを必要な利用者だけに許可するには？", ["グループと権限で範囲を定める", "全員を管理者にする", "全員で一つのパスワードを共有する"], 0, "ユーザーごとの識別とグループによる権限の割り当てを使うと、必要な人にだけアクセスを許可できます。", "id"),
    "パッケージ管理コマンド入門": .init("必要なツールをインストールして今後も更新したい。", "配布元や更新をまとめて管理できる仕組みは？", ["アーカイブの名前を変える", "パッケージ管理システム", "すべてのファイルを手動でコピーする"], 1, "パッケージ管理では依存関係や導入・更新の記録を扱います。環境に合う公式の仕組みを確認することが保守につながります。", "apt search jq"),
    "systemd とサービスの基本": .init("Web サービスが正常に動作しているか調べたい。", "最初に行うべきなのは？", ["無条件で再起動", "すべてのログを消去", "対象サービスの状態を確認"], 2, "サービス管理では稼働状況の確認と設定変更を区別します。先に状態やログを読むと、問題を切り分けやすくなります。", "systemctl status example.service", "架空のサービス名を示しています。"),
    "ネットワークの基本概念": .init("同僚の端末はネットにつながるのに、自分の端末だけつながりません。", "最初に確認する情報は？", ["自分のネットワーク設定と疎通状態", "他のアプリの文字サイズ", "重要ファイルの消去"], 0, "ネットワークの問題は端末の設定、通信経路、接続先などのどこでも起こり得ます。原因を決めつけず状態を順に確認します。", "ip addr show"),
    "ディスクとログ管理の基礎": .init("保存時に空き容量不足が表示されました。", "ファイルを削除する前に何を調べますか？", ["ユーザーのパスワード", "全体の空き容量と各フォルダの使用量", "通信相手の名前"], 1, "df と du は、全体の空き容量と個々の使用量を別々に調べます。原因を見つけてから安全な整理を選びます。", "df -h"),
    "ログ管理とシステムログ": .init("処理に失敗したけれど、いつから起きているのか分かりません。", "まず読むべき情報は？", ["ファイルの装飾", "端末の壁紙", "時刻とイベントが記録されたログ"], 2, "ログには動作やエラーの手掛かりがあります。条件を絞って時系列を確認し、再現したり原因を推定したりするために使います。", "journalctl -n 20"),
    "プロセス管理の基礎": .init("動作が止まっているように見えるアプリがあります。", "停止操作を始める前の確認は？", ["対象プロセスの状態とPID", "すべてのアプリを終了", "ファイルを削除"], 0, "プロセスは実行中のプログラムの単位です。対象をPIDなどで特定し、その状態と他の処理への影響を確認します。", "ps")
]

private func commandKey(_ line: String) -> String {
    let command = normalizedCommandLine(line)
    if command.hasPrefix("./") { return "./script" }
    let token = command.split(separator: " ").first.map(String.init)?.lowercased() ?? ""
    if ["status", "restart", "enable"].contains(token) { return "systemctl" }
    if ["update", "install"].contains(token) { return "apt" }
    return token
}

enum LessonDialogue {
    private static func reflectionPrompt(for section: ConceptSection) -> String {
        let heading = section.heading
        if heading.contains("注意") || heading.contains("安全") || heading.contains("権限") {
            return "操作を始める前に、どんな確認をすると誤操作や意図しない変更を防げそうですか？"
        }
        if heading.contains("違い") || heading.contains("比較") || heading.contains("使い分け") {
            return "似たコマンドでも、目的や結果が違います。今回の「\(heading)」では、どんな条件で選び分ける必要がありそうですか？"
        }
        if heading.contains("オプション") || heading.contains("使い方") {
            return "同じコマンドで、必要な表示や対象だけを指定するにはどんな工夫ができそうですか？"
        }
        if heading.contains("役割") || heading.contains("とは") || heading.contains("基礎") {
            return "この機能がなかったら、どんな作業が不便になると思いますか？ まずあなたの言葉で考えてみましょう。"
        }
        if section.codeSample != nil {
            return "「\(heading)」を実際に試すなら、操作の前後で何が変わるか、何を観察すべきか予想してみましょう。"
        }
        return "「\(heading)」が必要になる場面を一つ思い浮かべてください。解説と自分の予想を比べましょう。"
    }

    static func turns(for lesson: Lesson) -> [LessonDialogueTurn] {
        var result: [LessonDialogueTurn] = []
        var commands = Set<String>()

        func append(situation: String, prompt: String, choices: [String] = [], correct: Int? = nil,
                    explanation: String, example: String? = nil, caution: String? = nil) {
            result.append(.init(id: result.count, situation: situation, prompt: prompt, choices: choices,
                                correctChoice: correct, explanation: explanation, example: example, caution: caution))
        }
        func addCommand(_ command: String) {
            let key = commandKey(command)
            guard !key.isEmpty, !commands.contains(key), let note = commandTeachingNotes[key] else { return }
            commands.insert(key)
            append(situation: note.situation, prompt: note.question, choices: note.choices,
                   correct: note.correct, explanation: note.why, example: note.example, caution: note.caution)
        }

        switch lesson.content {
        case .concept(let concept):
            if let note = conceptTeachingNotes[lesson.title] {
                append(situation: note.situation, prompt: note.question, choices: note.choices,
                       correct: note.correct, explanation: note.why, example: note.example, caution: note.caution)
            } else {
                addCommand(lesson.title)
            }
            for section in concept.sections {
                // Keep every original explanation, sample and tip; reveal individually.
                append(situation: "ここでは「\(section.heading)」を整理します。",
                       prompt: reflectionPrompt(for: section),
                       explanation: section.body, example: section.codeSample, caution: section.tip)
            }
        case .quest(let quest):
            addCommand(quest.answer)
            append(situation: quest.scenario, prompt: quest.prompt,
                   explanation: "作業の目的と対象を整理してから、コマンドを選びます。実践では選択肢を見て自分で判断し、出力で結果を確かめましょう。",
                   caution: "次の実践ではヒントを利用できます。ここでは正解を先に表示しません。")
        case .scenario(let scenario):
            append(situation: scenario.setup, prompt: "ゴールは「\(scenario.goal)」。いきなり操作せず、確認と変更をどんな順番で進めるか考えましょう。",
                   explanation: "状態を確認し、対象を決め、必要な操作だけ行い、結果を確認する。この順番を意識すると、問題の切り分けや誤操作の防止につながります。")
            for step in scenario.steps {
                let count = result.count
                addCommand(step.answer)
                if result.count == count && commandTeachingNotes[commandKey(step.answer)] == nil {
                    append(situation: step.prompt, prompt: "この手順で確認したい情報・変更したい対象は何でしょう？",
                           explanation: "目的と対象を言葉にしてから選択肢を比較します。実践のヒントと模擬出力を使い、選んだ操作の結果を確かめます。")
                }
            }
        case .quiz(let quiz):
            append(situation: "これまでの「\(lesson.title)」を振り返りましょう。全\(quiz.questions.count)問で理解を確認します。",
                   prompt: "各コマンドについて、何を調べるためのものか、何が変わるか、何が変わらないかを思い出してください。",
                   explanation: "選択肢の文字列を暗記するより、その動作と目的が一致するかを考えることが大切です。実践では回答後に解説が表示されます。")
        }
        if result.isEmpty {
            append(situation: lesson.title, prompt: "このテーマについて知っていることを一つ思い出しましょう。",
                   explanation: "このレッスンには詳しい教材がまだありません。コースの他の教材から学ぶこともできます。")
        }
        return result
    }
}

// MARK: - Teaching UI

struct LessonLearningTabView: View {
    let lesson: Lesson
    let course: Course
    @Binding var progress: LessonDialogueProgress
    let onContinue: () -> Void

    private var turns: [LessonDialogueTurn] { LessonDialogue.turns(for: lesson) }
    private var isConcept: Bool {
        if case .concept = lesson.content { return true }
        return false
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("ガイドレッスン")
                        .font(.headline)
                        .foregroundColor(ModernTheme.textPrimary)
                    Text("状況を考える → 理由を知る → 実践")
                        .font(.subheadline)
                        .foregroundColor(ModernTheme.textSecondary)
                }
                Spacer(minLength: 8)
                Text(progress.finished ? "完了" : "\(min(progress.index + 1, turns.count)) / \(turns.count)")
                    .font(.caption.monospacedDigit().weight(.semibold))
                    .foregroundColor(course.level.modernColor)
            }
            ProgressView(value: progress.finished ? Double(turns.count) : Double(progress.index),
                         total: Double(turns.count))
                .tint(course.level.modernColor)
                .accessibilityLabel("ガイドレッスンの進捗")

            if progress.finished {
                mentorBubble(title: "整理できましたか？", text: isConcept
                    ? "説明を読み終えました。復習したいときはもう一度考えることもできます。"
                    : "次は実践です。ここまでの理由を思い出しながら、自分で操作を選んで結果を確認しましょう。")
                if !isConcept {
                    action("実践へ進む", icon: "terminal", action: onContinue)
                }
                Button("ガイドをもう一度読む") { progress = LessonDialogueProgress() }
                    .font(.subheadline.weight(.medium))
                    .foregroundColor(course.level.modernColor)
                    .frame(minHeight: 44)
            } else {
                let turn = turns[min(progress.index, turns.count - 1)]
                mentorBubble(title: "こんなとき", text: turn.situation)
                mentorBubble(title: "あなたならどうする？", text: turn.prompt)
                if !turn.choices.isEmpty {
                    ForEach(turn.choices.indices, id: \.self) { index in
                        choiceRow(turn.choices[index], index: index, correct: turn.correctChoice)
                    }
                }
                if !progress.revealed {
                    action(turn.choices.isEmpty ? "考えたので解説を見る" : "理由を確認する",
                           icon: "lightbulb") { progress.reveal(turn: turn) }
                        .disabled(!turn.choices.isEmpty && progress.selectedChoice == nil)
                        .opacity(!turn.choices.isEmpty && progress.selectedChoice == nil ? 0.45 : 1)
                } else {
                    if let correct = turn.correctChoice {
                        let matched = progress.selectedChoice == correct
                        mentorBubble(title: matched ? "その考え方で合っています" : "別の見方をしてみましょう",
                                     text: matched ? "なぜこの選択が役立つのかを整理します。" :
                                        "今回の目的に合うのは「\(turn.choices[correct])」です。")
                    }
                    mentorBubble(title: "なぜ必要なのか", text: turn.explanation)
                    if let example = turn.example {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("実端末での入力・出力例", systemImage: "terminal")
                                .font(.caption.weight(.semibold))
                                .foregroundColor(ModernTheme.textSecondary)
                            CodeBlock(text: example, accent: course.level.modernColor)
                            Text("教材での例示です。ここから実際のコマンドは実行しません。")
                                .font(.caption)
                                .foregroundColor(ModernTheme.textSecondary)
                        }
                    }
                    if let caution = turn.caution {
                        mentorBubble(title: "覚えておきたいこと", text: caution)
                    }
                    action(progress.index + 1 == turns.count ? "ガイドを終える" : "次の会話へ",
                           icon: "arrow.right") { progress.advance(count: turns.count) }
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 10)
    }

    private func mentorBubble(title: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "chevron.left.forwardslash.chevron.right")
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(course.level.modernColor)
                .frame(width: 34, height: 34)
                .background(course.level.modernColor.opacity(0.13), in: RoundedRectangle(cornerRadius: 10))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 7) {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundColor(course.level.modernColor)
                Text(text)
                    .font(.body)
                    .foregroundColor(ModernTheme.textPrimary)
                    .lineSpacing(5)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(ModernTheme.bgCard, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(ModernTheme.border, lineWidth: 1))
        }
    }

    private func choiceRow(_ title: String, index: Int, correct: Int?) -> some View {
        let selected = progress.selectedChoice == index
        let isCorrect = progress.revealed && correct == index
        return Button {
            guard !progress.revealed else { return }
            progress.selectedChoice = index
        } label: {
            HStack(spacing: 10) {
                Image(systemName: isCorrect ? "checkmark.circle.fill" : selected ? "largecircle.fill.circle" : "circle")
                    .foregroundColor(isCorrect ? ModernTheme.success : course.level.modernColor)
                Text(title)
                    .font(.body.weight(selected ? .semibold : .regular))
                    .foregroundColor(ModernTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(14)
            .frame(minHeight: 48)
            .background(selected || isCorrect ? course.level.modernColor.opacity(0.11) : ModernTheme.bgCard,
                        in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(selected ? course.level.modernColor : ModernTheme.border))
        }
        .buttonStyle(.plain)
        .disabled(progress.revealed)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityHint(isCorrect ? "正しい選択肢" : "")
    }

    private func action(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title).font(.headline)
                Spacer()
                Image(systemName: icon).accessibilityHidden(true)
            }
            .padding(15)
            .frame(minHeight: 50)
            .foregroundColor(ModernTheme.textPrimary)
            .background(ModernTheme.bgCard, in: RoundedRectangle(cornerRadius: 13))
            .overlay(RoundedRectangle(cornerRadius: 13).stroke(course.level.modernColor, lineWidth: 1.5))
        }
        .buttonStyle(.plain)
    }
}
