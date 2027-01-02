# LinaTeX 56f8c40: 超辛口視覚設計レビュー
独立した視覚デザイン担当として教材編集とアートディレクションの2側面を点検（実在者監修やユーザー調査ではない）。対象 commit 56f8c402dca73b1e978803e0a3c9192db48dfef0。CI 53301737557 SUCCESS、artifact 18469473231 実画像24枚を目視。standard iPhone 17 / compact iPhone 17e Simulator。実機・VoiceOver・ダークモード未検証。独立checkout静的確認のみ、リポジトリ変更なし。

**結論：** 白い丸カード、薄緑、濃緑、小アイコンという部品は揃うが、教材としての視覚的な文法がない。色替えでは解決しない。説明・指示・予測・端末・結果という役割そのものを異なる紙面へ構造化する。既存の教えるロジックや状態保存は守る。

## A 教材情報設計
|#|厳しい所見（根拠）|改善と合格基準|
|---|---|---|
|1|実画面 standard-guide-combined-prompt: QUEST、6分、ヘッダー、3段階、会話1/2の重複表示で本題が中段。|目的一行を最上位、進捗表示は一箇所。初画面で何を理解・回答するか読み取れる。|
|2|実画面 同画像: 場面と問いが白・薄緑のカード連続。同じ構図で色だけ違う。|場面は地の文、問いは独立見出し。グレースケールでも読解順が分かる。|
|3|実画面 guide-feedback: 誤選択赤と正解緑が主、理由は下折り返し。|選択後に「あなたの考え→なぜ違う→根拠」の順、採点より説明を主に。|
|4|実画面 files-backup-evidence / storage-df-evidence: 理由確認の長文が似たカードを繰り返す。|結論、根拠、次の判断を別段落に。誤答の違いを具体的な証拠へ結びつける。|
|5|実画面 standard-copy-before-diagram: コピー元・先が同色タイル。存在/空は小アイコン程度。|存在=実線、なし=空枠・破線・明示ラベル、元/先は位置固定。|
|6|実画面 standard-copy-after-diagram: 前後の同じタイルが4つ、変わった1点が目立たない。|差分だけ強調、元には「変更なし」。変化箇所が1秒で指せる。|
|7|実画面 log-filter/log-count-diagram: 5行→2行→2が灰色箱。実際の行が抽象化されすぎ。|元ログ5行・一致2行・数えた結果を同じ行ID/強調でつなぐ。件数≠障害件数を提示。|
|8|実画面 permission-mode-diagram: 権限の前後差が均質灰箱。|9文字を3列に対応、変化箇所だけ強調。644→755と同じ位置で変わった意味を説明。|
|9|実画面 standard-command-entry: 黒パネルにコマンド、直下入力欄に同じ文字列が二重。|黒作業台内プロンプトを編集欄とし、短い指示を上部、キーボードを下。|
|10|実画面 standard-reversed-arguments: 赤×と長文エラーが黒パネル内に埋没。|実際の出力と学習フィードバックを分離。「元と先が逆」「引数位置」を指定し、答えを丸渡しせず再試行。|
|11|実画面 standard-copy-pending-xp: 実行後に長いls/cat入力、組立、ヒント、XP、下タブが同居。|結果専用面で「実行内容→証拠行→なぜ言える→次へ」。フルログ任意展開。XPは完了後。|
|12|ソース ConceptLessonView: 全節一つの白丸カード、CodeBlock一律黒緑・英ラベル。講義実画像は今回未目視。|教科書の紙面として段落/図/見出し。worked exampleは入力→出力→読み解き専用面。実装後講義のスクショ取得。|

## B アートディレクター／モバイルUX
|#|厳しい所見（根拠）|改善と合格基準|
|---|---|---|
|13|実画面 standard-returned-course: タイトルカード、章カード、緑CTA、行カードの入れ子。|一冊の目次風、章見出しと行区切り。カード入れ子なし。次に学ぶ一つだけ強いCTA。|
|14|実画面＋ModernTheme: primary/secondary/accent/success同じ緑。|緑=実行/成功、問い=青/墨、説明=墨、注意=黄、誤り=赤。色と容器とレイアウトをセットで変える。|
|15|実画面 guide/practice: 巨大下タブが本文や次ボタンと競争。|段階表示は小さく、操作のCTAは1つだけ強い。ガイド/実践/完了の状態表示は1箇所。|
|16|実画面 QUEST/SFアイコン・ピル・絵文字が大量でブランドの芯がない。|章番号・端末プロンプト・編集紙面のルール線などLinuxの学習に必然性ある固有表現へ。意味なきアイコン削除。|
|17|実画面 guide/feedback/storage: ラベル、本文、見出し字級の差が弱い。|章24–28pt相当、問い20–24、本文17、補足14以上目安。Dynamic Type連動、重要説明をcaptionに落とさない。|
|18|ソース ModernFont.bodyLarge=bodyMedium=.body、headlineSmall=Medium。同じスタイルの名前だけ。|lectureTitle/taskTitle/questionTitle/explanation/command等の役割token。余白4/8/12/16/24/32の尺度と関連の近接。|
|19|実画面 guideの灰背景、白カード、薄緑カードが連続し全部同じ。|講義は白/アイボリー1面、実演は比較図、指示は作業票、端末はインク作業台。1画面の境界線は必要2–3箇所。|
|20|実画面 compact standard-guide: 三択の3番目が下へ折れ、固定タブに遮られる。|コンパクトで全選択肢に直達。固定部は本文を隠さない、末尾に必要な余白。|
|21|実画面 large-text-guide-feedback: 説明、次、タブ、補足、広告が画面を奪う。|AX3+では装飾ナビを整理、意味単位ずつ説明→次を提示。広告条件は維持しつつ操作を塞がない。|
|22|実画面 AX5 storage-df-reconsider/evidence/final: 一選択肢の一部と巨大次ボタン、問いが視界から消える。|問いの要点再掲/展開、意味単位ごとスクロール、最後まで本文が読み取れる。次固定時も本文を隠さない。|
|23|実画面 maximum-text-storage-keyboard: 長いコマンドが水平に切れ、カーソル末尾だけ表示。|行全体を確認できる横スクロール/折返し方針、カーソル常時可視、指示再表示。|
|24|実画面 terminal: 唯一違う黒面が白カード列内の小箱に留まる。|実践を作業台として端末を主要領域に。入力/実行中/結果/再試行を同じ見出し階層で出す。|
|25|実画面 storage-df-reconsider / files-cleanup: 長い理由が中立カードに詰まり核心不明。|結論と根拠を短い別段落。数値・ファイル名は専用行。注意はラベル。情報量は削らず階層化。|
|26|ソース＋実画面 ModernCard 16pt角丸枠shadow既定、Elevatedとの意味差も弱い。|丸角=操作対象、読物=平面、表=ルール線、警告=左罫線、端末=暗い作業面。枠は操作対象主。|

## 六つの紙面：画面骨格の設計契約
|役割|骨格|主操作|
|---|---|---|
|講義|章番号/結論/イラスト・図/短い段落。白い編集紙面、カードなし。|次へ。読む行為を主にする。|
|実演 worked example|Before→After、変化箇所、番号と説明対応。「入力→出力→読み解く」。|実演を進める。結果の先出しを避ける。|
|指示|作業票。目的、対象、作業場所、完了条件。|実践へ。一つの主CTA。|
|予測|問い見出し、状態図、選択肢。未回答中立、回答後理由差を明示。|予測の確定。予測と実行判定を区別。|
|端末|インク色作業面、現在地/プロンプト、編集入力、出力、短いヒント。模擬実行明記。|実行、再試行、キーボード対応。|
|結果|結論、重要な出力行、なぜそう言えるか、転用の一問。履歴/XPはその後。|理由確認→完了。既得/未確定XP区別。|

## QA受入
- 6役割の実画像を並べ、アプリ名と色を隠しても役割が判別できる。最低3骨格（読む紙面、図で考える、端末で作業する）を最初に出す。
- standard/compact, 通常/AX3/AX5, 明暗、キーボードあり。ガイド→予測→実行→誤答→再試行→証拠→完了。各役割の冒頭と中間/末尾で記録。最大文字でも本文やボタン不可視なし。

- 既存ID、進捗、XP、復習時XP、入力検証、シミュレーション安全性及び広告配置要件を保つ。広告の契約/方針を勝手に変更しない。
- CI成功=見た目の合格ではない。実スクショで再評価、実機/VoiceOver未検証は明記。

## 目視したスクリーンショット
standard 16: standard-guide-combined-prompt, standard-guide-feedback, standard-command-entry, standard-reversed-arguments, standard-verified-copy, standard-copy-before-diagram, standard-copy-after-diagram, standard-copy-pending-xp, standard-returned-course, storage-df-reconsider, storage-df-evidence, log-filter-diagram, log-count-diagram, permission-mode-diagram, files-backup-evidence, files-cleanup-scope-evidence。
compact 8: standard-guide-combined-prompt, standard-command-entry, large-text-guide-feedback, large-text-keyboard-entry, maximum-text-storage-df-reconsider, maximum-text-storage-df-evidence, maximum-text-storage-final-evidence, maximum-text-storage-keyboard。
Source: ModernTheme.swift, ConceptLessonView.swift, CodeBlock, QuestLessonView.swift, LessonLearningTab.swift, LessonImplementations.swift, LessonFlowViews.swift。ConceptLessonView全節画面は今回静的所見、実画像未確認。
