# 設計

この文書は、strata がなぜこの形なのかを残します。使い方は [README](../README.md) にあります。
ここに書いた決定を変えるときは、この文書も同じ変更で直してください。

## 目的と守るもの

1人の利用者の環境 (シェル・エディタ・デスクトップ) を、NixOS の機械にも、Ubuntu などの機械にも、同じ設定から持っていけるようにします。

守るものは次の5つです。

1. **利用者の設定は、土台の OS を知らない。** 同じユーザの flake が、NixOS の上でも Ubuntu の上でも当たる
2. **共有の機械で root を持つのは管理者だけ。** 利用者は、自分の home を自分の権限で当てる
3. **機械ごとの値と私的な値は、公開の木に置かない。** 名前・hardware・鍵は、利用者と機械の flake (公開しない) が持つ
4. **誤りは仕組みが見つける。** 層の間の食い違いは評価か適用の時点で止まり、ログイン後の動作は VM の試験が確かめる
5. **Secure Boot は有効のまま。** 使う機械では shim と MOK で起動し、使わない機械は同じ役割をそのまま使える

## 3つの層

```mermaid
flowchart TB
  subgraph pub["strata (公開)"]
    features["features/&lt;機能&gt;/<br/>nixos.nix・home.nix・shared.nix"]
    profiles["profiles/workstation/<br/>有効にする機能の組"]
    lib["lib: mkHome・mkHost"]
    features --> profiles --> lib
  end
  subgraph priv["利用者と機械の flake (公開しない)"]
    userflake["ユーザの flake<br/>mkHome: 名前・git・追加の設定"]
    hostflake["機械の flake<br/>mkHost: ホスト名・ユーザ・hardware・Secure Boot"]
  end
  lib --> userflake
  lib --> hostflake
  userflake -->|nix run .#switch| home["home (ユーザの権限)"]
  hostflake -->|nixos-rebuild switch| nixos["NixOS (root)"]
  home -. "印を読む" .-> stamp["/etc/strata/host.json"]
  nixos -->|置く| stamp
  ubuntu["Ubuntu など: sudo strata-setup-host"] -->|置く| stamp
```

| 層 | 持つもの | 置き場 | 当てる人 |
| --- | --- | --- | --- |
| ユーザ | シェル・git・エディタ・Hyprland の本体と設定・portal・入力方式・フォント | ユーザの flake (`lib.mkHome`) | 利用者 |
| OS | アカウント・ログイン画面の項目・システムの常駐・GPU の初回設定・音 | 機械の flake (`lib.mkHost`)。NixOS 以外では `strata-setup-host` | 管理者 |
| ハード | hardware-configuration・ブートローダ・Secure Boot の shim・ESP の場所 | 機械の flake の `hardware` と `modules` | 管理者 |

自分専用の機械も、ユーザが1人の B (機械の flake は `/etc/nixos`、ユーザの flake は `~/.dotfile`) として同じ形で組みます。

## 決定

### D1 機能ごとに束ねる

1つの機能の NixOS の分・home の分・両方が読む値を、`features/<機能>/` に置きます。option の名前は、どちらの層でも `strata.<機能>.enable` です。

- 理由: 層で分けた木 (`modules/nixos/…` と `modules/home/…`) だと、同じ機能の名前が層ごとに違い、層の間の対応が名前から読めませんでした
- 捨てた案: flake-parts と dendritic の仕組みをそのまま入れる。考え方 (機能で束ねる) だけを借りました。利用者が読む木を小さく保つためです

### D2 役割は「有効にする機能の組」だけ

`profiles/workstation/{nixos,home}.nix` は、どの機能を有効にするかだけを `mkDefault` で持ちます。利用者は `strata.<機能>.enable = false` の1行で切れます。
機械の値 (Secure Boot の shim・ESP の場所・ブートローダ) は役割に入れず、機械の flake が持ちます。

- 理由: 役割に機械の値が入っていると、Secure Boot を使わない機械が同じ役割を使えません

### D3 組み立ては mkHome と mkHost

- `lib.mkHome`: 1人のユーザの home。`homeConfigurations.{nixos,genericLinux}` と `apps.switch` を返します。`switch` は `/etc/NIXOS` の有無で入口を選び、取り違えは適用の時点で止まります
- `lib.mkHost`: 1台の NixOS。`users` に並べた名前のアカウントを作ります。`home` は受け取りません (渡すと評価が止まる)

場面は A (home だけ) と B (機械の flake と、ユーザごとのユーザの flake) の2つです。自分専用の機械も、ユーザが1人の B にします。

- 理由: 形を1つにするため。以前は、自分専用の機械の C (mkHost に `home` を渡し、lock を1つにする形) も持っていましたが、B と C が分かれている理由が薄く、手順・検査・文書が二重になっていました。C の利点だった lock の一致と評価の時点の検査は、D5 の版を持たないログイン画面の項目 (OS と home の版が食い違わない) と D4 の印の検査 (適用の時点で足りない機能を知らせる) で多くを受けられます
- 失うもの: 評価の時点の検査 (home が頼る機能が OS の側で無効なのを評価で止める)、fcitx5 が OS の側と home の側の両方で有効なことの検出、更新が機械の flake とユーザの flake の2回になること。評価の時点の検査の前者は、適用の時点の印の検査が残ります
- 捨てた案: C を残す (形が2つになる)。1台 = 1ユーザを束ねる関数1つ (home だけを使う機械 (Ubuntu) にも hardware を求めることになり、共有の機械も表せません)

### D4 層の間の約束は「検査する前に減らす」

home が自分で持てるものは、home が持ちます。Hyprland の本体・portal の窓口と裏方・権限の確認の常駐・セッションの入口は、home の世代の中にあります。
root でしか用意できないものだけが約束として残ります。今は `hyprland` の1つ (ログイン画面の項目・GPU の初回設定・システムの常駐) です。

残った約束は、印で検査します。正本は [`lib/host-contract.nix`](../lib/host-contract.nix) です。

| 時点 | 仕組み | 破れたとき |
| --- | --- | --- |
| 適用 | home の activation が、OS の側の印 (`/etc/strata/host.json`) を読む | 警告と直し方を出す。`strata.strictHostCheck = true` で失敗にできる |

- 適用の時点の既定が警告なのは、共有の機械で、root を持たない利用者が自分の home を当てられなくなるのを避けるためです
- 捨てた案: 実物を調べる (常駐が動いているか、ファイルが在るか)。土台ごとに調べ方が変わり、検査のコードが増えます。印は「供給する側が用意したと言っているもの」の一覧で、どの土台でも同じ形です

### D5 ログイン画面の項目は版を持たない

ログイン画面の項目の `Exec` は、起動役 (`strata-hyprland-launch`) の絶対パス1つです。起動役は、ログインした利用者の home の現在の世代にある入口 (`strata-hyprland-session`) を起動するだけです。
Hyprland の版・環境変数・portal は、home の世代が決めます。

- 理由: OS と home が別の lock を持つと、項目が指す Hyprland と home の設定の版がずれます。項目が版を持たなければ、ずれが効きません。NixOS と Ubuntu でも同じ形になります
- `Exec` に引用符や空白を入れてはいけません。GDM は引用符のある `Exec` を起動できず、エラーを出さずに既定のセッションへ落ちます (Ubuntu 24.04 の VM で確かめた事実。GDM の中の理由は確かめていません)

### D6 NixOS 以外の root の作業は1コマンド

`sudo strata-setup-host` が、GPU の初回設定・ログイン画面の項目と起動役・印を置きます。何度打っても同じ結果になります。home が要る機能の分だけを置きます。

- 捨てた案: system-manager を入れる。root の作業が3つだけで、依存を1つ増やす理由がありませんでした

### D7 home を当てるたびに、ユーザの D-Bus に登録を読み直させる

NixOS のユーザの D-Bus (dbus-broker) は、起動の登録の置き場を見張りません。ユーザの systemd が動いたまま home を当てると、足したパッケージの登録 (portal の裏方など) を知らないままになります。
適用の中で、ファイルを置いた後に `ReloadConfig` を送ります (dbus-daemon を使う土台でも害はありません)。NixOS の VM 試験が見つけた不具合への直しです。

### D8 版と互換

今は利用者が少ないので、旧い option 名の互換は持ちません。壊す変更は [変更履歴](../CHANGELOG.md) に書きます。

## 名前の規則

| 対象 | 規則 | 例 |
| --- | --- | --- |
| option | `strata.<機能>.<項目>`。NixOS と home で同じ名前 | `strata.hyprland.enable` |
| 実行ファイル | `strata-<すること>` | `strata-setup-host`・`strata-hyprland-session` |
| 環境変数 | `STRATA_<対象>`。試験用の差し替えに使う | `STRATA_HOST_STAMP` |
| OS の種類 | home-manager の語をそのまま使う | `nixos`・`genericLinux` |
| 利用者の flake の input | `strata` | `nix flake update strata` |

個人の名前・頭文字・機械の名前は、公開の木に置きません。見本の値は `alice`・`example-user` のような仮の名前と、書き換えを求める `CHANGE-ME` だけです。

## 試験の層

| 層 | 確かめること | 走る場所 |
| --- | --- | --- |
| 評価の checks | 部品だけの評価・機能を1つずつ切った評価・mkHome と mkHost の値の反映・約束を破った構成が止まること・項目と印の中身 | `nix flake check`。CI |
| ひな形の適用 | ひな形から作った flake を、Ubuntu の runner に実際に当てる | CI |
| NixOS の VM 試験 | ログイン画面から Hyprland に入り、判定 (下) が通る | `nix build .#test-nixos-session`。CI |
| Ubuntu の VM の試験 | README の手順を最初からなぞり、再起動して判定が通る | `nix run .#test-ubuntu-vm`。手元 |
| 実機 | 同じ判定 | `nix run github:lazyhoge/strata#verify-session` |

判定は [`tests/session/verify.sh`](../tests/session/verify.sh) の1つで、VM の試験と実機が同じものを使います。項目は README の「試験」にあります。

試験で確かめられないもの: Secure Boot (shim・MOK)・実機の GPU のドライバ・複数の画面。

## 既知の制約

- NixOS 以外の GPU の設定は、Nix の版つきのパスを指します。ドライバの版が変わる更新のあとは、`sudo strata-setup-host` の打ち直しが要ることがあります
- 日本語入力は、GNOME のセッションは OS の側の ibus + mozc、Hyprland のセッションは home の側の fcitx5 + mozc と、セッションごとに分けています。OS の側が出す ibus の環境変数は、Hyprland の入口が、そのセッションの中だけ付け替えます (NixOS の側の `strata.fcitx5` を有効にすると全セッションが fcitx5 になります)。systemd のユーザの環境には入口が反映しますが、D-Bus の activation 環境の ibus の値は付け替えません (Hyprland から起動しない経路には届く場合があります)
- Ubuntu の GNOME のセッションは Ubuntu の ibus を使い、home の側の fcitx5 は起動しません (`NotShowIn=GNOME`)。Ubuntu の GNOME で mozc を入力ソースに入れるのは利用者の側です
- macOS は対象外です
