# strata: den の機能を書く・足す人 (と AI) への指示

den の機能を書くときは、この文書の決まりと手順に従う。決まりは検査 (`nix flake check`) が守らせる。書く前に「den の文書」の節の文書を読む (記憶で書かない)。

## この repo

公開の機能の集まり。den の namespace `strata` に、機能 (aspect) と組 (機能を束ねる aspect) を置く。機械の名前・ユーザの名前・私的な値は置かない (公開の木)。
den 版は v0.20.0 に固定 (`flake.nix` の `den.url`)。動く tag を追わない。上げるのは別の作業。

## 置き場 (den/ は import-tree が読む)

| 置き場 | 中身 |
|---|---|
| `den/features/<名前>.nix` | 機能。1 ファイル 1 aspect (`strata.<名前>`) |
| `den/profiles/<名前>.nix` | 組。includes で機能を並べる aspect |
| `den/core.nix` | 仕組み (約束・ログインの項目) の aspect `strata.core` |
| `den/namespace.nix`・`den/example.nix` | namespace の宣言・評価の試験用の例の機械と home |
| `_` で始まる名前 | 補助 (import-tree が読まない。検査も見ない)。module でないファイルはここに置く |

置けば読まれる。一覧に手で足さない。ファイル名は小文字・数字・ハイフンだけ。ディレクトリ形は未対応。

## 書き方の決まり

| 決まり | 検査 |
|---|---|
| 機能は 1 ファイル 1 aspect。ファイルは `strata.<ファイル名の stem>` だけを定義する。namespace の aspect の名前の集合とファイルの集合が一致する | den-shape |
| 機能の aspect が持つのは `nixos`・`darwin`・`homeManager` と `includes` だけ。aspect を関数 (parametric) にしない | den-shape |
| 組の aspect は `includes` を持つ (必須)。今の組が持つ OS の種類の分 (cli の homeManager、desktop-gnome の nixos) は持ってよい | den-shape |
| **OS の分は機械の aspect が選び、home の分はユーザの aspect が選ぶ** (機械は nixos・darwin の分を持つものだけ、ユーザは homeManager の分を持つものだけを includes に並べる) | den-reach |
| 機械自身の aspect に homeManager を書かない。ユーザ・home 自身の aspect に OS の分を書かない | den-reach |
| 機械の名前・ユーザの名前で分岐しない (`hostName ==` など) | den-shape (文字列の検査) |
| `specialArgs`・`osConfig`・`user-aspects` を使わない。機械ごとの値は機能の settings (型つき) で渡す | den-shape (文字列の検査) |
| 機械ごとの値 (ホスト名・ハード・秘密の置き場) は、その機械の aspect にだけ書く | 検査なし (公開の木の私的な値は gitleaks が見る) |
| ユーザは aspect を 1 つ持ち、機能はそこに 1 回だけ並べる。機械ごとの差は `<ユーザ>@<機械>` の aspect に足す | 検査なし |

例外が要るときだけ `den/_shape-allow.nix` に `{ file; rule; reason; }` を書く (理由が空・当たらなくなった行は検査が落とす)。

## 足し方

```
nix run .#new-feature -- <名前> [--nixos] [--darwin] [--home]   # den/features/<名前>.nix を作る (1 つ以上の指定が要る)
nix run .#new-profile -- <名前>                                   # den/profiles/<名前>.nix を作る
```

1. ひな形のコマンドでファイルを作る (既にあれば何もせず失敗する)
2. 「ここに書く」の所に中身を書く
3. `git add <作ったファイル>` (flake は git に入っているファイルしか読まない)
4. 機械・ユーザの aspect の `includes` に並べる (例は `den/example.nix`)
5. 検査: `nix flake check` (形 `den-shape`・届き方 `den-reach`・検査の試験 `den-selftest`・届き方の一覧 `den-reach-up-to-date`)。
   使う側の見本は `bash tests/den-consumer/check.sh`
6. 届き方の一覧 (土台だけの機械・home との差。版は載せない) が古いと言われたら `nix run .#gen-den-reach` で作り直し、差分 (`docs/den-reach.md`) を読む。意図しない機能の増減が無いかを見る

使う側 (別の flake) は `inputs.strata.lib.denTools { … }` で同じ検査とひな形を自分の `den/` に持てる。使い方は `den-tools/default.nix` の冒頭と `tests/den-consumer/*/modules/checks.nix`。
ひな形は `nix run strata#new-feature -- <名前> --home --ns <自分の namespace> --root <den/ のある所>` でも作れる。

## den の文書 (v0.20.0。書く前に読む)

tag v0.20.0 の clone (`git clone --branch v0.20.0 https://github.com/denful/den`) の `docs/src/content/docs/` 以下。Web は https://den.denful.dev/ (動く版なので、clone を正とする)。

- `explanation/where-config-lands.mdx`: どの class の中身がどこへ届くか (最初に読む)
- `explanation/structural-introspection.mdx`: `hasAspect`・`aspects`・`meta.handleWith` (読める場所と、`includes` に使えない場所)
- `reference/aspects.mdx`: aspect の鍵・予約語・`meta`
- `reference/diag.mdx`・`guides/debug.md`: 木のたどり方・REPL での調べ方
- `tutorials/ci.mdx`: den 自身の試験 (`denTest`・nix-unit。den を上げるときの挙動の変化を見る道具で、この repo の検査には使っていない)

## 黙って通る落とし穴 (出どころつき)

| 落とし穴 | 出どころ・検査 |
|---|---|
| 機械の aspect (とその includes) に書いた `homeManager` の分は、警告なしに捨てられる | where-config-lands.mdx の「The rule」。検査: den-reach |
| 機械の flake に `den.migrations.user-host-content.acknowledged = true` を立てないと、ユーザの aspect の OS の分が移行用の既定で機械へ届き、機械の生成物が変わる (2027-01-01 まで) | where-config-lands.mdx の caution (#694)。手元で確かめた (2026-12-18)。検査: den-reach (`host-migration-ack`。機械を宣言する flake だけ。鍵が den に無いと `migration-key-missing` で落とす)。`den/example.nix` の通りに立てる |
| 単独の home (`den.homes`) は、`user@host` で host が `den.hosts` にあると既定で `osConfig` を受け取る。今の形に揃えるには `instantiate` を差し替える | den のソース (`nix/lib/entities/home.nix`) と手元で確かめた (2026-12-18)。`den/example.nix` の `den.schema.home` |
| `includes` の順で `home.packages` の並び (PATH の順) が変わり、drvPath が変わる。今の module は名前順に読む | 手元で確かめた (2026-12-18)。`tests/den-compat.nix` の説明 |
| 同じ動的なキー (`a.${n}`) を 1 つの attrset に 2 回書くと、その値を読んだときに評価が落ちる | Nix の仕様 (nix 2.34.9 で確かめた。評価の遅延のため、使うまで落ちない) |
| flake は git に入っている (`git add` した) ファイルしか読まない。import-tree も同じ。作っただけのファイルは無いのと同じ | 手元で確かめた (未追跡の機能は `denful` に出ない) |
| `den.aspects.<機械>.<ユーザ名>` (機械の子で、ユーザ名と同じ名前) は全ユーザに届く | where-config-lands.mdx の caution |
| `hasAspect` を `includes` の決定に使うと無限再帰になる | structural-introspection.mdx の caution |
| aspect を関数にすると、中身を検査できない (形・届き方の検査は静的にたどる) | den-tools/reach.nix の説明。関数の `includes` は数だけ数える |
| den の移行用の機能 (`user-aspects` など) が 2027-01-01 に変わる。版を上げる前に文書の変更点を読む | where-config-lands.mdx |

## 検査できないこと (検査に頼らず、書くときに守る)

- `let` で別名を付けた名前での分岐・文字列を組み立てた `specialArgs`・`/* */` のコメントの中の語 (den-shape は行ごとの文字列の検査)
- 機械ごとの値を機能に書いてしまうこと (値の意味は見られない)
- OS の分と home の分の両方を持つ機能 (fonts など) を機械が選んだとき、ユーザが選び忘れること (機械側の home の分は捨てられるのが正しい。落ちるのは約束 `strata.host.requires` に載ったものだけ)
- 機械の `includes` の中の関数 (parametric) の中身 (数だけ数える)
- 機械とユーザが同じ機能を選ぶ食い違い (約束の検査 `strata.host.requires` が適用の時点で知らせる)

## 移行中の注意

D1 の途中。今の `den/features/*.nix` は、今の module (`features/`・`core/`) を `imports` で包んで `strata.<名前>.enable = true` を立てるだけの形。`core・features・profiles・templates・tests/session・tests/nixos-minimal.nix・tests/ubuntu-vm` (main の形) は変えない。
機能の中身 (`enable` の option を消して aspect に書き直す・settings へ移す) は後の段で行う。それまでは、新しい機能も同じ包み方でよい。
