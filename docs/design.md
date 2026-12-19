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
5. **Secure Boot は有効のまま。** 使う機械では shim と MOK で起動し、使わない機械は同じ組をそのまま使える

## 3つの層と、仕組みと中身の境

```mermaid
flowchart TB
  subgraph pub["strata (公開。den の namespace strata)"]
    features["den/features/&lt;機能&gt;.nix<br/>aspect。nixos・homeManager (中身)"]
    profiles["den/profiles/<br/>組の aspect (中身)<br/>minimal・desktop-gnome・cli・desktop-hyprland"]
    core["den/core.nix・den/_core/ (仕組み)<br/>約束・印・項目・strata.users・hostOs"]
    features --> profiles
    profiles -->|"includes"| core
    features -->|"includes"| core
  end
  subgraph priv["利用者と機械の flake (公開しない)"]
    userflake["ユーザの flake<br/>den/home.nix: 名前・git・選ぶ機能"]
    hostflake["機械の flake<br/>den/host.nix: ホスト名・ユーザ・hardware・Secure Boot・選ぶ機能"]
  end
  core --> userflake
  core --> hostflake
  userflake -->|nix run .#switch| home["home (ユーザの権限)"]
  hostflake -->|nixos-rebuild switch| nixos["NixOS (root)"]
  home -. "印を読む" .-> stamp["/etc/strata/host.json"]
  nixos -->|置く| stamp
  ubuntu["Ubuntu など: sudo strata-setup-host"] -->|置く| stamp
```

| 層 | 持つもの | 置き場 | 当てる人 |
| --- | --- | --- | --- |
| ユーザ | (中身) シェル・git・エディタ・Hyprland の本体と設定・portal・入力方式・フォント | ユーザの flake の `den/` (ユーザの aspect の `homeManager`) | 利用者 |
| OS | アカウント・(中身) ログイン画面の項目・システムの常駐・GPU の初回設定・音 | 機械の flake の `den/` (機械の aspect の `nixos`)。NixOS 以外では `strata-setup-host` | 管理者 |
| ハード | hardware-configuration・ブートローダ・Secure Boot の shim・ESP の場所 | 機械の aspect の `nixos` | 管理者 |

自分専用の機械も、ユーザが1人の B (機械の flake は `/etc/nixos`、ユーザの flake は `~/.dotfile`) として同じ形で組みます。

層とは別に、置き場は **仕組み (`den/core.nix`・`den/_core/`)** と **中身 (`den/features/`・`den/profiles/`)** に分かれます (D9)。

| | 置き場 | 持つもの |
| --- | --- | --- |
| 仕組み | `den/core.nix`・`den/_core/` | 約束 (印・`strata.host.*`)・ログイン画面の項目を作る関数・`strata.users`・`strata.hostOs` と検査・`strata-setup-host`。中身の名前を知らない |
| 中身 | `den/features/`・`den/profiles/` | 機能 (GNOME・Hyprland・cli-tools・locale-ja など) と用途の組。外の repo の aspect も同じ口で載せられる |

## 決定

### D1 機能ごとに束ねる

1つの機能の NixOS の分 (`nixos`)・home の分 (`homeManager`) を、1つの aspect `strata.<機能>` (`den/features/<機能>.nix`) に書きます。両方が読む値は `den/features/_<機能>/` に置きます。機能の名前は、どちらの層でも同じです。

- 理由: 層で分けた木 (`modules/nixos/…` と `modules/home/…`) だと、同じ機能の名前が層ごとに違い、層の間の対応が名前から読めませんでした
- 機能は並べるだけで有効になります。以前は `strata.<機能>.enable` の option と `mkIf` で有効・無効を切り替えていましたが、den の includes (並べる・`excludes` で外す) が同じ役目を持つので、option を持ちません。「全部読んで、有効なものだけ効く」から「並べたものだけが読まれる」に変わりました

### D2 組は「用途ごとの、並べる機能の組」だけ (中身)

組は `den/profiles/` に置き、どの機能を並べるかだけを `includes` で持ちます (と、組に付く少しの値)。利用者は組の上に機能を足し (`includes`)、外すときは `excludes` を使います。
機械の値 (Secure Boot の shim・ESP の場所・ブートローダ・ログインシェル) は組に入れず、機械の aspect が持ちます。

| 層 | 組 | 並べる機能 |
| --- | --- | --- |
| OS | `minimal` | core・nix-defaults・cli-tools (CLI だけの機械。GUI・NetworkManager・日本語のロケール・zsh は入れない) |
| OS | `desktop-gnome` | minimal + gnome・audio・fonts・locale-ja・network-manager・firefox。既定のセッションは `gnome` |
| home | `cli` | core・shell・git・ssh・devtools (GUI の依存なし)。`programs.home-manager.enable`・ユーザの `nix.gc` |
| home | `desktop-hyprland` | core・hyprland・fcitx5・fonts・wezterm・browser。`programs.home-manager.enable` |

組に入れず、利用者が足し算で選ぶもの: OS の `strata.hyprland` (ログイン画面の項目)・`strata.wireshark`・`strata.secure-boot-shim`・`strata.fcitx5`、home の `strata.desktop-apps` (VS Code は `strata.vscode` に分けてあり、macOS の home も選べる)・`strata.git.signingKey` (既定 null)。

- 理由: 組に機械の値が入っていると、Secure Boot を使わない機械が同じ組を使えません。用途 (CLI だけ・標準のデスクトップ・Hyprland の人) が1つの組に混ざっていると、GUI の要らない機械が GUI の依存を負います。以前の 1 つの組 `workstation` は、OS の側が GNOME + Hyprland + wireshark + zsh 固定、home の側が 10 機能すべてで、この混ざりの例でした
- 組が仕組み (`strata.core`) を includes に持つのは、組を並べれば仕組みも入るようにするためです。同じ aspect が複数の道 (機械の aspect と組の両方) から並んでも、den が 1 つにまとめます (二重に入りません)。組を使わず機能だけを並べるときは、機械・ユーザの aspect に `strata.core` も並べます

### D2a 全ユーザ共通の設定は OS の側だけに置く。標準は GNOME

全ユーザ共通の設定 (git・エディタ・Firefox・ロケール・NetworkManager・GNOME と日本語の入力) は OS の側の機能に置きます。OS の側から全ユーザの home に配ることはしません。home に入るものは、ユーザの flake に名前で見えます (黙って入るものを無くす)。
標準は GNOME (`desktop-gnome`) です。home-manager を持たない人が、ログインした直後に「ウェブを見る・日本語を打つ・端末を開く・git で取ってくる・テキストを編集する」ができます (GNOME に付属の端末とテキストエディタ・Firefox・ibus + mozc・git)。Hyprland の人は、その上にユーザの flake の `desktop-hyprland` を足します。

- 理由: 共通の設定を OS から home に配ると、ユーザが自分の flake で書いたものと競合しても、ユーザから見えません。root を持たないユーザが自分で home を当てる形 (B) とも合いません。den も、機械の aspect に書いた `homeManager` の分は黙って捨てる (ユーザへは届かない) 形で、同じ向きです
- ログインシェルは中身ではなく機械の値です (zsh を全員に固定すると、GUI も zsh も要らない機械が使えません)。機械の aspect が NixOS の書き方で決めます
- 既定のセッションは `gnome` です。Hyprland の項目を足しても変わりません (GDM は最後に選んだものを覚えるので、すでにある利用者は変わりません)
- `nixpkgs.config.allowUnfree` の既定は OS の側から外しました。unfree が要る利用者が自分の機械の flake で許可します

### D3 組み立ては den (機械の aspect とユーザの aspect)

den が、機械 (`den.hosts`) とユーザの home (`den.homes`) を、aspect を並べて組みます。

- 機械: `den.hosts.<system>.<ホスト名>` と、同名の `den.aspects.<ホスト名>`。OS の分 (`nixos`) を持つ機能を `includes` に並べ、アカウントは `nixos` の `strata.users` で宣言します。ユーザの home は持ちません (機械の aspect に書いた `homeManager` の分は、den が黙って捨てます)
- home: `den.homes.<system>."<ユーザ>@<ホスト名>"`。ユーザの aspect (`den.aspects.<ユーザ>`) に home の分 (`homeManager`) を持つ機能を `includes` で並べ、機械ごとの差 (`strata.hostOs`) は `<ユーザ>@<ホスト名>` の aspect に足します。`nix run .#switch` が `$USER@$(hostname)` の出力を当てます (`strata.hostOs` が nixos か genericLinux かは home の aspect が決めるので、2つの出力から switch が選ぶ形をやめました)
- 使う側の flake が書く糊 (namespace の取り込み・移行用の既定を切る設定・単独の home の既定・switch) は、strata が den の module (`denModules.default`) として出します。strata 自身の flake も同じ `denModules.base` を使います

場面は A (home だけ) と B (機械の flake と、ユーザごとのユーザの flake) の2つです。自分専用の機械も、ユーザが1人の B にします。

- 理由: 形を1つにするため。以前は、自分専用の機械の C (機械の組み立てに home を渡し、lock を1つにする形) も持っていましたが、B と C が分かれている理由が薄く、手順・検査・文書が二重になっていました。C の利点だった lock の一致と評価の時点の検査は、D5 の版を持たないログイン画面の項目 (OS と home の版が食い違わない) と D4 の印の検査 (適用の時点で足りない機能を知らせる) で多くを受けられます
- 失うもの: 評価の時点の検査 (home が頼る機能が OS の側で無効なのを評価で止める)、fcitx5 が OS の側と home の側の両方で有効なことの検出、更新が機械の flake とユーザの flake の2回になること。評価の時点の検査の前者は、適用の時点の印の検査が残ります
- 機械のアカウントは `strata.users` (NixOS の option) が正本です。den の `den.hosts.<system>.<機械>.users.<名前>` は、この作法 (OS の分は機械が選ぶ・home は単独の home-manager で別に当てる) では何にも要らないので書きません (書くと、同じユーザ名を 2 か所に書かせることになります)
- 捨てた案: 以前の `lib.mkHost`・`lib.mkHome` (名前・hardware・モジュールを引数で受ける関数)。den と二重の組み立てになり、中身を `enable` の option で切り替える作りが残ります。C を残す (形が2つになる)。1台 = 1ユーザを束ねる関数1つ (home だけを使う機械 (Ubuntu) にも hardware を求めることになり、共有の機械も表せません)

### D4 層の間の約束は「検査する前に減らす」

home が自分で持てるものは、home が持ちます。Hyprland の本体・portal の窓口と裏方・権限の確認の常駐・セッションの入口は、home の世代の中にあります。
root でしか用意できないものだけが約束として残ります。今は `hyprland` の1つ (ログイン画面の項目・GPU の初回設定・システムの常駐) です。

残った約束は、印で検査します。正本は [`den/_core/contract.nix`](../den/_core/contract.nix) です。機能の名前の一覧は持たず、**中身が自分で名乗ります**:

- OS の側: `strata.host.provides.<名前> = true;` (印の `features` は true の名前の順。Hyprland は `den/features/hyprland.nix` の OS の分が名乗る)
- home の側: `strata.host.requires = [ "<名前>" ];`。NixOS 以外では `strata.host.provisioners.<名前>` (root で用意する手順) も持つ。`genericLinux` で手順が無いと評価が止まる
- ログイン画面の項目: `strata.sessionEntries.<名前> = { displayName; desktopNames; }` を宣言すると、core が項目を作る (D5)

| 時点 | 仕組み | 破れたとき |
| --- | --- | --- |
| 適用 | home の activation が、OS の側の印 (`/etc/strata/host.json`) を読む | 警告と直し方を出す。`strata.strictHostCheck = true` で失敗にできる |

- 印は版 2 です。版 1 の `contract`・`features` に、NixOS の側だけが `nixpkgs = { release; version; }` (OS の nixpkgs の版。例: `26.05`・`26.05.20261211.d80303f`) を足します。NixOS 以外 (`strata-setup-host` が置く印) は OS の nixpkgs が無いので `nixpkgs` を載せません (版は 2)。OS と home は別々に更新されるので、**読む側 (適用の時点の検査) は版 1 も版 2 も読みます**。版 1 は「nixpkgs の情報なし」として扱い、知らない版 (3 以上) は「contract が合わない」です
- nixpkgs の版の検査: 印に `nixpkgs.release` があり、home の nixpkgs の release (`lib.trivial.release`) と違うとき、両方の版と直し方 (機械の flake とユーザの flake の strata をそれぞれ `nix flake update strata` で揃える) を出します。既定は警告だけで、`strata.strictHostCheck = true` なら止めます。理由: Hyprland は home の版、GPU のドライバは OS の版を使うので、離れると描画が壊れうるからです。**見るのは release だけです。同じ release の中の離れ (例: 同じ `26.05` で日付が違う) は見ません**。同じ release で nixpkgs が離れる害は、今は確かめていません
- 適用の時点の既定が警告なのは、共有の機械で、root を持たない利用者が自分の home を当てられなくなるのを避けるためです
- `strata.hostOs` と実際の OS (`/etc/NIXOS` の有無。darwin は `uname` も) の食い違いも、適用の最初に止めます (home の aspect に書いた値を取り違えても、黙って当たらない)
- 捨てた案: 実物を調べる (常駐が動いているか、ファイルが在るか)。土台ごとに調べ方が変わり、検査のコードが増えます。印は「供給する側が用意したと言っているもの」の一覧で、どの土台でも同じ形です

### D5 ログイン画面の項目は版を持たない

ログイン画面の項目の `Exec` は、起動役 (`strata-hyprland-launch`) の絶対パス1つです。項目と起動役は、名前を引数にする関数 [`den/_core/session-entry.nix`](../den/_core/session-entry.nix) が作ります (`lib.mkSessionEntry` として外の中身にも出す)。起動役は、ログインした利用者の home の現在の世代にある入口 (`strata-hyprland-session`) を起動するだけです。
Hyprland の版・環境変数・portal は、home の世代が決めます。

- 理由: OS と home が別の lock を持つと、項目が指す Hyprland と home の設定の版がずれます。項目が版を持たなければ、ずれが効きません。NixOS と Ubuntu でも同じ形になります
- 項目を選んだのに、そのユーザの home に入口 (`strata-<名前>-session`) が無いとき、起動役は理由と直し方 (ユーザの flake に、この項目に対応する中身を足して `nix run .#switch` を打つ。それまでは別のセッションを選ぶ) を標準エラーに出して 1 で終わります。ログイン画面から起動されたときは、ユーザの journal に入ります。以前は何も言わずにログイン画面に戻りました。入口が在るときは、今までどおり exec します。検査 `hyprland-session-entry` が、偽の HOME で両方を確かめます
- `Exec` に引用符や空白を入れてはいけません。GDM は引用符のある `Exec` を起動できず、エラーを出さずに既定のセッションへ落ちます (Ubuntu 24.04 の VM で確かめた事実。GDM の中の理由は確かめていません)

### 選んだものが提供するものの一覧は、評価から作る

機械・home が、選んだ aspect から何を受け取り、何のパッケージを足されるかは [`docs/den-reach.md`](den-reach.md) にあります。これは `den-tools/reach.nix` が評価から作り、`nix run .#gen-den-reach` で書き出します。検査 `den-reach-up-to-date` が、repo の `docs/den-reach.md` と評価から作った文が同じかを見て、違えば差分と直し方を出して落とします。

- 理由: 手で書くと、標準環境に何かが足されたときにずれます。評価から作れば、ずれを検査で止められます (誤りを人の目で見つけることを担保にしない)
- 版 (パッケージのバージョン・store のハッシュ) は入れません。nixpkgs を更新するたびに検査が落ちないよう、名前の増減だけを見ます
- パッケージの一覧は、仕組みだけの機械・home (何も足さない) との差です。home の評価は `strata.hostOs = "nixos"` で作る側と比べます
- 以前は、組ごとの一覧 (`docs/provided.md`) を別に持ちましたが、機械・home ごとの一覧と役目が重なるので、`den-reach.md` に寄せました (二重に持たない)
- 捨てた案: 手で書く (ずれる)。検査なしで生成だけする (古いのに気づけない)

### D6 NixOS 以外の root の作業は1コマンド

`sudo strata-setup-host` が、GPU の初回設定・機能ごとの手順 (`strata.host.provisioners`。Hyprland ならログイン画面の項目と起動役)・印を置きます。何度打っても同じ結果になります。home が要る機能 (`strata.host.requires`) の分だけを、名前の順に流します。

- 捨てた案: system-manager を入れる。root の作業が3つだけで、依存を1つ増やす理由がありませんでした

### D7 home を当てるたびに、ユーザの D-Bus に登録を読み直させる

NixOS のユーザの D-Bus (dbus-broker) は、起動の登録の置き場を見張りません。ユーザの systemd が動いたまま home を当てると、足したパッケージの登録 (portal の裏方など) を知らないままになります。
適用の中で、ファイルを置いた後に `ReloadConfig` を送ります (dbus-daemon を使う土台でも害はありません)。NixOS の VM 試験が見つけた不具合への直しです。

### D8 版と互換

今は利用者が少ないので、旧い option 名・関数 (`enable` の option・`lib.mkHost`・`lib.mkHome`・`nixosModules`・`homeModules`) の互換は持ちません。壊す変更は [変更履歴](../CHANGELOG.md) に書きます。

### D9 仕組みと中身を分ける。仕組みは中身の名前を知らない。検査 core-alone で守る

置き場を、仕組み (`den/core.nix`・`den/_core/`) と中身 (`den/features/`・`den/profiles/`) に分けます。仕組みは約束 (D4)・項目を作る関数 (D5)・`strata.users`・`strata.hostOs` と検査・`strata-setup-host` (D6) で、機能や組の名前 (hyprland・gnome・zsh など) を書きません。
中身は aspect として並べます。外の repo の aspect (会社・自宅の非公開のもの) も、同じ口で載せられます。ロケール・NetworkManager・nix の掃除・git とエディタなども仕組みではなく中身 (`locale-ja`・`network-manager`・`nix-defaults`・`cli-tools`) で、組が並べます。
機能の間の受け渡しは、型が2つだけです。

- 既に NixOS・home-manager にある option の値で決める (例: `strata.gnome` は `i18n.inputMethod.type` が ibus のときだけ dconf の既定を置き、`strata.fcitx5` の OS の分が type を決める)
- 宣言だけの module (`den/features/_<機能>/options.nix`) を、書く側と読む側の両方が `imports` する (例: fcitx5 の `declaredDir`・`command`。書く側は fcitx5 の home の分、読む側は hyprland の home の分)

機能が別の機能の `enable` や中身を読む形は持ちません。
境は検査 `core-alone` が機械的に守ります。`den/_core/` だけを store に写した木から機械・home が評価でき、仕組みだけの home に部品のパッケージが無く、仕組みが持つ option の名前が決めた一覧と一致します。仕組みに中身の名前が入ると、写した木に無いので評価が落ちます。

- 理由: 仕組みが中身の名前を知っていると、中身を足すたびに仕組みを直し、外の中身を載せられません。目的が2つ (hw・OS・home を分けて組み、食い違いを検知する仕組みと、用途ごとの要求である中身) で、変わる速さも持ち主も違います
- 捨てた案:
  - 今リポジトリを仕組みと中身に分ける: 仕組みの口がまだ動くので、変更のたびに2つの repo と lock を揃えることになります。境は検査で守り、tag の後に改めて決めます
  - 中身の option を別の名前空間に移す: 使う側の書き換えが増えます。境は「core だけで評価できる」で機械的に守れます

### D10 den に載せる (以前は載せ替えない判断だった)

以前の決定 (D9 の捨てた案) は、「den・flake-parts は近いのが中身の束ね方だけで、別々に当てる home と OS の間の約束の検査と NixOS 以外の土台がない」ことを理由に、載せ替えませんでした。
今は、約束の検査・印・項目・`strata-setup-host` を仕組みの aspect (`strata.core`) として載せ、den が持たない部分だけを自作で残す形にしました (組み立て・includes・excludes・単独の home・出力は den に任せる)。

- 理由: 機械と home の組み立てを自作の関数 (mkHost・mkHome) で持つ費用 (引数の検査・出力の名前・有効・無効の option) が、den の includes で足りる範囲を超えて残っていました。den に任せれば、組み立ての保守と、その検査 (形・届き方) を道具に寄せられます
- 費用: den の版 (v0.20.0 に固定) に依存します。den の移行用の機能 (`user-aspects` など) が 2027-01-01 に変わるので、版を上げる前に den の文書を読みます (AGENTS.md の落とし穴)。module の深さ (`imports` の入れ子) が `home.packages` の並び (PATH の順) を決めるので、分けた module は `homeManager = import ./_x/home;` のように値として渡し、`imports` で包みません (包むと 1 段深くなり、並びと生成物が変わります)
- 捨てた案: flake-parts を入れる (den の評価に flake-parts は要らず、`evalModules` で足ります)。mkHost・mkHome を残して中身だけ aspect にする (組み立てが二重になります)

## 名前の規則

| 対象 | 規則 | 例 |
| --- | --- | --- |
| aspect | `strata.<機能>`。ファイル名と同じ名前。小文字・数字・ハイフンだけ | `strata.hyprland`・`strata.secure-boot-shim` |
| 値の option | `strata.<機能>.<項目>` (camelCase)。機能が NixOS か home の module の中で宣言する。有効にする option (`enable`) は持たない | `strata.hyprland.terminal`・`strata.secureBootShim.loaderDirs` |
| 実行ファイル | `strata-<すること>` | `strata-setup-host`・`strata-hyprland-session` |
| 環境変数 | `STRATA_<対象>`。試験用の差し替えに使う | `STRATA_HOST_STAMP` |
| OS の種類 | home-manager の語をそのまま使う | `nixos`・`genericLinux`・`darwin` |
| 利用者の flake の input | `strata` | `nix flake update strata` |

個人の名前・頭文字・機械の名前は、公開の木に置きません。見本の値は `alice`・`example-user` のような仮の名前と、書き換えを求める `CHANGE-ME` だけです。

## 試験の層

| 層 | 確かめること | 走る場所 |
| --- | --- | --- |
| 評価の checks | 機能を 1 つだけ並べた機械・home の評価・全部並べた機械・home の評価・組ごとの中身・組から機能を外せること (`excludes`)・約束を破った構成が止まること・CHANGE-ME の停止・項目と印の中身・仕組みだけの評価 (`core-alone`)・約束が外の中身にも開いていること (`contract-open`)・den の形と届き方の検査 | `nix flake check`。CI |
| ひな形の適用 | ひな形から作った flake を、Ubuntu の runner に実際に当てる | CI |
| 使う側の見本 | 別の flake が `denModules.default` を使って組んだ機械・home が、strata の例と同じ生成物になる | `bash tests/den-consumer/check.sh` |
| NixOS の VM 試験 | ログイン画面から Hyprland に入り、判定 (下) が通る。home の無い bob が組の既定のまま GNOME に入り、日本語が打てる | `nix build .#test-nixos-session`。CI |
| NixOS の最小の機械の VM 試験 | `minimal` の機械が起動し、git・vim・nix が使え、GUI・日本語のロケールが無い | `nix build .#test-nixos-minimal`。CI |
| Ubuntu の VM の試験 | README の手順を最初からなぞり、再起動して判定が通る | `nix run .#test-ubuntu-vm`。手元 |
| 実機 | 同じ判定 | `nix run github:lazyhoge/strata#verify-session` |

判定は [`tests/session/verify.sh`](../tests/session/verify.sh) の1つで、VM の試験と実機が同じものを使います。項目は README の「試験」にあります。

試験で確かめられないもの: Secure Boot (shim・MOK)・実機の GPU のドライバ・複数の画面。

## 既知の制約

- OS と home の nixpkgs の版が離れる件 (D4): 検知するのは release (例: `26.05`) の違いだけです。同じ release の中の離れ (別の日付の lock) は見ません。検知しても既定は警告だけで、止めるのは `strata.strictHostCheck = true` のときです。印が版 1 の OS (古い OS) は、nixpkgs の情報が無いので検査できません
- NixOS 以外の GPU の設定は、Nix の版つきのパスを指します。ドライバの版が変わる更新のあとは、`sudo strata-setup-host` の打ち直しが要ることがあります
- 日本語入力は、GNOME のセッションは OS の側の ibus + mozc、Hyprland のセッションは home の側の fcitx5 + mozc と、セッションごとに分けています。OS の側が出す ibus の環境変数は、Hyprland の入口が、そのセッションの中だけ付け替えます (機械の aspect に `strata.fcitx5` を並べると全セッションが fcitx5 になります)。systemd のユーザの環境には入口が反映しますが、D-Bus の activation 環境の ibus の値は付け替えません (Hyprland から起動しない経路には届く場合があります)
- Ubuntu の GNOME のセッションは Ubuntu の ibus を使い、home の側の fcitx5 は起動しません (`NotShowIn=GNOME`)。Ubuntu の GNOME で mozc を入力ソースに入れるのは利用者の側です
- 組 `desktop-hyprland` は home の側だけです。NixOS で Hyprland に入るには、機械の aspect に `strata.hyprland` (ログイン画面の項目) も要ります (足りなければ適用の時点の検査が知らせます)
- `strata.hyprland.terminal` を変えても、Hyprland の `windowrule` (kitty の窓を浮かせる) と rofi の端末は kitty のままです (キーバインドと環境変数だけが option になっています)
- macOS は対象外です (den には darwin の class がありますが、strata は試していません)
