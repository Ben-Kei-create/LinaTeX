# LinaTeX

Linuxコマンドを「どんなときに、なぜ使うか」から考え、模擬端末で学ぶSwiftUIアプリです。

## 開発

- Xcodeでリポジトリ直下の `LinaTeX.xcodeproj` を開きます。
- 既存プロジェクトのiOS Deployment Target（26.4）、Bundle ID、Google Mobile Ads依存関係を維持しています。
- シミュレータに表示される広告領域はプレビューのみ。本番用広告コードの動作確認は実機で行ってください。
- 共有スキームLinaTeXからProduct → Testを実行すると、教材・進捗・対話のテストを実行できます。
- GitHub ActionsのiOSビルド／テストが通過したことを確認してから、リリース作業へ進んでください。

今回の変更内容・旧版記録の互換性・確認手順は [対話型学習とデザインアップデート](docs/DIALOGUE_DESIGN_UPGRADE.md) に記載しています。
