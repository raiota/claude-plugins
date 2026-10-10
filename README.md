# claude-plugins

raiota の個人用 Claude Code プラグインのマーケットプレイス（名前は `raiota`）。

## 使い方

```sh
claude plugin marketplace add raiota/claude-plugins
claude plugin install voicevox@raiota
```

dotfiles では、settings の `extraKnownMarketplaces` と `enabledPlugins` で宣言している。宣言しておけば、Claude Code がセッション開始後にマーケットプレイスを取得し、未インストールのプラグインを入れる。

## プラグイン

| プラグイン | 中身 | 置き場所 |
| --- | --- | --- |
| `voicevox` | VOICEVOX で読み上げる MCP サーバー（[@t09tanaka/mcp-simple-voicevox](https://github.com/t09tanaka/mcp-simple-voicevox)、`speak` ツール） | このリポジトリの `plugins/voicevox` |
| `raiota-slides` | HTML でスライドを組むための個人用テンプレート | [raiota-slides-skill](https://github.com/raiota/raiota-slides-skill) の `plugins/raiota-slides` を参照 |

### voicevox

Node.js と Docker Desktop が必要。インストール時に Claude Code が `package-lock.json` のとおりに依存を入れる。

セッション開始時のフックが、VOICEVOX ENGINE（`127.0.0.1:50021`）が応答するか確認する。応答しなければ `voicevox-engine` コンテナを起動し、コンテナが無ければ作成する（初回はイメージの取得に時間がかかる）。エンジンのイメージは `plugins/voicevox/scripts/ensure-engine.sh` で、タグと digest の両方で固定している。

```
plugins/voicevox/
├── .claude-plugin/plugin.json   メタデータ（version は書かない。後述）
├── .mcp.json                    MCP サーバーの定義
├── package.json                 実行時依存（バージョン固定）
├── package-lock.json            依存の依存まで固定
├── hooks/hooks.json             SessionStart フック
└── scripts/ensure-engine.sh     VOICEVOX ENGINE の起動確認
```

## 更新の流れ

- `voicevox` には `version` を書いていない。コミットの SHA がバージョンになるので、main にマージすれば自動更新で各マシンに届く。
- `voicevox` の依存は、Dependabot が 3 日の cooldown（メジャー更新は 30 日）を置いてから PR にする。
- `raiota-slides` は、raiota-slides-skill 側の `plugin.json` の `version` を上げたときだけ届く。

## ローカルで試す

ローカルのクローンをマーケットプレイスとして追加すると（`/plugin marketplace add ./path`）、プラグインはその場で読み込まれ、依存はインストールされない。`plugins/voicevox` で `npm ci --ignore-scripts` を実行してから試す。
