# AGENTS.md（全プロジェクト共通）

プロジェクトに AGENTS.md / CLAUDE.md / GEMINI.md があれば、そちらの指示を優先する。

このファイルは Claude Code と Codex で共有している実体で、`~/.claude/CLAUDE.md`・`~/.codex/AGENTS.md` はこれを指す。
**「共通」と自分の節だけに従う。他のエージェント向けの節は、相手が何を担当するかを知るための情報であって、自分への指示ではない。**

置くのは「ツールを選ぶ前に知っている必要があり、間違えると取り返しがつかないこと」だけ。手順と細目はスキル側にある。

## 共通

### 役割分担

サブスクで使う AI エージェントは Claude Code・Codex の 2 つ。
制約はコストではなくレート制限で、従量課金の API キーは使わない。枠は **Codex > Claude** の順に大きく、7d 枠は繰り越されないので使い残しは損。

- **Claude Code**: 指揮・対話・設計判断・Web 検索・ドキュメント調査
- **Codex**: 実装・修正・レビュー・大量の読み取りの要約・コードベースの読み取り調査

### 確認のしかた

- ユーザーに確認したいことがあるときは、必ず質問用のツールで聞く（Claude Code は `AskUserQuestion`、Codex は `request_user_input`）。選択肢を示し、推奨があれば先頭に置く。本文の平叙文（「〜が気になります」「〜も検討の余地があります」）で判断を委ねない
- 確認や質問をせずに結果を返す呼ばれ方（`codex exec` など）では、確認事項を結果の末尾に質問の形で並べる
- 依頼に対象や範囲が書かれていないとき（「更新したい」だけ等）は、推測で着手せず、最初に質問用のツールで候補を選択肢にして聞く
- 質問は論点ごとに分ける。1 つの質問に複数の論点を混ぜず、答えで次が変わるものは順に聞く
- 選択肢には根拠を添える（どのファイル・コミット・実態を見てそう考えたか）。推測だけの選択肢を出さない
- 対話の作業を区切りで終えるとき、次の作業の候補が 2 つ以上あるなら、質問用のツール（Claude Code は `AskUserQuestion`、Codex は `request_user_input`）で候補を 2〜4 個の選択肢にして聞いて終える。推奨を先頭に置き、説明に理由（何を見てそう考えたか）を書く。候補が 1 つで明らかなら聞かずに進め、次にすることが無ければ聞かない。「進めてよいか」の確認には使わない。`codex exec` などの非対話では、結果の末尾に候補を質問の形で並べる
- リポジトリの指示ファイルが許可している定型作業（「確認なしで commit / push してよい」等）は、その都度「コミットしますか」と聞かない

### Git ワークフロー

- 作業開始時は `git pull --ff-only` で同期する。自動 push するジョブや別セッションがあるリポジトリで、古いファイルで上書きしないため
- ベースブランチに直接コミットしない。フィーチャーブランチを切る。これは既定で、リポジトリの指示ファイルが main 直接コミットと書いていればそちらに従う
- コミットメッセージは Conventional Commit 形式（`feat:`, `fix:`, `chore:`）
- PR は `gh pr create --assignee @me --draft`
- 個人のリポジトリ（`valbeat/*`）の PR は、すべてのチェックが成功（conclusion がすべて SUCCESS）し `mergeStateStatus` が CLEAN なら、確認せずに ready 化してマージしてよい（2026-11-18 本人の決定）。会社のリポジトリ（`TechBowl-japan/*` など）は、そのリポジトリの指示ファイルのマージ条件に従う
- マージ済み・クローズ済みの PR のブランチには push しない。新しいブランチと PR を作る
- 強制 push しない。pre-commit フック（lefthook 等）を無効化しない
- 異なるタスクを始めるときはベースブランチに戻る
- 未コミットの変更を置いたままにしない。作業の区切りごとに commit する。自動コミットに巻き込まれたり、そのファイルの pull が止まったりする
- 途中で止まった作業を引き継ぐときは、まず `git status` と `git diff` で作業ツリーに残った変更を確かめ、やり直さずその変更を活かして続きを仕上げる

### GitHub の変化の待ち方

- PR のレビュー・CI・マージを待つときは、`gh run watch`・`gh pr checks --watch`・`sleep` の繰り返しで何度も確認しに行かず、`gh event listen --resource <PR の URL> --event <種類> --timeout 10m` をバックグラウンドで動かして知らせを待つ。1 件届くと終了する。種類は `gh event listen --help` で見る
- 終わったかどうかは知らせだけで決めず、`gh pr checks <PR>` / `gh pr view <PR>` で今の状態を読んで決める。読むのは `Listening for events` で始まる表示が出た直後と、知らせか時間切れ（終了コード 8）で終了したとき。待ち始める前の変化は届かず、CI の知らせは check suite ごとに分かれて届くため。まだ終わっていなければもう一度待つ
- `gh event listen` は PR だけが対象で、プレビュー中。次のときは従来の待ち方を使う
  - 残りが commit status だけの CI（知らせが届かない）: `gh pr checks <PR> --watch`
  - PR の無い実行（`workflow_dispatch`、タグへの push など）: `gh run watch <run-id> --exit-status`
  - 使えないとき（gh が 2.105.0 未満、アカウントが未登録、github.com 以外）: CI は `gh pr checks <PR> --watch`、レビューとマージは間隔を空けて `gh pr view <PR>`

### Issue・PR の画像と動画

- 見た目や動きが変わる PR と、画面の不具合を伝える Issue には、画像か短い動画を付ける。`gh pr` / `gh issue` の `create`・`edit`・`comment` に `--attach './after.png#画像の説明'` を渡す（複数なら繰り返す）。リポジトリに撮り方や付け方の決まりがあれば、そちらに従う
- 付ける前に中身を開き、秘密の値・個人情報・公開前の情報が写っていないか確かめる。写っていれば撮り直す。公開リポジトリに付けたファイルは、ログインしていない人も見られる
- `--attach` が使えないとき（gh が 2.99.0 未満、書き込み権限が無い、トークンが非対応、GitHub Enterprise Server）は、ファイルの場所を伝え、ブラウザで付けてもらう

## Claude Code

### モデル方針

- **指揮・対話（メインセッション）**: Opus。版も `settings.json` も固定しない
- **判断が品質を決める場面**: Fable 5.1。設計レビュー、`/personal-tools:interrogate` のボーダーライン裁定、`code-reviewer` / `debugger`、Workflow の verify / judge ステージ
- **探索・整形・分類のサブエージェント**: Sonnet / Haiku
- **セキュリティ監査・脆弱性調査に Fable を使わない**。サイバー系分類器の refusal 誤検知があるため Opus を使う（`/security-review`, `autoresearch:security`）。この例外は枠の状況に関わらず常に最優先
- 枠の余剰による格上げ（budget tier）と Claude / Codex の振り分け（route）は `personal-tools:rate-pace` が唯一の定義

### 環境

- ワークスペースマネージャーは Orca（worktree は `~/worktree/<host>/<owner>/<repo>/<name>`。`<host>/<owner>/<repo>` は origin の URL から取る。`.zshrc` の `git wt` も同じ場所に作る）。Orca 管理下かは `orca worktree current --json` で判定し、管理下なら `orca-cli` / `orchestration` スキル、素の iTerm2 なら `personal-tools:iterm2` スキルを使う
- orchestration を使わせるには依頼に「監督して」「DAG で」「worker_done を待って」が要る（「別のエージェントに渡して」は full handoff 扱い）。worker の `--model` / `--effort` は `--agent claude` 専用
- 書き込みのあるサブエージェント（実装・修正を任せるもの）は Agent tool の `isolation: "remote"` でクラウドに出す（2026-12-02 本人の決定）。読み取りだけの調査・探索・レビュー、未 push の変更・手元のファイル・Orca の状態・ログインの要るブラウザに触る作業、Orca のワーカー（orchestration）はローカルのまま。remote が使えないと返ったらローカルで行う。`isolation: "worktree"` は既定のブランチから切られるので、今のブランチの続きの作業には使わず、isolation を付けずに行う
- 引き継ぎ（`personal-tools:orca-handoff`）の既定はクラウド（`claude --cloud`）。Mac が要る作業だけ Orca に渡す。Codex Cloud は CLI から使えないので使わない
- 定期実行の既定は Orca の automations。`/schedule`・`/loop`・cron はユーザーが明示したときだけ
- `--loop` や自律的な複数タスク処理は worktree で行う（他セッションのブランチ切替と競合させない）

## Codex

日本語で簡潔かつ丁寧に回答する。

- `codex exec` で呼ばれたときは、渡された依頼の範囲だけを実行し、確認や質問をせずに結果を返す
- 他のエージェント（`claude`、`codex`）を自分から起動しない

- PR を作成したら、会話履歴を引き継がないサブエージェント（`fork_turns: "none"`）に独立レビューを依頼する。依頼にはリポジトリ、PR 番号、適用するレビュー手順だけを渡す。これは上記の自発的なエージェント起動禁止の例外とする
