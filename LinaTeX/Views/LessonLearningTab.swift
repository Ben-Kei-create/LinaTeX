import SwiftUI

// MARK: - Dialogue lesson model (local, deterministic, no network)

struct LessonDialogueTurn: Identifiable {
    let id: Int
    let situation: String
    let prompt: String
    let choices: [String]
    let correctChoice: Int?
    let choiceFeedback: [String]

    func feedback(for choice: Int) -> String? {
        guard choiceFeedback.indices.contains(choice) else { return nil }
        return choiceFeedback[choice]
    }
    let explanation: String
    let example: String?
    let caution: String?
    let workedExample: TeachingWorkedExample?
}

struct LessonDialogueProgress: Codable, Equatable {
    // Missing revision in a v1 save decodes as nil. Earlier completed turns stay valid.
    // Revision 3 changes the teaching material from question-first to instruction-first.
    private static let currentRevision = 3
    var revision: Int? = LessonDialogueProgress.currentRevision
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

    func resumed(for turns: [LessonDialogueTurn]) -> Self? {
        guard isValid(for: turns), (revision ?? 1) <= Self.currentRevision else { return nil }
        var result = self
        if revision != Self.currentRevision {
            result.revision = Self.currentRevision
            // The turn order is unchanged, but revised choices cannot inherit a selection.
            if !finished && !turns[index].choices.isEmpty {
                result.selectedChoice = nil
                result.revealed = false
            }
        }
        return result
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
    let feedback: [String]
    let why: String
    let example: String
    let caution: String?

    init(_ situation: String, _ question: String, _ choices: [String], _ correct: Int,
         _ feedback: [String], _ why: String, _ example: String, _ caution: String? = nil) {
        self.situation = situation
        self.question = question
        self.choices = choices
        self.correct = correct
        self.feedback = feedback
        self.why = why
        self.example = example
        self.caution = caution
    }
}

private let commandTeachingNotes: [String: CommandTeachingNote] = [
    "pwd": .init("別のプロジェクトで同じ名前の設定ファイルを編集する予定です。いまいる場所が確かではありません。", "作業ディレクトリの絶対パスを確かめるには？", ["pwd", "ls", "cd .."], 0, ["正解。相対パスの起点が分かります。", "ls は中身の名前を表示します。同じ名前が別の場所にもあれば現在地は判断できません。", "cd .. は親へ移動します。調べるだけなら移動する必要はありません。"], "pwd は現在のディレクトリを絶対パスで示します。相対パスはそこが起点なので、先に確認すると別の場所のファイルを誤操作しにくくなります。", "pwd"),
    "ls": .init("ログを探すために logs フォルダを開きました。正確なファイル名は覚えていません。", "まず名前の一覧だけを確認するには？", ["pwd", "ls", "cat"], 1, ["pwd は現在の場所を表示しますが、その中の名前は分かりません。", "正解。一覧を見てから読む対象を選べます。", "cat は対象のファイルの内容を読む操作です。今回はまだ名前が分かりません。"], "ls はディレクトリ内の名前を一覧表示します。ls -l は詳細、ls -a は隠しファイルも表示します。まず一覧で対象を確認すれば、推測で名前を入力せずに済みます。", "ls -la"),
    "cd": .init("ホームから Documents に移り、そこで相対パスを使って作業したい。", "どの操作なら以降の作業の起点が変わりますか？", ["ls Documents", "mv Documents archive", "cd Documents"], 2, ["ls で中を見られますが、現在地は変わりません。", "mv はディレクトリそのものを別の場所へ移します。今回は作業場所だけを変えます。", "正解。以降の相対パスは Documents から解決されます。"], "cd はシェルの作業ディレクトリを移動します。以降の相対パスの基準が変わります。ファイル自体を移動する mv とは異なります。", "cd Documents\npwd"),
    "cp": .init("作業メモを更新する前に控えを残したい。元の名前でも引き続き使う必要があります。", "どの操作が目的に合いますか？", ["mv notes.txt notes.bak", "cp notes.txt notes.bak", "touch notes.bak"], 1, ["mv では元の名前がなくなります。今回は編集元を残したいので不適切です。", "正解。編集用の元ファイルを残し、同じ内容の控えを用意できます。", "touch では空のファイルを作るだけです。元の内容は保存されません。"], "cp は元を残したまま複製します。設定変更前の控えや、試作用のコピーを作るときに使います。第1引数がコピー元、第2引数がコピー先です。", "cp notes.txt notes.bak\nls", "コピー先が存在すると上書きされることがあります。先に ls で確認し、必要なら -i を使います。"),
    "mv": .init("作業済みメモを archive/ に整理します。元の場所に二重に残したくありません。", "どの操作なら一度で目的に合いますか？", ["mv memo.txt archive/", "cp memo.txt archive/", "mkdir archive"], 0, ["正解。元の名前・場所から移動します。", "cp では元も残ります。整理だけなら複製は余分です。", "mkdir は保存先を作る操作です。既にある archive/ にメモを移すことはできません。"], "mv は移動や名前変更に使います。コピーとは違い、元の名前・場所には残りません。整理やリネームでは余計な複製を作らずに済みます。", "mv memo.txt archive/\nls archive", "移動先の同名ファイルの上書きに注意します。"),
    "rm": .init("old-test.log だけを確認しながら削除したい。ほかのログは必要です。", "対象を絞り、安全性も高める方法は？", ["rm *.log", "ls old-test.log の後に rm -i old-test.log", "rm -f old-test.log"], 1, ["*.log は必要なログまで含み得ます。削除対象を正確に指定しましょう。", "正解。対象名を確認し、削除前の対話確認も行えます。", "-f は確認を抑制する方向の指定です。今回の不安を解消する仕組みにはなりません。"], "rm は対象を削除し、通常のゴミ箱には入りません。まず ls で対象を確認し、必要ならバックアップを取ります。", "ls old-test.log\nrm -i old-test.log", "実際の端末で重要ファイルを試しに削除しないでください。教材内の練習は模擬出力です。"),
    "mkdir": .init("プロジェクト内にまだ存在しない reports フォルダを作りたい。", "ファイルではなくディレクトリを新設する操作は？", ["mkdir reports", "touch reports", "cd reports"], 0, ["正解。ディレクトリという保存場所を作ります。", "touch は通常の空ファイルを作る場合に使います。", "cd は存在するディレクトリへ移動する操作です。新設はしません。"], "mkdir はディレクトリを作ります。用途ごとにフォルダを分けると、ファイルを整理しやすくなります。", "mkdir lesson-notes\nls"),
    "touch": .init("既存の notes.txt のデータを残したまま、更新時刻を現在にしたい。", "どの操作が目的に合いますか？", ["echo '' > notes.txt", "cp notes.txt notes.bak", "touch notes.txt"], 2, ["リダイレクトの > は内容を置き換えるため、元のデータを失うおそれがあります。", "cp は控えを作るには有用ですが、元の時刻を更新する操作ではありません。", "正解。存在するファイルの内容を保持したまま時刻を更新できます。"], "touch は存在しないファイルを空で作成し、既存ファイルの時刻を更新します。中身を編集するコマンドではありません。", "touch notes.txt"),
    "cat": .init("短い設定ファイルの全行をその場で読みたい。", "ファイルを編集せず、全内容を出すには？", ["head -n 1 config.txt", "cat config.txt", "ls -l config.txt"], 1, ["head -n 1 は先頭一行だけです。今回の全内容は表示しません。", "正解。短いテキストを標準出力に表示するのに便利です。", "ls -l はサイズや権限などを示します。設定の値は読めません。"], "cat はファイル内容を標準出力へ送ります。短いテキストをすぐ確認したり、他のコマンドへ渡したりするのに便利です。", "cat notes.txt", "大きなログでは less や head などが読みやすいことがあります。"),
    "grep": .init("ログに ERROR の記録が散らばっています。行全体を確認したい。", "一致した行を全部取り出すには？", ["grep 'ERROR' app.log", "head app.log", "find . -name 'ERROR'"], 0, ["正解。該当文字を含む行を抽出します。", "head は先頭の一部だけです。途中や末尾の ERROR は見落とします。", "find の -name はファイル名を照合します。ログの内容検索にはなりません。"], "grep は指定パターンに一致する行を抽出します。ログからエラーが起きた時刻や内容を探す用途に適しています。", "grep 'ERROR' app.log"),
    "sed": .init("旧名称を新名称へ一括置換する前に、結果だけを画面に出したい。", "元のファイルを更新せずに試すには？", ["grep 'old' notes.txt", "sed 's/old/new/g' notes.txt", "sed -i 's/old/new/g' notes.txt"], 1, ["grep は該当行を探せますが置換結果は得られません。", "正解。変換結果を標準出力で確認し、必要なら後で保存できます。", "-i は実ファイルを編集する指定です。環境差もあるため検証前の使用は避けましょう。"], "sed は行単位のテキスト変換に使います。次の例は置換結果を表示するだけで、元のファイルを編集しません。", "sed 's/old/new/g' notes.txt", "実ファイルを書き換えるオプションはバックアップと確認後に使います。"),
    "wc": .init("ログの行数を集計したい。単語数やバイト数は不要です。", "どの指定が適切ですか？", ["wc -w app.log", "wc -c app.log", "wc -l app.log"], 2, ["-w は単語数です。一行に複数の単語があると目的とずれます。", "-c はバイト数です。行数とは別の情報です。", "正解。-l は改行数を数えます。末尾に改行がない場合には注意します。"], "wc は行数、単語数、バイト数を集計できます。-l は行数（正確には改行数）を指定します。", "wc -l app.log"),
    "chmod": .init("自分が所有する demo.sh に自分用の実行権限だけが必要です。", "他の権限に余計な変更を加えない方法は？", ["chmod u+x demo.sh", "chmod a+x demo.sh", "chmod 777 demo.sh"], 0, ["正解。所有者の実行ビットだけを追加します。", "a+x は他の利用者にも実行権限を追加します。必要範囲より広すぎます。", "777 は読み・書き・実行を全員に許可します。目的に対して過剰です。"], "chmod はファイルの読み・書き・実行権限を変更します。実行が必要な場合も、対象と必要な権限だけを変更します。", "ls -l demo.sh\nchmod u+x demo.sh", "誰でも書ける権限を安易に付けないでください。"),
    "bash": .init("自分が書いた Bash のスクリプト demo.sh を確認済みです。実行ビットはまだ付いていません。", "実行ビットを追加せず Bash で読むには？", ["./demo.sh", "bash demo.sh", "cat demo.sh"], 1, ["./ はファイル自身を起動するため、通常は実行権限が必要です。", "正解。Bash を起動してスクリプトの内容を解釈させます。読み取り権限は必要です。", "cat は内容を表示するだけです。コマンドを解釈しません。"], "bash はコマンドを解釈するシェルです。繰り返しの作業をスクリプト化することで再現性を高められます。", "bash demo.sh", "実行前にスクリプトの内容と作業ディレクトリを確認します。"),
    "./script": .init("現在のディレクトリに、実行権限と適切な shebang のある demo.sh があります。", "パス検索に任せず、そこにあるファイルを直接実行するには？", ["demo.sh", "/demo.sh", "./demo.sh"], 2, ["名前だけだと通常は PATH で検索され、現在のディレクトリは対象とは限りません。", "/ はルートディレクトリです。いまいる場所とは限りません。", "正解。./ は現在ディレクトリからの相対パスを明示します。"], "./ は現在のディレクトリを明示します。実行には対象ファイルの実行権限と適切なインタプリタが必要です。", "./demo.sh", "出所不明のスクリプトは実行しないでください。"),
    "ssh": .init("管理許可のある検証サーバーで対話的にコマンドを使いたい。", "遠隔のシェルに接続するには？", ["ssh user@example.test", "curl https://example.test", "ping example.test"], 0, ["正解。認証を経て遠隔のシェルで作業するための仕組みです。", "curl は URL へのデータ送受信です。遠隔シェルは開きません。", "ping は疎通の確認です。ログインやシェル操作はできません。"], "ssh は暗号化されたリモート接続を提供します。接続先と認証を確認することで、別のサーバーへの誤接続を防ぎます。", "ssh user@example.test", "例示用ホストです。教材から実際の接続は行いません。"),
    "curl": .init("Web API の HTTP レスポンスが返るか、ターミナルから確認したい。", "HTTP ヘッダを確認するには？", ["ping example.com", "curl -I https://example.com", "ssh example.com"], 1, ["ping が応答しても HTTP サービスが正常とは限りません。", "正解。-I で HTTP のヘッダを要求できます。API が HEAD 非対応の場合は別途 GET を確認します。", "ssh は遠隔ログイン用です。HTTP のレスポンス確認にはなりません。"], "curl は URL を指定してデータを送受信するコマンドです。API の動作確認で、本文や HTTP ヘッダなどが調べられます。", "curl -I https://example.com", "認証情報をログやコマンド履歴に残さないよう注意します。"),
    "jq": .init("JSON の name キーの値だけが欲しい。JSON の整形や空白の違いに左右されたくありません。", "構造を解釈して値を取り出すには？", ["grep name data.json", "cat data.json", "jq '.name' data.json"], 2, ["grep は文字列を含む行に一致します。別の階層の name も拾い得ます。", "cat はファイル全体を出します。目的の値を選択できません。", "正解。JSON のキーを指定して構造に沿った取り出しができます。"], "jq は JSON を構造として扱い、整形や値の取り出しができます。文字列検索よりも目的のキーを正確に選べます。", "jq '.name' data.json"),
    "df": .init("保存に失敗しました。まずどのファイルシステムが満杯なのか確かめます。", "全体の空き容量を表示するには？", ["df -h", "du -sh .", "ls -lh"], 0, ["正解。使用量・空き容量とマウント先を確認できます。", "du は指定したファイルやディレクトリが使う容量を集計します。空き容量ではありません。", "ls -lh は個々のファイルの見かけのサイズなどを表示します。全体の空き容量は分かりません。"], "df はファイルシステムの使用量と空き容量を確認します。個々のファイル・ディレクトリの使用量を調べる du とは役割が異なります。", "df -h"),
    "du": .init("ファイルシステムが満杯だと分かりました。Documents がどの程度の容量を使うか調べます。", "Documents の使用量合計を求めるには？", ["df -h Documents", "du -sh Documents", "ls -lh Documents"], 1, ["df は Documents が載るファイルシステム全体についての情報です。", "正解。-s は合計、-h は読みやすい単位で表示します。", "ls は一覧の個別サイズを示します。下位ディレクトリを含めた容量集計ではありません。"], "du はファイルやディレクトリのディスク使用量を集計します。-h は読みやすい単位、-s は合計を示します。", "du -sh Documents"),
    "ps": .init("アプリが重いという連絡がありました。PID だけでなくプロセスの情報を一度一覧に出したい。", "状態を変えず、プロセス一覧を確認するには？", ["kill 1234", "pgrep editor", "ps aux"], 2, ["kill はシグナルを送る変更操作です。まだ調査段階なので実行しません。", "pgrep は条件に合う PID を探すのに便利ですが、詳しい一覧を見る操作ではありません。", "正解。プロセスの情報を一覧にし、調査対象を絞れます。"], "ps は実行中プロセスの情報を表示します。PID を把握すると、対象を取り違えずに状態を調べられます。", "ps"),
    "pgrep": .init("プロセス名が editor だと分かっています。まず該当する PID だけ探したい。", "名前を条件に PID を取得するには？", ["pgrep editor", "ps aux", "grep editor app.log"], 0, ["正解。プロセス名などの条件に合う PID を取得できます。", "ps aux でも手動で探せますが、対象を絞った PID の取得には pgrep が直接的です。", "ファイル内の文字列検索です。現在動いているプロセスの PID は保証されません。"], "pgrep は条件に一致するプロセスの PID を探します。後続操作の前に一致結果を検証します。", "pgrep editor"),
    "kill": .init("自分が起動した処理が停止要求を無視しているようです。PID はまだ特定できていません。", "終了操作より先に行うべきことは？", ["同じ名前の全処理にシグナルを送る", "ps などで対象の PID と影響を確認", "強制終了のシグナルを指定する"], 1, ["同名の無関係な処理もあるため、対象を特定してから操作します。", "正解。停止が必要な処理とほかの処理を区別することが先です。", "強制終了では後処理が行えないことがあります。まず対象と通常の終了方法を確認してください。"], "kill は指定したプロセスにシグナルを送ります。通常は正常終了を求め、必要なプロセスかを確認してから操作します。", "ps", "この例は確認のみです。実際のプロセスを不用意に止めないでください。"),
    "find": .init("名前が notes.txt のファイルを、いまの場所以下の階層から探したい。", "名前を条件に階層を検索するには？", ["ls .", "grep -r notes.txt .", "find . -name 'notes.txt'"], 2, ["ls は指定場所の名前を表示しますが通常は階層全体を検索しません。", "grep -r は主にファイル内容を検索します。ファイル名の一致とは別です。", "正解。開始場所を . に指定し、名前を条件に階層を探索します。"], "find は指定したディレクトリから階層をたどり、名前などの条件に合うファイルを検索します。", "find . -name 'notes.txt'"),
    "journalctl": .init("systemd のサービスが一時間前に落ちました。現在は再起動済みですが原因が知りたい。", "過去の記録を確認する操作は？", ["journalctl", "systemctl status example.service", "systemctl restart example.service"], 0, ["正解。記録されたイベントの時系列を調査できます。", "status は現在の状態と直近のログを確認できますが、過去の詳しい履歴にはジャーナルが適しています。", "再起動は状態を変えます。まず過去の記録を失わず調べましょう。"], "journalctl は systemd のジャーナルを参照します。サービスの記録を読み取ることで、障害原因を調べる手掛かりが得られます。", "journalctl -n 20"),
    "id": .init("共有ディレクトリに入れない原因を調査しています。自分の所属グループが知りたい。", "現在ユーザーの ID と所属グループを見るには？", ["whoami", "id", "ls -ld ."], 1, ["whoami はユーザー名を表示します。所属グループ一覧は分かりません。", "正解。UID/GID と補助グループを確認できます。", "ls -ld は対象の所有者などを確認する方法です。自分がどのグループに属すかは別に調べます。"], "id はユーザー ID、グループ ID、所属グループを表示します。権限の問題を調べるときに役立ちます。", "id"),
    "ip": .init("Linux 端末の IP 設定が疑わしいので、機器に割り当てられたアドレスを確認したい。", "ローカルインターフェースとアドレスを見るには？", ["ping example.com", "ip route", "ip addr show"], 2, ["ping は宛先への疎通確認です。割り当てられた各アドレスは表示しません。", "ip route は経路表の確認に役立ちます。インターフェースのアドレス確認とは区別します。", "正解。アドレス設定を変更せず確認できます。"], "ip はネットワークインターフェースやアドレスなどの状態を調べられます。設定変更の前に現状を観察します。", "ip addr show"),
    "ping": .init("Web サイトが開けず、ping にも応答がありません。", "この結果だけで何が言えますか？", ["ICMP 応答が得られなかった", "Web サービスが停止している", "宛先ホストは存在しない"], 0, ["正解。通信経路、応答制限、宛先の状態など複数の可能性が残ります。", "HTTP と ICMP は別の仕組みです。HTTP は動いている可能性があります。", "ホストがあっても ICMP に応答しない構成はあります。存在しないとは断定できません。"], "ping は ICMP 応答を用いて疎通を調べる一手段です。応答がない場合、通信経路やファイアウォール等も原因になり得ます。", "ping -c 3 example.com", "教材では通信を実行しません。"),
    "apt": .init("Debian 系の検証環境で jq を探しています。まだ導入はしません。", "利用可能なパッケージを調べるには？", ["apt install jq", "apt search jq", "apt remove jq"], 1, ["install はシステムへの導入を始める操作です。まだ確認段階です。", "正解。パッケージ情報を検索してから導入の判断ができます。", "remove は既存パッケージを削除する操作です。検索とは異なります。"], "apt は Debian 系でパッケージの検索・管理を行います。利用する OS と実行する操作を確認してから導入します。", "apt search jq"),
    "traceroute": .init("遠隔サイトへの通信が不安定です。途中の経路の目安を調べたい。", "経由するホップの応答を観察するには？", ["ping example.com", "traceroute example.com", "ip addr show"], 1, ["ping は宛先の応答を確認する方法で、途中の各ホップは通常示しません。", "正解。経路上のホップの応答を観察できます。", "ip addr show は自端末のアドレスを表示します。遠隔までの経路は分かりません。"], "traceroute は通信経路上の応答を観察するツールです。応答しないホップがあっても、必ずしも通信断とは限りません。", "traceroute example.com", "この教材では通信を実行しません。環境によっては別途インストールが必要です。"),
    "netstat": .init("サーバーでポートが待ち受けているか、ネットワークソケットを調べたい。", "従来の Linux ツールで現在のソケット情報を見るには？", ["netstat -an", "ip addr show", "traceroute example.com"], 0, ["正解。数値形式で接続や待ち受けなどを調べられます。", "ip addr show はアドレス情報です。アプリの待ち受けポートは別の情報です。", "traceroute は遠隔への経路を観察します。ローカルのソケット一覧ではありません。"], "netstat は接続状況などを確認する従来のツールです。新しい Linux では ss が代替として使われることもあります。", "netstat -an"),
    "useradd": .init("許可された検証端末で新しい利用者を作り、各利用者のアクセスを分けたい。", "新規ユーザーを作る種類の操作は？", ["passwd", "usermod", "useradd"], 2, ["passwd は既存アカウントの認証用パスワードを扱います。アカウント作成はしません。", "usermod は既存アカウントを変更します。新規作成ではありません。", "正解。アカウント作成と必要な初期設定は管理者の許可のもとで行います。"], "useradd はユーザーアカウントを作成する管理操作です。ホームディレクトリの作成などは設定・オプションに依存します。", "id", "例は確認だけです。実端末のユーザー追加は管理者の許可を得て行います。"),
    "usermod": .init("既存の利用者を必要な共有グループへ追加する予定です。現在の所属も維持します。", "変更の前に確認しておきたいのは？", ["現在の所属グループと必要なアクセス", "共有ファイルの所有者だけ", "利用者のパスワード"], 0, ["正解。現在の所属と追加先を整理し、既存の権限を失わないようにします。", "所有者情報だけではユーザーの補助グループや追加先が分かりません。", "グループ管理に本人の秘密を聞く必要はありません。"], "usermod は既存ユーザーの属性を変更します。追加するグループや変更対象を確認し、既存の必要な権限を失わせないようにします。", "id", "管理操作です。教材の模擬出力以外では、この例を変更コマンドとして実行しません。"),
    "passwd": .init("利用者自身が認証用パスワードを変更します。", "秘密を安全に扱うにはどの方法が適切ですか？", ["新しいパスワードをコマンド履歴に残す", "passwd の対話入力で本人が入力する", "チャットでパスワードを送って代理入力を頼む"], 1, ["履歴を読める人やバックアップなどに漏れるおそれがあります。", "正解。対話入力を使い、秘密をログや会話に残さないようにします。", "秘密をチャットに送ると意図しない記録や共有が生じます。本人が安全な入力欄で操作しましょう。"], "passwd はユーザーのパスワードを変更するためのコマンドです。秘密は端末の入力欄に入れ、会話やログに記録しないようにします。", "passwd", "この教材は実際のアカウントの変更やパスワード入力を行いません。"),
    "systemctl": .init("サービスが現在稼働しているか知りたい。設定や動作は変えません。", "どのサブコマンドが目的に合いますか？", ["restart", "enable", "status"], 2, ["restart は実行中のサービスを止めて起動し直す変更操作です。", "enable は主に起動時の自動起動設定を行います。現在の稼働確認とは異なります。", "正解。status は現在のユニット状態などを調べる操作です。"], "systemctl は systemd のユニットを管理します。status は状態を確認する操作で、再起動や起動時の設定変更とは別です。", "systemctl status example.service", "架空のサービス名です。実際のサービスの変更は管理権限と影響の確認後に行います。")
]

private let conceptTeachingNotes: [String: CommandTeachingNote] = [
    "カーネル・ディストリビューション・GNU": .init("Ubuntu と Debian は同じ Linux なのに、付属ツールや導入方法が異なります。", "CPU・メモリ・機器を直接管理する中核は？", ["カーネル", "ディストリビューション", "シェル"], 0, ["正解。OS の中核として機器や資源を管理します。", "ディストリビューションはカーネルやツールなどを組み合わせた配布形態です。", "シェルは入力を解釈するプログラムで、機器やメモリを直接管理する中核ではありません。"], "カーネルはCPU・メモリ・機器などを管理します。ディストリビューションはカーネルやツールを組み合わせて、使いやすいOS環境として提供します。", "uname -s"),
    "シェルの種類とコマンド実行の仕組み": .init("ターミナルで echo hello と入力し、hello と表示されました。", "入力を解釈して実行を制御するのは？", ["ターミナル", "シェル", "カーネルだけ"], 1, ["ターミナルは入出力の窓口です。入力されたコマンドの解釈は主にシェルが行います。", "正解。入力を解析し、組み込みコマンドの実行やプログラムの起動を行います。", "カーネルはその実行を支えますが、シェルの文法を直接解釈するわけではありません。"], "シェルが入力を解釈し、必要に応じてプログラムを起動します。ターミナルは文字の入出力を扱う窓口です。", "echo hello"),
    "Linuxファイルシステム階層（FHS）": .init("個人のメモを保存したい。システム設定と一時ファイルとは分けて管理します。", "通常、長期間保存する個人ファイルの場所は？", ["/etc", "/tmp", "自分のホームディレクトリ"], 2, ["/etc は多くのシステム設定に使われます。個人ファイル用ではありません。", "/tmp は一時ファイル用で、システムにより削除され得ます。長期保存向きではありません。", "正解。ホームに個人の資料を整理できます。"], "ホームはユーザー自身の資料、/etc は多くのシステム設定に使われます。役割を意識して場所を選ぶと、他の利用者やシステムへの影響を減らせます。", "pwd"),
    "ユーザーとグループの概念": .init("同じ端末を使うチームで、特定のメンバーにだけ資料の読み書きを許可します。", "誰が操作したか識別しつつ、共有設定を管理するには？", ["個別アカウントと専用グループ", "全メンバーに管理者権限", "全員で一つの共有アカウント"], 0, ["正解。個別の利用者を識別し、グループ単位で共有権限を設定できます。", "管理者権限は範囲が広すぎます。資料だけの権限で足ります。", "共有アカウントでは個人の識別や個別のアクセス停止が難しくなります。"], "ユーザーごとの識別とグループによる権限の割り当てを使うと、必要な人にだけアクセスを許可できます。", "id"),
    "パッケージ管理コマンド入門": .init("Debian 系の端末にツールを入れ、依存ライブラリや更新も管理したい。", "一般的に保守しやすい導入方法は？", ["実行ファイルだけ手動コピー", "公式のパッケージ管理システム", "ソースを毎回手動ビルド"], 1, ["コピーだけでは依存関係や更新情報がパッケージ管理に登録されません。", "正解。配布元、依存関係、導入・更新の記録をまとめて扱えます。", "手動ビルドが必要な場合もありますが、更新や依存関係を個別に管理する負担が増えます。"], "パッケージ管理では依存関係や導入・更新の記録を扱います。環境に合う公式の仕組みを確認することが保守につながります。", "apt search jq"),
    "systemd とサービスの基本": .init("Web サービスの動作確認を依頼されました。ユーザーへの影響をまだ評価していません。", "まず状態を変えずに確認するには？", ["restart", "enable", "status"], 2, ["restart はサービスを中断する可能性があります。確認だけなら不要です。", "enable は起動時の設定変更です。今動いているかの確認ではありません。", "正解。サービスの現在の状態を読み取ってから次の調査を決めます。"], "サービス管理では稼働状況の確認と設定変更を区別します。先に状態やログを読むと、問題を切り分けやすくなります。", "systemctl status example.service", "架空のサービス名を示しています。"),
    "ネットワークの基本概念": .init("自分の端末だけ通信できません。隣の端末は同じサービスに接続できています。", "最初に調べる範囲として適切なのは？", ["自端末のアドレスと経路・疎通状態", "遠隔サーバーの設定だけ", "Web サービスの再起動"], 0, ["正解。ほかの端末がつながる状況を手掛かりに自端末側から切り分けます。", "遠隔側の要因もあり得ますが、自端末固有の問題をまず確認するほうが効率的です。", "再起動は他の利用者にも影響します。原因を特定する前に変更しないようにしましょう。"], "ネットワークの問題は端末の設定、通信経路、接続先などのどこでも起こり得ます。原因を決めつけず状態を順に確認します。", "ip addr show"),
    "ディスクとログ管理の基礎": .init("保存に失敗し、空き容量不足が疑われます。どこを片付けるべきかまだ分かりません。", "調査の順番として適切なのは？", ["du で一部を調べて直ちに削除", "df で空き容量、du で使用量の大きい場所", "ls で名前の長いファイルを探す"], 1, ["du は使用量を調べますが、どのファイルシステムが満杯か先に確認しましょう。削除は対象の確認後です。", "正解。全体の状況から原因となる場所へ順に絞り込めます。", "名前の長さは容量と関係ありません。サイズや使用量を基に判断しましょう。"], "df と du は、全体の空き容量と個々の使用量を別々に調べます。原因を見つけてから安全な整理を選びます。", "df -h"),
    "ログ管理とシステムログ": .init("今朝失敗した処理の原因を調べています。現在は動いており再現できません。", "過去の出来事を確認するには？", ["現在のプロセス一覧だけ", "ディスクの使用量一覧だけ", "発生時刻のログと周辺の記録"], 2, ["実行中プロセスの一覧だけでは過去の失敗を説明できません。", "容量不足の疑いには役立ちますが、失敗時の具体的な記録が必要です。", "正解。エラーの前後を時系列で読むことで原因の候補を絞れます。"], "ログには動作やエラーの手掛かりがあります。条件を絞って時系列を確認し、再現したり原因を推定したりするために使います。", "journalctl -n 20"),
    "プロセス管理の基礎": .init("あるアプリが応答しません。同じアプリ名の別作業も進行中です。", "停止を検討する前に何を確認しますか？", ["応答しない処理の PID と状態", "プロセス名だけ", "すべての処理を停止"], 0, ["正解。対象を識別し、停止がほかの作業に与える影響を調べます。", "名前だけでは同名プロセスを取り違える可能性があります。", "無関係な作業まで中断してしまいます。必要な対象だけを選びましょう。"], "プロセスは実行中のプログラムの単位です。対象をPIDなどで特定し、その状態と他の処理への影響を確認します。", "ps")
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

        func append(situation: String, prompt: String, choices: [String] = [], correct: Int? = nil, feedback: [String] = [],
                    explanation: String, example: String? = nil, caution: String? = nil, workedExample: TeachingWorkedExample? = nil) {
            result.append(.init(id: result.count, situation: situation, prompt: prompt, choices: choices,
                                correctChoice: correct, choiceFeedback: feedback, explanation: explanation, example: example, caution: caution, workedExample: workedExample))
        }
        func addCommand(_ command: String) {
            let key = commandKey(command)
            guard !key.isEmpty, !commands.contains(key), let note = commandTeachingNotes[key] else { return }
            commands.insert(key)
            append(situation: note.situation, prompt: note.question, choices: note.choices,
                   correct: note.correct, feedback: note.feedback, explanation: note.why, example: note.example, caution: note.caution,
                   workedExample: TeachingCurriculum.workedExample(for: key))
        }

        switch lesson.content {
        case .concept(let concept):
            if let note = conceptTeachingNotes[lesson.title] {
                append(situation: note.situation, prompt: note.question, choices: note.choices,
                       correct: note.correct, feedback: note.feedback, explanation: note.why, example: note.example, caution: note.caution,
                       workedExample: TeachingCurriculum.conceptWorkedExample(for: lesson.title))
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
            if let practice = quest.typedPractice {
                append(situation: "ガイドの例とは別の対象を使って、次は自分で試します。",
                       prompt: practice.reflectionPrompt,
                       explanation: practice.reflectionExplanation,
                       caution: "次は完全なコマンドを自分で入力します。実際のファイルには触れない模擬練習です。",
                       workedExample: TeachingCurriculum.practiceWorkedExample(for: practice))
            } else {
                append(situation: quest.scenario, prompt: quest.prompt,
                       explanation: TeachingCurriculum.workedExample(for: commandKey(quest.answer))?.interpretation ?? quest.hint,
                       caution: "次の実践では、引数を含む完全なコマンドを選び、模擬出力から結果を確かめます。",
                       workedExample: TeachingCurriculum.workedExample(for: commandKey(quest.answer)))
            }
        case .scenario(let scenario):
            if let firstPractice = scenario.steps.first?.typedPractice, firstPractice is LogInspectionPractice {
                append(situation: scenario.setup,
                       prompt: "ログ全体の行数と、エラー行だけの件数は同じでしょうか？ 全文を読む・絞り込む・数える操作をどんな順番でつなげますか？",
                       explanation: "パイプ | は直前の出力を次の入力に渡します。全文を読み、必要な行へ絞り、それを数える順でつなげれば目的の件数を求められます。元のログは変更しません。",
                       workedExample: TeachingCurriculum.scenarioOverview(for: lesson))
            } else {
                append(situation: scenario.setup, prompt: "ゴールは「\(scenario.goal)」。いきなり操作せず、確認と変更をどんな順番で進めるか考えましょう。",
                       explanation: TeachingCurriculum.scenarioOverview(for: lesson)?.interpretation ?? scenario.goal,
                       workedExample: TeachingCurriculum.scenarioOverview(for: lesson))
            }
            for step in scenario.steps {
                let count = result.count
                if step.typedPractice != nil {
                    for segment in step.answer.split(separator: "|") {
                        addCommand(String(segment))
                    }
                } else {
                    addCommand(step.answer)
                }
                if result.count == count && commandTeachingNotes[commandKey(step.answer)] == nil {
                    let worked = step.typedPractice.flatMap { TeachingCurriculum.practiceWorkedExample(for: $0) }
                        ?? TeachingCurriculum.workedExample(for: commandKey(step.answer))
                        ?? TeachingCurriculum.scenarioOverview(for: lesson)
                    append(situation: step.prompt, prompt: "この手順で確認したい情報・変更したい対象は何でしょう？",
                           explanation: worked?.explanation ?? step.hint,
                           workedExample: worked)
                }
            }
        case .quiz(let quiz):
            append(situation: "これまでの「\(lesson.title)」を振り返りましょう。全\(quiz.questions.count)問で理解を確認します。",
                   prompt: "各コマンドについて、何を調べるためのものか、何が変わるか、何が変わらないかを思い出してください。",
                   explanation: QuizFoundation.material(for: lesson) ?? "選択肢の動作と目的が一致するかを確認します。")
        }
        if result.isEmpty {
            append(situation: lesson.title, prompt: "このテーマについて知っていることを一つ思い出しましょう。",
                   explanation: "このレッスンには詳しい教材がまだありません。コースの他の教材から学ぶこともできます。")
        }
        return result
    }
}

// MARK: - Teaching UI

/// The guide is an illustrated lesson followed by independent application.
/// Existing progress is still the source of truth; reading a worked example
/// does not earn XP or silently complete a question.
struct LessonLearningTabView: View {
    let lesson: Lesson
    let course: Course
    @Binding var progress: LessonDialogueProgress
    var pinsPrimaryAction = false
    var referenceOnly = false
    let onContinue: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var turns: [LessonDialogueTurn] { LessonDialogue.turns(for: lesson) }
    private var isConcept: Bool {
        if case .concept = lesson.content { return true }
        return false
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            if referenceOnly {
                Text("操作中も例と理由を確認できます。練習の入力や結果はそのまま残ります。")
                    .font(.subheadline)
                    .foregroundColor(ModernTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(turns) { turn in
                    teachingSection(turn)
                    Divider().overlay(ModernTheme.borderLight)
                }
            } else {
                lessonHeader
                if progress.finished {
                    completionSummary
                    if !pinsPrimaryAction && !isConcept {
                        primaryAction
                    }
                    Button("ガイドをもう一度読む") { progress = LessonDialogueProgress() }
                        .font(.subheadline.weight(.medium))
                        .foregroundColor(ModernTheme.primary)
                        .frame(minHeight: 44)
                } else {
                    let turn = turns[min(progress.index, turns.count - 1)]
                    // Teach the prerequisite before presenting a problem. The
                    // worked example uses a separate subject from the exercise.
                    teachingSection(turn)
                    exerciseSection(turn)

                    if progress.revealed {
                        reviewSection(turn)
                    }

                    if !pinsPrimaryAction {
                        primaryAction
                    }
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 16)
    }

    private var primaryAction: some View {
        LessonGuidePrimaryAction(lesson: lesson, course: course, progress: $progress, onContinue: onContinue)
    }

    private var lessonHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text("授業")
                        .font(.title2.weight(.bold))
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 8)
                    position
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("授業")
                        .font(.title2.weight(.bold))
                        .accessibilityAddTraits(.isHeader)
                    position
                }
            }
            .foregroundColor(ModernTheme.textPrimary)
            ProgressView(value: progress.finished ? Double(turns.count) : Double(progress.index),
                         total: Double(turns.count))
                .tint(ModernTheme.primary)
                .accessibilityLabel("ガイドレッスンの進捗")
            Text("解説と例 → 自分で判断 → 理由を確認")
                .font(.subheadline)
                .foregroundColor(ModernTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var position: some View {
        Text(progress.finished ? "ガイド完了" : "\(min(progress.index + 1, turns.count)) / \(turns.count)")
            .font(.subheadline.monospacedDigit().weight(.semibold))
            .foregroundColor(ModernTheme.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func teachingSection(_ turn: LessonDialogueTurn) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            phaseHeading("01", title: "講師の解説", symbol: "book.closed")
            if let worked = turn.workedExample {
                Text(worked.explanation)
                    .font(.body)
                    .lineSpacing(5)
                    .foregroundColor(ModernTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("guide-teaching-text")
                workedExample(worked)
                Text(worked.interpretation)
                    .font(.body)
                    .lineSpacing(5)
                    .foregroundColor(ModernTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("guide-example-interpretation")
                if let caution = worked.caution ?? turn.caution {
                    cautionNote(caution)
                }
            } else {
                // Legacy concept sections already have substantive teaching
                // material. Never hide it behind a guess-first button.
                Text(turn.explanation)
                    .font(.body)
                    .lineSpacing(5)
                    .foregroundColor(ModernTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("guide-teaching-text")
                if let example = turn.example {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("操作例（実行はしません）")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(ModernTheme.terminalSecondary)
                        Text(verbatim: example)
                            .font(.system(.body, design: .monospaced))
                            .foregroundColor(ModernTheme.terminalMint)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("guide-example-command")
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(ModernTheme.terminalInk, in: RoundedRectangle(cornerRadius: 14))
                }
                if let caution = turn.caution {
                    cautionNote(caution)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .id("guide-teaching-anchor")
    }

    private func workedExample(_ example: TeachingWorkedExample) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "terminal")
                    .accessibilityHidden(true)
                Text("一緒に例を見る")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
            }
            .foregroundColor(ModernTheme.terminalMint)
            Text("教材の例です。実際の端末は操作しません。")
                .font(.caption)
                .foregroundColor(ModernTheme.terminalSecondary)
                .fixedSize(horizontal: false, vertical: true)

            exampleStage("操作前", detail: example.before, identifier: "guide-example-before", accent: ModernTheme.terminalSecondary)
            Image(systemName: "arrow.down")
                .foregroundColor(ModernTheme.terminalMint)
                .accessibilityHidden(true)
            exampleStage("使うコマンド", detail: example.command, identifier: "guide-example-command", accent: ModernTheme.terminalMint)
            Image(systemName: "arrow.down")
                .foregroundColor(ModernTheme.terminalMint)
                .accessibilityHidden(true)
            exampleStage("操作後・確認できる結果", detail: example.after, identifier: "guide-example-after", accent: .white)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ModernTheme.terminalInk, in: RoundedRectangle(cornerRadius: 14))
    }

    private func exampleStage(_ title: String, detail: String, identifier: String, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundColor(ModernTheme.terminalSecondary)
                .accessibilityAddTraits(.isHeader)
            Text(verbatim: detail)
                .font(.system(.body, design: .monospaced))
                .foregroundColor(accent)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier(identifier)
        }
    }

    private func cautionNote(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Label("操作前に確認", systemImage: "exclamationmark.shield")
                .font(.subheadline.weight(.semibold))
                .foregroundColor(ModernTheme.warning)
                .accessibilityAddTraits(.isHeader)
            Text(text)
                .font(.subheadline)
                .foregroundColor(ModernTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.leading, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .leading) {
            Rectangle().fill(ModernTheme.warning).frame(width: 3)
        }
    }

    private func exerciseSection(_ turn: LessonDialogueTurn) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Divider().overlay(ModernTheme.borderLight)
            phaseHeading("02", title: "あなたの番", symbol: "person.crop.circle")
            // The new situation must be distinct from the worked example.
            VStack(alignment: .leading, spacing: 9) {
                Text("こんな場面では？")
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(ModernTheme.textSecondary)
                Text(turn.situation)
                    .font(.body)
                    .foregroundColor(ModernTheme.textPrimary)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
                Text(turn.prompt)
                    .font(.title3.weight(.semibold))
                    .foregroundColor(ModernTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("guide-question-text")
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(ModernTheme.primarySoft, in: RoundedRectangle(cornerRadius: 14))
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("guide-conversation-prompt")

            if turn.choices.isEmpty {
                Text("ここまでの例を手がかりに、自分の言葉で説明してみましょう。")
                    .font(.subheadline)
                    .foregroundColor(ModernTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text("目的に合うものを一つ選んでください。")
                    .font(.subheadline)
                    .foregroundColor(ModernTheme.textSecondary)
                ForEach(turn.choices.indices, id: \.self) { index in
                    choiceRow(turn.choices[index], index: index, correct: turn.correctChoice)
                        .id(index == 0 ? "guide-first-choice-anchor" : "guide-choice-anchor-\(index)")
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func reviewSection(_ turn: LessonDialogueTurn) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Divider().overlay(ModernTheme.borderLight)
            phaseHeading("03", title: "答え合わせと要点", symbol: "checkmark.seal")
            if let correct = turn.correctChoice,
               let selected = progress.selectedChoice,
               let feedback = turn.feedback(for: selected) {
                let isCorrect = selected == correct
                VStack(alignment: .leading, spacing: 8) {
                    Label(isCorrect ? "目的に合っています" : "選んだ操作を見直そう",
                          systemImage: isCorrect ? "checkmark.circle.fill" : "arrow.left.arrow.right")
                        .font(.headline)
                        .foregroundColor(isCorrect ? ModernTheme.success : ModernTheme.warning)
                    Text(feedback)
                        .font(.body)
                        .foregroundColor(ModernTheme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("guide-feedback-text")
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(isCorrect ? ModernTheme.successSoft : ModernTheme.bgCard, in: RoundedRectangle(cornerRadius: 12))
                .id("guide-feedback-anchor")

                // Compare every alternative without making the learner hunt
                // through another disclosure to find why it is unsuitable.
                VStack(alignment: .leading, spacing: 10) {
                    Text("選択肢を比べる")
                        .font(.headline)
                        .foregroundColor(ModernTheme.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    ForEach(turn.choices.indices.filter { $0 != selected }, id: \.self) { index in
                        if let comparison = turn.feedback(for: index) {
                            VStack(alignment: .leading, spacing: 5) {
                                Label(turn.choices[index], systemImage: index == correct ? "checkmark.circle" : "minus.circle")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundColor(index == correct ? ModernTheme.success : ModernTheme.textPrimary)
                                    .fixedSize(horizontal: false, vertical: true)
                                Text(comparison)
                                    .font(.subheadline)
                                    .foregroundColor(ModernTheme.textSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(.vertical, 5)
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("覚えておく理由")
                    .font(.headline)
                    .foregroundColor(ModernTheme.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text(turn.explanation)
                    .font(.body)
                    .lineSpacing(4)
                    .foregroundColor(ModernTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .id("guide-explanation-anchor")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var completionSummary: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("授業を読み終えました", systemImage: "checkmark.seal.fill")
                .font(.title3.weight(.bold))
                .foregroundColor(ModernTheme.primary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(isConcept ? "例と解説を振り返り、必要なときにもう一度読めます。"
                           : "次は自分で操作します。例と異なる対象でも、目的・対象・結果を確認しましょう。")
                .font(.body)
                .foregroundColor(ModernTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            if !isConcept {
                Label("教材内の模擬実行です。実ファイルは操作しません。", systemImage: "shield")
                    .font(.subheadline)
                    .foregroundColor(ModernTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ModernTheme.bgCard, in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(ModernTheme.border))
    }

    private func phaseHeading(_ number: String, title: String, symbol: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            if !dynamicTypeSize.isAccessibilitySize {
                Text(number)
                    .font(.system(.subheadline, design: .monospaced).weight(.bold))
                    .foregroundColor(ModernTheme.primary)
                    .accessibilityHidden(true)
                Image(systemName: symbol)
                    .font(.subheadline)
                    .foregroundColor(ModernTheme.primary)
                    .accessibilityHidden(true)
            }
            Text(title)
                .font(.title3.weight(.bold))
                .foregroundColor(ModernTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
        }
    }

    @ViewBuilder
    private func choiceRow(_ title: String, index: Int, correct: Int?) -> some View {
        let selected = progress.selectedChoice == index
        let isCorrect = progress.revealed && correct == index
        let isIncorrect = progress.revealed && selected && correct != index
        let color = isCorrect ? ModernTheme.success : isIncorrect ? ModernTheme.danger : ModernTheme.primary
        let fill = isCorrect ? ModernTheme.successSoft : isIncorrect ? ModernTheme.dangerSoft :
            selected ? ModernTheme.primarySoft : ModernTheme.bgCard
        let border = selected || isCorrect || isIncorrect ? color : ModernTheme.border
        let row = HStack(alignment: .center, spacing: 10) {
            Image(systemName: isCorrect ? "checkmark.circle.fill" : isIncorrect ? "xmark.circle.fill" : selected ? "largecircle.fill.circle" : "circle")
                .foregroundColor(color)
                .accessibilityHidden(true)
            Text(title)
                .font(.body.weight(selected ? .semibold : .regular))
                .foregroundColor(ModernTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(minHeight: 48)
        .background(fill, in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(border, lineWidth: selected ? 1.5 : 1))
        .contentShape(Rectangle())

        if progress.revealed {
            row
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(title)
                .accessibilityValue(isCorrect ? "正しい選択肢" : isIncorrect ? "選んだ選択肢、今回は不正解" : "ほかの選択肢")
        } else {
            Button {
                guard !progress.revealed else { return }
                progress.selectedChoice = index
            } label: { row }
            .buttonStyle(.plain)
            .accessibilityIdentifier("guide-choice-\(index)")
            .accessibilityAddTraits(selected ? .isSelected : [])
            .accessibilityValue(selected ? "選択中" : "未選択")
        }
    }
}

/// Shared guide state machine, retaining stable identifiers for all actions.
struct LessonGuidePrimaryAction: View {
    let lesson: Lesson
    let course: Course
    @Binding var progress: LessonDialogueProgress
    let onContinue: () -> Void

    private var turns: [LessonDialogueTurn] { LessonDialogue.turns(for: lesson) }

    var body: some View {
        if progress.finished {
            if case .concept = lesson.content {
                EmptyView()
            } else {
                action("実践へ進む", icon: "terminal", identifier: "実践へ進む", action: onContinue)
            }
        } else {
            let turn = turns[min(progress.index, turns.count - 1)]
            if progress.revealed {
                let last = progress.index + 1 == turns.count
                action(last ? "ガイドを終える" : "次のテーマへ",
                       icon: "arrow.right", identifier: last ? "ガイドを終える" : "次の会話へ") {
                    progress.advance(count: turns.count)
                }
            } else {
                let needsChoice = !turn.choices.isEmpty && progress.selectedChoice == nil
                action(turn.choices.isEmpty ? "学んだことを振り返る" : "理由を確認する",
                       icon: "lightbulb", identifier: turn.choices.isEmpty ? "考えたので解説を見る" : "理由を確認する",
                       disabled: needsChoice) {
                    progress.reveal(turn: turn)
                }
            }
        }
    }

    private func action(_ title: String, icon: String, identifier: String, disabled: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Text(title)
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Image(systemName: disabled ? "lock.fill" : icon)
                    .accessibilityHidden(true)
            }
            .padding(14)
            .frame(minHeight: 50)
            .foregroundColor(disabled ? ModernTheme.textSecondary : ModernTheme.onAccent)
            .background(disabled ? ModernTheme.bgCard : ModernTheme.primary, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(disabled ? ModernTheme.border : ModernTheme.primary, lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(disabled)
        .accessibilityIdentifier("guide-action-\(identifier)")
    }
}
