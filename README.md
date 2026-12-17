# strata

他の人が使える部品 (NixOS・home-manager のモジュール) と、それを使った「標準の機械」(profiles/workstation) を出す、公開の repo (strata) です。
自分の flake で、この repo を input で読み、ユーザの単位 (`lib.mkHome`) と機械の単位 (`lib.mkHost`) で組んで使います (「使い方」)。部品だけを使うなら「部品として使う」を見てください。
なぜこの形なのか (層の分け方・層の間の約束・捨てた案) は [docs/design.md](docs/design.md)、壊す変更は [CHANGELOG.md](CHANGELOG.md) にあります。

**Secure Boot を有効にしたまま**、
Ubuntu の shim と MOK (Machine Owner Key) を経由して [lanzaboote](https://github.com/nix-community/lanzaboote) を起動します。
firmware の鍵を触れない機械 (BIOS の管理者パスワードが分からない業務機など) を想定しています。

## 部品として使う

この flake は、NixOS と home-manager の部品 (モジュール) を出します。自分の flake から import して使えます。
部品は利用者の `specialArgs` に頼りません (ユーザ名なども引数で受け取りません)。

### 利用者の flake.nix の例

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    strata = {
      url = "github:lazyhoge/strata";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, home-manager, strata, ... }: {
    nixosConfigurations.my-host = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        ./hardware-configuration.nix
        strata.nixosModules.secure-boot-shim   # lanzaboote も一緒に入る
        strata.nixosModules.audio
        strata.nixosModules.fcitx5
        strata.nixosModules.fonts
        strata.nixosModules.gnome
        home-manager.nixosModules.home-manager
        {
          networking.hostName = "my-host";
          system.stateVersion = "26.05";

          # ESP の場所は機械に合わせる
          boot.loader.efi.efiSysMountPoint = "/boot/efi";
          strata.secureBootShim = {
            enable = true;
            loaderDirs = [ "nixos-shim" ];
          };
          strata = {
            audio.enable = true;
            fcitx5.enable = true;
            fonts.enable = true;
            gnome.enable = true;
          };

          # home-manager の zsh の設定に要る
          programs.zsh.enable = true;
          users.users.alice = {
            isNormalUser = true;
            extraGroups = [ "wheel" "networkmanager" ];
            shell = nixpkgs.legacyPackages.x86_64-linux.zsh;
          };

          home-manager = {
            useGlobalPkgs = true;
            useUserPackages = true;
            users.alice = {
              imports = [ strata.homeModules.shell strata.homeModules.git strata.homeModules.devtools ];
              # 部品は import しただけでは何も有効にならない。使う機能を選ぶ
              strata = {
                shell.enable = true;
                git.enable = true;
                devtools.enable = true;
              };
              home.stateVersion = "26.05";
              # git の名前とメールは利用者が決める (部品は入れない)
              programs.git.settings.user = {
                name = "Alice";
                email = "alice@example.invalid";
              };
            };
          };
        }
      ];
    };
  };
}
```

単独の home-manager (`homeManagerConfiguration`) で使うなら、`modules = [ strata.homeModules.devtools { strata.devtools.enable = true; ... } ]` とします。
すべての機能をまとめて読むなら `strata.homeModules.default` です (`nixosModules.default` と対)。読んだだけでは何も有効にならず、`strata.<名前>.enable = true` で選びます。`strata.hostOs` (`nixos` か `genericLinux`) だけは必須です。
VS Code (`homeModules.desktop-apps`) は unfree なので、`pkgs` を `config.allowUnfree = true` で作るか、
NixOS モジュール経由 (`useGlobalPkgs`) なら NixOS 側で許可してください (`nixosModules.core` は `allowUnfree` を既定で許可します)。

### NixOS の部品

| 部品 | 中身 |
| --- | --- |
| `nixosModules.secure-boot-shim` | `strata.secureBootShim` と、この flake の input の lanzaboote のモジュール |
| `nixosModules.{audio,fcitx5,fonts,gnome,hyprland}` | `strata.<名前>` (PipeWire・fcitx5 + mozc・フォント・GNOME + GDM・Hyprland のログイン画面の項目) |
| `nixosModules.wireshark` | `strata.wireshark` (Wireshark とパケットを取る権限) |
| `nixosModules.core` | locale (日本語)・タイムゾーン (Asia/Tokyo)・gc・NetworkManager・flakes の有効化・`strata.users` (アカウントを作る) |
| `nixosModules.profile-workstation` | 標準の役割。`default` と、有効にする機能の並び (`lib.mkDefault`) |
| `nixosModules.default` | 上のすべてをまとめたもの |

- `core` の値は flakes の有効化と `trusted-users` (リスト型で、利用者の値に足し合わさる) を除いて `lib.mkDefault` です。利用者の設定で上書きできます
- `audio` などの機能は import しただけでは何も有効になりません。`strata.<名前>.enable`・`strata.wireshark.enable` で選びます。`strata.wireshark` は、`strata.users` の全員を wireshark グループに入れます。`strata.users` を使わない機械は、使うユーザを `users.users.<name>.extraGroups = [ "wireshark" ]` に入れてください

オプション:

| オプション | 既定 | 意味 |
| --- | --- | --- |
| `strata.secureBootShim.enable` | `false` | 有効にする |
| `strata.secureBootShim.loaderDirs` | `[ "nixos-shim" ]` | shim を写した `EFI/` 直下のディレクトリ |
| `strata.secureBootShim.pkiBundle` | `"/var/lib/sbctl"` | lanzaboote の鍵の置き場 |
| `strata.secureBootShim.configurationLimit` | `5` | ESP に残す世代数 |
| `strata.audio.enable` | `false` | PipeWire |
| `strata.fcitx5.enable` | `false` | fcitx5 + mozc |
| `strata.fonts.enable` | `false` | Noto CJK + UDEV Gothic |
| `strata.gnome.enable` | `false` | GNOME + GDM |
| `strata.hyprland.enable` | `false` | ログイン画面のセッション一覧に Hyprland (nixpkgs 版) を載せる。中身は home-manager 側。GNOME と併存でき、GDM のセッション選択で切り替える |
| `strata.wireshark.enable` | `false` | Wireshark (GUI) と、パケットを取る権限 (dumpcap の setcap ラッパと wireshark グループ) |

### secure-boot-shim の前提

この部品は次を行いません。先に済ませてください (手順は下の「前提」)。

1. 配布元 (Ubuntu など) の `shimx64.efi` を ESP の `EFI/<loaderDirs の各名前>/` に写す
2. lanzaboote の db 鍵を作り、MOK に登録する (`mokutil --import`)

### home-manager の部品

| 部品 | 中身 |
| --- | --- |
| `homeModules.shell` (`strata.shell.enable`) | zsh (補完・色付け・履歴検索)・fzf・eza・starship |
| `homeModules.git` (`strata.git.enable`) | `programs.git` の共通の設定。**名前とメールは含まない** (利用者が `programs.git.settings.user` で設定)。`strata.git.signingKey` に公開鍵のパスを入れると SSH 署名を有効にする (既定は署名しない) |
| `homeModules.ssh` (`strata.ssh.enable`) | `programs.ssh` の共通の設定 (`AddKeysToAgent`・github.com のみ)。agent は GNOME の gcr-ssh-agent を使い、`SSH_AUTH_SOCK` を zsh にも届ける |
| `homeModules.devtools` (`strata.devtools.enable`) | direnv (nix-direnv)・glab・端末の道具 (ripgrep・fd・bat・jq・btop・gh・zoxide)・neovim (`EDITOR`・`vi`・`vim`)。デスクトップには依存しない |
| `homeModules.desktop-apps` (`strata.desktopApps.enable`) | 画面のアプリ。VS Code と拡張 (direnv を含む)・drawio・remmina。wireshark は NixOS 側 (`strata.wireshark`) |
| `homeModules.wezterm` (`strata.wezterm.enable`) | WezTerm (日本語フォント) |
| `homeModules.hyprland` (`strata.hyprland.enable`) | Hyprland のデスクトップ一式 (waybar・rofi・mako・cliphist・udiskie・カーソル・テーマ・portal・fcitx5 の宣言との照合) |
| `homeModules.browser` (`strata.browser.enable`) | Vivaldi (Wayland ネイティブ・fcitx5 で日本語入力。unfree) |
| `homeModules.host-os` | `strata.hostOs` (`nixos` か `genericLinux`)。`genericLinux` (Ubuntu など NixOS 以外) では `targets.genericLinux` と GPU の設定を有効にし、どちらでも、`strata.hostOs` と実際の OS が食い違うと activation で止める |
| `homeModules.fonts` (`strata.fonts.enable`) | フォント (Noto CJK + UDEV Gothic) と既定のフォント。一覧は NixOS の `strata.fonts` と共通 (`features/fonts/shared.nix`) |
| `homeModules.fcitx5` | `strata.fcitx5.enable`。fcitx5 + mozc を home-manager 側に置く (Hyprland のセッション用。GNOME は OS の側の ibus + mozc) |
| `homeModules.default` | 上のすべてをまとめて読む (読んだだけでは何も有効にならない)。機能の option は `strata.{shell,git,ssh,devtools,desktopApps,wezterm,hyprland,browser,fonts,fcitx5}.enable` (`host-os` は機能ではなく値の `strata.hostOs`) |

標準の機械 (`profiles/workstation`) は、有効にする機能を `lib.mkDefault true` で並べています。自分の flake の `modules` で `strata.<名前>.enable = false;` と書くだけで、機能を1つ切れます。

### Hyprland

`strata.hyprland.enable = true` (NixOS) と、home-manager 側の `strata.hyprland.enable = true` (`homeModules.hyprland`) で入ります。

- **NixOS は「この機械で Hyprland にログインできる」ことだけ**を持ちます (ログイン画面の項目 `strata-hyprland` を `services.displayManager.sessionPackages` に出す。GNOME が無くても要る `hardware.graphics`・polkit・XWayland・dconf と、`udisks2`・`gcr-ssh-agent` の常駐)。`programs.hyprland` は使いません
- **デスクトップの中身は home-manager** が持ちます。Hyprland 本体の設定・portal・polkit の確認ダイアログ (`hyprpolkitagent`)・waybar などです。portal の窓口と裏方は `systemd.user.packages` で `~/.local/share/systemd/user` に置くので、NixOS でも Ubuntu でも Nix のものが動きます
- **ログイン画面の項目は版を持ちません。** `Exec` は起動役 (`strata-hyprland-launch`) の絶対パス1つだけで、起動役はユーザの home-manager の現在の世代の `strata-hyprland-session` (`~/.local/state/home-manager/gcroots/current-home/home-path/bin/`) を起動するだけです。`Exec` に引用符や空白を入れないのは、GDM がそれで黙って既定のセッションに落ちるためです。Hyprland の版は home が決め、OS の側は home の更新に追従しません。`strata-hyprland-session` は、Nix と home-manager の環境を読み、`SSH_AUTH_SOCK` が空か配布元の gpg-agent の既定の受付なら gcr の受付に付け替えて、`start-hyprland` を起動します
- `NIXOS_OZONE_WL=1` は Hyprland の `env` で渡します (GNOME のセッションには効かせないため)

GNOME は残るので、ログイン画面 (GDM) の歯車でセッションを `Hyprland` に切り替えてください。

主なキー (`$mainMod` は Super):

| キー | 動作 |
| --- | --- |
| `Super+R` | ランチャ (rofi) |
| `Super+Q` | 端末 (kitty) |
| `Super+B` | Vivaldi |
| `Super+C` / `Super+Shift+C` | ウィンドウを閉じる / 強制終了 |
| `Super+V` | クリップボードの履歴 |
| `Super+Tab` | ワークスペース一覧 (hyprspace) |
| `Super+1`..`0` | ワークスペースの切り替え (`Shift` 付きで窓を移す) |
| `Print` / `Super+Shift+S` | 範囲を選んでスクリーンショット |

画面の解像度や配置は `nwg-displays` で設定します (`~/.config/hypr/monitors.conf` に書き出され、Nix の管理外で残ります)。

### 層の間の約束 (OS の側が用意するもの)

home が自分で持てるものは home が持ちます (portal・polkit の agent・セッションの入口・ssh の agent の付け替え)。
root でしか用意できないものだけが、OS の側と home の間の約束として残ります。今は **Hyprland のログイン画面の項目** (と、NixOS 以外では GPU の初回設定) だけです。

| | NixOS | NixOS 以外 (Ubuntu など) |
| --- | --- | --- |
| 用意するもの | `strata.hyprland.enable = true` (機械の flake) | `sudo strata-setup-host` を1回 (home が `strata.hostOs = "genericLinux"` のとき入る) |
| 項目と起動役の置き場 | `services.displayManager.sessionPackages` (起動役は store) | `/usr/local/share/wayland-sessions/strata-hyprland.desktop` と `/usr/local/libexec/strata-hyprland-launch` |
| 印 | `/etc/strata/host.json` を NixOS が置く (有効な機能から作る) | `strata-setup-host` が置く |

- **印** `/etc/strata/host.json` は `{ "contract": 1, "features": [ "hyprland" ] }` で、OS の側が用意した機能の名前を並べます。約束の正本は `lib/host-contract.nix` です
- **使う側の宣言**: home の機能は、OS の側の用意が要るとき `strata.hostRequirements` (内部の option) に自分の名前を足します (今は hyprland だけ)
- **適用の時点の検査**: home-manager の適用 (`nix run .#switch`) の最初に、印を読んで `strata.hostRequirements` が全部在るかを見ます。足りなければ、何が足りないかと直し方を出します。
  既定は警告だけで適用は続けます (共有の機械で、root を持たないユーザが自分の home を当てられなくなるのを避けるため)。`strata.strictHostCheck = true` で失敗にします。
  印の場所は環境変数 `STRATA_HOST_STAMP` で差し替えられます (試験用)
- **機能を足すとき**: `lib/host-contract.nix` の `features` と、`features/host-os/setup-host.nix` の `provisioners` に足します (後者を忘れると評価が落ちます)

### ssh と git の署名

`homeModules.ssh` は github.com だけを書いた ssh の設定で、私的なホストは含みません。
agent は NixOS の `services.gnome.gcr-ssh-agent` (GNOME と一緒に有効になる。無い構成では自分で有効にする) を使い、
`programs.ssh.startAgent` は有効にしません (同時には有効にできません)。

`homeModules.git` の `strata.git.signingKey` に公開鍵のパスを入れると、コミットに SSH 署名を付けます (標準の機械では `~/.ssh/id_ed25519.pub`)。
鍵はリポジトリに置かず、**機械で最初に作ります**。

```sh
ssh-keygen -t ed25519 -C <この機械の名前>
# 公開鍵 (~/.ssh/id_ed25519.pub) を GitHub / GitLab に登録する
# (認証用の鍵と、署名用の鍵 (Signing Key) の両方に登録する)
nix run ~/.dotfile#switch   # (自分の flake) allowed_signers が鍵から作られる
```

- 鍵が無いうちは、`strata.git.signingKey` を入れていると **commit が署名で落ちます** (`No such file` など)。
  回避は、鍵を作るまで `git -c commit.gpgsign=false commit ...` で打つか、自分の flake の `modules` で `strata.git.signingKey = lib.mkForce null;` を足す (署名しない) ことです
- `allowed_signers` (`~/.config/git/allowed_signers`) は home-manager の適用時に公開鍵から作ります。鍵を作る前に適用した場合は、作ったあとにもう一度適用してください

### direnv・glab・端末の道具

`homeModules.devtools` は direnv (nix-direnv 付き。zsh への組み込みは home-manager の既定) と glab (GitLab の CLI) を入れます。
`.envrc` に `use flake` と書いて `direnv allow` します。
`homeModules.desktop-apps` の VS Code には direnv の拡張 (`mkhl.direnv`) も入ります。端末の道具として ripgrep・fd・bat・jq・btop・gh・zoxide (zsh に組み込み)・neovim (`EDITOR`、`vi`・`vim` の別名) も入ります。drawio と remmina も入り、Wireshark は NixOS の `strata.wireshark` で入れます。

### 評価の検査 (`nix flake check`)

画面つきの VM の試験と、実機で打つ判定は、下の「試験」の節にあります。ここは評価の検査だけです。

`nix flake check` は、`lib.mkHome`・`lib.mkHost` を別の値 (alice) で呼んだ評価 (`eval-mkhome`・`eval-mkhost-*`。値の反映・Secure Boot の shim を使わない機械・users のグループ・`home.username` が `users` に居ないときの停止・CHANGE-ME の停止) と、部品だけで組んだ `nixosConfigurations.parts-only` と `homeConfigurations.parts-only`
(`specialArgs` なし、ダミーの hardware と仮のユーザ) の評価を通します。実機では使いません。
層の間の約束も試験します (`nixos-host-stamp`・`host-stamp-check`・`setup-host`・`hyprland-session-entry`・`eval-mkhost-rejects-home`。印・検査・`strata-setup-host`・ログイン画面の項目・mkHost に home を渡したときの停止)。

## 標準の機械 (profiles/workstation)

以降は、上の部品を使った「標準の機械」の設定と、その手順です。`lib.mkHome`・`lib.mkHost` が、名前・hardware・git の値を差し替えて組みます。
この repo の `flake.nix` が持つ名前 (example-user / example-host)・仮の hardware (`tests/fixtures/`)・仮の git の値は、評価の試験のためのものです (実機の値ではありません)。
自分の値は、自分の flake に書きます (「使い方」)。

## 鎖

lanzaboote 本体は、firmware に自分の鍵を登録できることを前提にしています。
それができない機械では、Microsoft の鍵で署名済みの shim (配布元のもの) を入口にして、
MOK に登録した自前の鍵で署名したものを次段に渡します。

```
firmware (Secure Boot 有効。Microsoft の鍵を信頼)
  |
  v
shim            ESP の EFI/nixos-shim/shimx64.efi, EFI/ubuntu/shimx64.efi (配布元の shim の写し)
  |             MOK に登録した鍵で次段を検証する
  v
systemd-boot    shim の既定の次段 grubx64.efi の位置に置く
  |             (lanzaboote が MOK 鍵で署名したもの)
  v
lanzaboote stub 世代ごとのカーネル・initrd を db 鍵で検証して起動
  |
  v
カーネル
```

MOK に登録する鍵は、lanzaboote の `pkiBundle` の db 鍵 (`/var/lib/sbctl/keys/db/db.{key,pem}`) と同じものです。
`sync-shim-loader` (systemd サービス) は、毎起動、ESP の mount 後に走り、lanzaboote が書いた
`EFI/systemd/systemd-bootx64.efi` を db 鍵で `sbverify` してから、各 `loaderDirs` の `grubx64.efi` に写します。

- `sbverify` に失敗したら、写さずに失敗で終わります (壊れたローダーで上書きしない)
- 写し先に `shimx64.efi` が無ければ、そのディレクトリは飛ばして警告します

## 構造

```
flake.nix                                  nixosModules / homeModules (部品) / lib / templates / nixosConfigurations.{<hostname>,parts-only} / homeConfigurations.{nixos,genericLinux,parts-only} / apps.switch / checks
lib/default.nix                             lib.mkHome (ユーザの単位)・lib.mkHost (機械の単位) の組み立ての関数
lib/host-contract.nix                        層の間の約束の正本 (印の形・約束に載る機能・適用の時点の検査)
templates/home/                            ユーザの flake のひな形 (flake.nix)
templates/host/                            機械の flake のひな形 (flake.nix・hardware-configuration.nix)
profiles/workstation/                      標準の役割 (nixos.nix・home.nix。strata.* の有効化・署名の鍵)。名前・値を受け取らない素のモジュール。名前・hardware・git・shim は mkHome・mkHost の側
features/<機能>/                           機能ごとの部品。nixos.nix・home.nix・shared.nix (NixOS と home-manager が同じ値を読む定義)。core/nixos/ は全ホスト共通の設定
docs/design.md                             設計 (決定と理由・捨てた案・名前の規則・試験の層)
CHANGELOG.md                               変更履歴 (壊す変更)
tests/fixtures/hardware-configuration.nix  flake.nix の評価用の機械が使う仮の hardware
tests/session/verify.sh                    ログインした Hyprland のセッションを項目ごとに判定する (apps.verify-session。2つの VM の試験と実機が共有)
tests/nixos-session.nix                    NixOS の VM 試験 (packages.test-nixos-session)
tests/ubuntu-vm/run.sh                     Ubuntu の VM の試験 (apps.test-ubuntu-vm)
.github/workflows/check.yml                CI (nix flake check・gitleaks・Ubuntu の上に ひな形 home を実際に当てる試験 (印が無い警告を含む)・ひな形 host から作った flake の評価・NixOS の VM 試験)
```

`strata.secureBootShim` のオプション:

| オプション | 既定 | 意味 |
| --- | --- | --- |
| `enable` | `false` | 有効にする |
| `loaderDirs` | `[ "nixos-shim" ]` | shim を写した `EFI/` 直下のディレクトリ。`"ubuntu"` などは利用者が足す |
| `pkiBundle` | `"/var/lib/sbctl"` | lanzaboote の鍵の置き場 |
| `configurationLimit` | `5` | ESP に残す世代数 |

ESP の場所は `boot.loader.efi.efiSysMountPoint` で決めます (機械の flake の `modules` に書く。この repo の評価用の機械では `/boot/efi`)。

## 前提

次は、この設定が行いません。先に済ませてください。

1. **shim を ESP に写す。** 配布元 (Ubuntu) の `shimx64.efi` を `EFI/nixos-shim/shimx64.efi` に置き、
   firmware の起動項目 (`efibootmgr`) を作る。`EFI/ubuntu/` のものも使うので `loaderDirs` に入れてある
2. **db 鍵を作り、MOK に登録する。** 要約:

   ```sh
   sudo install -d -m 700 /var/lib/sbctl/keys/db
   sudo openssl req -new -x509 -newkey rsa:2048 -sha256 -days 3650 -nodes \
     -subj "/CN=NixOS Secure Boot db/" \
     -keyout /var/lib/sbctl/keys/db/db.key -out /var/lib/sbctl/keys/db/db.pem
   # DER にして MOK に登録する (再起動後の MokManager で承認する)
   sudo openssl x509 -in /var/lib/sbctl/keys/db/db.pem -outform DER -out /tmp/db.der
   sudo mokutil --import /tmp/db.der
   ```

## 使い方

この repo (strata) は公開の部品集です。自分の値 (名前・git・hardware など) は、strata を input で読む小さな flake (公開しない) に書きます。
strata を更新しても、自分の flake を書き換え直す必要はありません。組み立ては2つの関数に分かれます。

| 関数 | 単位 | 返すもの |
| --- | --- | --- |
| `lib.mkHome` | ユーザ (home-manager だけ。NixOS でも Ubuntu などでも同じ) | `homeConfigurations.{nixos,genericLinux}`・`apps.<system>.switch` |
| `lib.mkHost` | 機械 (NixOS。OS とハード) | `nixosConfigurations.<hostname>` |

```
strata (この repo)       nixosModules / homeModules / lib.{mkHome,mkHost} / templates.{home,host}
  ^ input
自分の flake (公開しない)  ユーザの flake (templates.home) / 機械の flake (templates.host)
```

次の2つの場面を、同じ部品で組めます。

| 場面 | 持つ flake |
| --- | --- |
| A. Ubuntu などで home だけ使う | ユーザの flake (home) |
| B. NixOS の機械 (自分専用の機械も、ユーザが1人の B) | 管理者が機械の flake (host。`/etc/nixos`)、各ユーザが自分のユーザの flake (home。`~/.dotfile`) |

flakes がまだ有効でなければ、以降の `nix` に `NIX_CONFIG="experimental-features = nix-command flakes"` を付けます。

### A. Ubuntu などで home だけ使う

```sh
# 1. ひな形からユーザの flake を作る
mkdir ~/.dotfile && cd ~/.dotfile
nix flake init -t github:lazyhoge/strata#home

# 2. flake.nix の3つの値 (username・git.name・git.email) を自分のものに書き換える。
#    CHANGE-ME が残っていると、評価が「書き換えてから当てる」という文言で止まる

# 3. home-manager を当てる (NixOS なら nixos、それ以外なら genericLinux を自動で選ぶ)
nix run .#switch
```

Hyprland を使うなら、Ubuntu では `sudo strata-setup-host` を1回打ちます (GPU の初回設定とログイン画面の項目。「[層の間の約束](#層の間の約束-os-の側が用意するもの)」)。

Nix を入れるところから、GPU・zsh・ログイン画面の設定までは「[NixOS 以外 (Ubuntu) で使う](#nixos-以外-ubuntu-で使う)」を見てください。

### B. NixOS の機械

機械の flake は `/etc/nixos` に置き (`sudo nixos-rebuild switch` が引数なしで拾います。`hardware-configuration.nix` は `nixos-generate-config` が元からそこに置きます。
root だけが書けるので、OS を変えられるのは管理者だけです)、管理者が機械を組みます。各ユーザは、自分のユーザの flake (A と同じ。`~/.dotfile`) で home を持ちます。
自分専用の機械も、ユーザが1人の B です。機械の flake と、ユーザの flake は別で、lock も別に持ちます。

```sh
# 管理者: 1. /etc/nixos にひな形から機械の flake を作る (今の configuration.nix は退ける)
cd /etc/nixos
sudo mv configuration.nix configuration.nix.orig
sudo nix flake init -t github:lazyhoge/strata#host
#    hardware-configuration.nix は既にあるので、init は「refusing to overwrite existing file」と言って
#    本物を残す (それでよい。init はこの1件の衝突で失敗を返すが、flake.nix は書けている)

# 2. flake.nix の hostname と users のユーザ名 (CHANGE-ME) を書き換える。
#    users に、この機械にアカウントを作る全員を並べる (admin = true で wheel)。
#    置き換え前の OS のループマウント (snap など) が fileSystems に入っていたら消す。
#    CHANGE-ME が残っていると、評価が止まる

# 3. NixOS を当てる (flake の中の hostname を、今のホスト名から自動で選ぶ。
#    hostname を今のホスト名から変えたときは、初回だけ --flake /etc/nixos#<hostname> を付ける)
sudo nixos-rebuild switch

# ユーザ: 自分のユーザの flake を A の 1・2 で作り、ログインして当てる
nix run .#switch
```

新しいユーザにはパスワードを付けてください (`sudo passwd <username>`。付けるまで GDM からログインできません)。
`lib.mkHost` に `home` を渡すと評価が止まります (ユーザの home は、ユーザの flake が `lib.mkHome` で別に作ります)。

### 更新

更新は2か所です。機械の flake (`/etc/nixos`) とユーザの flake (`~/.dotfile`) は、lock が別なので別々に進めます。

```sh
# 管理者 (NixOS の機械だけ)
cd /etc/nixos
sudo nix flake update strata                 # strata と、strata が lock した nixpkgs などを進める
sudo nixos-rebuild switch

# ユーザ (home)
cd ~/.dotfile
nix flake update strata
nix run .#switch
```

### 追加の設定 (この機械だけ・非公開のもの)

`flake.nix` の `modules` に、モジュールを足します (mkHome は home-manager のモジュール、mkHost は NixOS のモジュール)。
非公開の設定を別の repo に置くなら、その repo を自分の flake の input に足し、`modules = [ inputs.private.homeModules.default ]` のように渡します
(例はひな形のコメント)。部品の option は [部品として使う](#部品として使う) と同じです。
役割の `lib.mkDefault` の値は、`modules` の `strata.<名前>.enable = false;` で1つだけ切れます。

### 新しいソフトを足す

| 足したいもの | 書く場所 |
| --- | --- |
| 自分だけが使うソフト・設定 | ユーザの flake の `modules` に `home.packages = [ pkgs.<名前> ];` (`({ pkgs, ... }: { home.packages = [ pkgs.hello ]; })`) |
| 権限・サービス・グループが要るもの (setcap・systemd のサービス・デバイスなど) | 機械の flake の `modules` (NixOS の設定) |
| ちょっと試すだけ | `nix shell nixpkgs#<名前>` (何も書かない。閉じれば消える) |

### git の扱い

- 自分の flake は、**git に入れなくても動きます** (path の flake)。作ったディレクトリのまま `nix run .#switch` できます
- git に入れるなら、新しいファイル (`hardware-configuration.nix` など) は `git add` しないと flake から見えません
- 名前や hardware が入るので、**公開の場所へ push しないでください**。非公開の remote だけにします

### `lib.mkHome` の引数

`inputs.strata.lib.mkHome { ... }` が返すのは `homeConfigurations.{nixos,genericLinux}`・`apps.<system>.switch` です。

| 引数 | 既定 | 意味 |
| --- | --- | --- |
| `self` | (必須) | 呼ぶ側の flake (`inputs.self`)。`nix run .#switch` が当てる flake を指す |
| `username` | (必須) | ユーザ名 |
| `git` | (必須) | `{ name, email }` |
| `stateVersion` | (必須) | home-manager の `stateVersion`。既定値は持たない (strata の更新で黙って変わらないように) |
| `profile` | `"workstation"` | 役割。`null` なら役割なし (`modules` で部品を自分で選ぶ) |
| `homeDirectory` | `"/home/${username}"` | |
| `system` | `"x86_64-linux"` | |
| `modules` | `[ ]` | 追加の home-manager モジュール |

### `lib.mkHost` の引数

`inputs.strata.lib.mkHost { ... }` が返すのは `nixosConfigurations.<hostname>` です。

| 引数 | 既定 | 意味 |
| --- | --- | --- |
| `self` | (必須) | 呼ぶ側の flake (`inputs.self`) |
| `hostname` | (必須) | ホスト名。`nixosConfigurations` の名前にもなる |
| `hardware` | (必須) | `hardware-configuration.nix` のパス、または NixOS モジュール |
| `stateVersion` | (必須) | NixOS の `system.stateVersion` |
| `users` | (必須) | この機械にアカウントを作るユーザ。`{ alice = { admin = true; }; bob = { }; }` (`admin = true` で wheel。全員が zsh・networkmanager。`strata.wireshark` が有効なら wireshark にも入る) |
| `profile` | `"workstation"` | 役割。`null` なら役割なし |
| `system` | `"x86_64-linux"` | |
| `modules` | `[ ]` | この機械の値と追加の NixOS モジュール (Secure Boot の shim・ESP の位置など) |
| `home` | `null` | 受け取らない。渡すと評価が止まる (ユーザの flake を templates.home で別に作り、`lib.mkHome` を呼ぶ) |

役割 (`profiles/workstation`) は名前や値を受け取らない素のモジュールで、`nixosModules.profile-workstation`・`homeModules.profile-workstation` として出ます。
mkHome・mkHost を使わない人も、自分の `nixosSystem`・`homeManagerConfiguration` から import できます。名前・ホームディレクトリ・git の値・hostName・stateVersion は、mkHome・mkHost が小さなモジュールとして足します。
`strata.secureBootShim` と ESP の位置 (`boot.loader.efi.efiSysMountPoint`) は、役割には含まれません。機械の `modules` に書きます。

### 入口の選び方 (`nix run .#switch`)

`nix run .#switch` は `/etc/NIXOS` があれば `.#nixos` (`strata.hostOs = "nixos"`)、無ければ `.#genericLinux` (`strata.hostOs = "genericLinux"`) を選び、
この flake が lock した home-manager で `home-manager switch --flake <この flake>#<選んだ名前>` を打ちます。追加の引数はそのまま渡します
(例: `nix run .#switch -- -b backup`)。`nix run ~/.dotfile#switch` でも動きます。

- `STRATA_HOST_OS=nixos|genericLinux` で判定を上書きできます。`STRATA_FLAKE=<path>` で当てる flake を手元のディレクトリに替えられます
- 名前を手で選び違えても (genericLinux なのに NixOS、など)、activation が「違う」と分かる文言で止めます

### 日本語入力 (セッションごとに分ける) とフォントの置き場

- 日本語入力は、セッションごとに持つ場所が違います。**GNOME のセッションは OS の側の ibus + mozc** (`strata.gnome`。
  `i18n.inputMethod` の ibus と `ibus-engines.mozc`、全ユーザの既定の入力ソースに mozc)。home-manager を何も当てていないユーザでも、
  ログインした直後から打てます。**Hyprland のセッションは home-manager の fcitx5 + mozc** (`strata.fcitx5`) です。
  OS の側は ibus の環境変数 (`GTK_IM_MODULE=ibus`・`QT_IM_MODULE=ibus`・`XMODIFIERS=@im=ibus`) を全セッションに出しますが、
  Hyprland の入口 (`strata-hyprland-session`) が、そのセッションの中だけ `GTK_IM_MODULE`・`QT_IM_MODULE` を外し、`XMODIFIERS=@im=fcitx` にします
  (`home.sessionVariables` には置きません。GNOME のセッションにも効いてしまうため)。両方を同じ機械で使えます
- GNOME のセッションでは fcitx5 を起動しません (`autostart` は `NotShowIn=GNOME`)。fcitx5 は Hyprland の `exec-once` だけで起動します
- フォントは NixOS (`strata.fonts`。GDM など、ユーザの外で描くものに要る) と home-manager (`homeModules.fonts`) の両方に入れます。
  一覧は `features/fonts/shared.nix` の1か所で、同じ package なので store では重なりません
- home-manager の fcitx5: `profile` の宣言はプロファイルの `etc/xdg/fcitx5` に置き、
  起動のとき `XDG_CONFIG_DIRS` で渡します (NixOS の `/etc/xdg/fcitx5` と同じ形)。home-manager の `i18n.inputMethod.fcitx5.settings` は使いません。
  `~/.config/fcitx5` ごと読み取り専用の symlink になり、fcitx5 が毎回書き戻す `profile` が全部失敗するためです
- 起動は Hyprland の `exec-once` (`strata-fcitx5` が `XDG_CONFIG_DIRS` を足して fcitx5 を起動)。home-manager の `fcitx5-daemon` ユニットは自動起動しません
- switch のたびに、宣言と `~/.config/fcitx5` の中身を照合し、ずれていたら警告します

**全セッションを fcitx5 にそろえる (fcitx5 を NixOS 側へ置く)**: 次の2つを反対にして、NixOS と home-manager を当て直します。
NixOS 側の `strata.fcitx5` が有効なあいだは、GNOME の ibus は使われません (全セッションで fcitx5)。

```nix
# profiles/workstation/nixos.nix
strata.fcitx5.enable = true;   # false から
# profiles/workstation/home.nix
strata.fcitx5.enable = false;          # true から
```

## NixOS 以外 (Ubuntu) で使う

home-manager の設定は同じものを使え、ホストの OS に合わせて自動で切り替わります (`strata.hostOs = "genericLinux"`)。

1. **Nix を入れる** (公式のインストーラ、multi-user):

   ```sh
   sh <(curl -L https://nixos.org/nix/install) --daemon
   ```

2. **flakes を有効にする** (`~/.config/nix/nix.conf`):

   ```
   experimental-features = nix-command flakes
   ```

3. **ユーザの flake を作る。** 「使い方」の「A. Ubuntu などで home だけ使う」の 1・2 と同じ (`username` と git の値を書く)
4. **当てる:**

   ```sh
   cd ~/.dotfile && nix run .#switch
   ```

   既存の `~/.config` のファイルと衝突したら `nix run .#switch -- -b backup` で退避します
5. **OS の側の用意** (sudo で1回): `sudo strata-setup-host`。GPU の初回設定 (`non-nixos-gpu-setup`)・ログイン画面の項目 (`/usr/local/share/wayland-sessions/strata-hyprland.desktop`) とその起動役 (`/usr/local/libexec/strata-hyprland-launch`)・印 (`/etc/strata/host.json`) を置きます。何度打っても同じ結果です。
   sudo が `strata-setup-host` を見つけないときは、switch が出す警告の絶対パスで打ちます。GPU の driver が変わったときも、同じコマンドを打ち直します。
   打つ前に switch すると、「OS の側の印が無い」という警告が出ます (適用は続きます。`strata.strictHostCheck = true` で失敗にできます)
6. **zsh をログインシェルにする:**

   ```sh
   command -v zsh   # home-manager の zsh のパス (~/.nix-profile/bin/zsh か ~/.local/state/nix/profiles/profile/bin/zsh)
   echo "<そのパス>" | sudo tee -a /etc/shells
   chsh -s <そのパス>
   ```

7. **Ubuntu の ibus と fcitx5 が両方動かないようにする。** `im-config -n fcitx5` を打つ (または「言語サポート」の
   キーボード入力メソッドを `fcitx5` か `none` にする)。`~/.xinputrc` の `run_im` が ibus のままだと、`GTK_IM_MODULE` などが ibus を指す。
   GNOME のセッションでは gnome-shell が ibus を使うので、Hyprland のセッションだけ fcitx5 にしたいなら、GNOME 側は触らない。
   Hyprland の入口 (`strata-hyprland-session`) が、そのセッションの中だけ ibus の環境変数を外して `XMODIFIERS=@im=fcitx` にする。
   fcitx5 の起動は Hyprland の `exec-once` (`strata-fcitx5`)

### 持っていけないもの

- **Secure Boot (shim・MOK・lanzaboote):** NixOS の boot の仕組みなので、Ubuntu では要らない (Ubuntu 自身の shim を使う)
- **ログイン画面 (GDM の設定):** Ubuntu のログイン画面に任せる。Hyprland の項目は `strata-setup-host` が足す
- **wireshark の権限:** NixOS の `strata.wireshark` (setcap ラッパと wireshark グループ) は持っていけない。Ubuntu では `apt install wireshark` で
  `dumpcap` の権限を付けるか、`sudo dpkg-reconfigure wireshark-common` で一般ユーザに許可する

## 注意

- **lanzaboote (`lzbt`) は、`\EFI\nixos` の中の知らないファイルを消します。** 手でファイルを置かないでください。
- **lzbt は `\EFI\BOOT\BOOTX64.EFI` を上書きします。** 既存の起動の道 (フォールバックの起動項目) を使っているなら、
  切り替える前に確かめてください。
- 新しい systemd-boot が `switch` で書かれた直後は、次の起動まで shim の次段が古いままのことがあります。
  すぐ追従させるなら `sudo systemctl restart sync-shim-loader` を実行します。
- db 鍵 (`db.key`) が漏れると、その機械の Secure Boot の信頼が崩れます。`pkiBundle` の権限を絞ってください。
- 配布元が shim を更新して、MOK の扱いが変わると、鎖が切れることがあります。初回と shim の更新の後は、すぐ再起動できる状態で試してください。
- ESP が小さいと世代が溜まって溢れます。`configurationLimit` を絞ってあります。
- 不具合があったときに戻る手段 (別の起動媒体など) を用意してから使ってください。

## 試験

試験は3つの層があります。上ほど軽く、下ほど実機に近いです。

| 層 | 確かめる範囲 | 打ち方 | かかる時間 |
| --- | --- | --- | --- |
| 評価の `checks` | NixOS・home-manager の評価、mkHome・mkHost の評価と食い違いの検査、項目・印・`strata-setup-host` の中身 (VM は使わない) | `nix flake check` | 数分 |
| CI の Ubuntu への適用 | ひな形 home・ひな形 host から作った flake を、runner の Ubuntu に実際に当てる (印が無い警告を含む) | push で `.github/workflows/check.yml` が走る | 十数分 |
| VM の試験 (画面つき) | ログイン画面から Hyprland に入れるか、日本語が打てるか、ssh の agent、portal、Hyprland の常駐の unit (下の判定の項目) | 下の2つ | 下を見る |

VM の試験は、どちらも同じ判定 (`tests/session/verify.sh`) を使います。判定の項目は、Hyprland が動く・セッションの種類が wayland・
`SSH_AUTH_SOCK` が `$XDG_RUNTIME_DIR/gcr/ssh`・`ssh-add` が agent と話せる・`hyprland-session.target`・waybar・cliphist・hyprpolkitagent・udiskie が active・
portal の ScreenCast が答える (裏方が無いと 0 が返るので、0 でないことまで見る)・Hyprland の portal の裏方が動く・Hyprspace が載っている・`hyprctl configerrors` が空・失敗したユーザの unit が無い・
日本語が打てる (GTK の入力欄で `nihongo` → 変換 → 確定が「日本語」になる) です。否が1つでもあれば失敗します。

**実機でも同じ判定を打てます。** Hyprland にログインした後、端末で次を打ちます (NixOS でも Ubuntu でも同じ。2つの VM の試験も、この入口を通しています)。
入力欄が1つ開いて、`nihongo` と自動で打たれます (数秒。その間はキーボードに触らないでください)。

```sh
nix run github:lazyhoge/strata#verify-session
```

- **NixOS の VM 試験** (`tests/nixos-session.nix`): `nix build .#test-nixos-session -L`。標準の機械 (役割 workstation・users に alice) を
  `testers.runNixOSTest` で起こし、alice の home (`lib.mkHome` の `homeConfigurations.nixos`) を alice として当てて (印の警告が出ないこと)、
  GDM の自動ログインで Hyprland に入ります。判定のあと、NixOS の側 (`/etc/strata/host.json` に hyprland・項目の Exec が起動役の絶対パス・udisks2 と gcr-ssh-agent が動く) も確かめます。
  描画は加速なし (ソフトウェア)。スクリーンショットは `./result/hyprland.png` に入ります。KVM が要ります。CI では別の job (`vm-test-nixos-session`) で走ります。`nix flake check` では走りません。
- **Ubuntu の VM の試験** (`tests/ubuntu-vm/run.sh`): `nix run .#test-ubuntu-vm -- [--rebuild-base] [--virgl] [--keep]`。Ubuntu 24.04 の VM で、
  この README の「NixOS 以外 (Ubuntu) で使う」の手順をなぞります。手元の作業ツリーの strata (push していない変更を含む) を VM に渡し、
  ひな形 home から flake を作って switch (印が無い警告が出る) → `sudo strata-setup-host` → もう一度 switch (警告が出ない) →
  GDM の自動ログインを `strata-hyprland` にして**再起動** → 判定 → スクリーンショット、の順です。
  - 土台の image (cloud image + デスクトップ版 + Nix) は `${XDG_CACHE_HOME:-~/.cache}/strata-test/base.qcow2` に残して使い回します (`--rebuild-base` で作り直す)。
    試験ごとの変更は、その上の使い捨ての差分 (qcow2 の backing file) に書き、終わったら消します
  - ssh の鍵は毎回作る使い捨てで、転送は 127.0.0.1 の空きポートだけです。窓は出しません (`-display none`)
  - `--virgl` はホストの GPU を使います (`virtio-vga-gl`・`egl-headless`。`screendump` が使えないので VM の中の `grim` で撮ります)
  - 結果 (判定のログ・スクリーンショット・switch のログ) は `${XDG_CACHE_HOME:-~/.cache}/strata-test/last/` に残ります
  - 土台が無い初回は 約 17 分 、土台がある 2 回目からは 約 7〜8 分 かかります。CI には入れません (時間と容量が大きい)

試験の道具は、NixOS の側は nixpkgs の `testers.runNixOSTest`、Ubuntu の側は qemu と cloud-init です。
Debian・Fedora なども試す、CI に載せるといった広がりが要るときは、[nix-vm-test](https://github.com/numtide/nix-vm-test) (NixOS の VM 試験の仕組みで他の配布元の image を試す) が候補です。
今回は、デスクトップ版を入れた重い土台の使い回しと、手元の作業ツリーを渡す形が要るので、qemu を直接使っています。

## 検査

```sh
nix flake check                          # NixOS と home-manager の評価、mkHome・mkHost の評価、gitleaks
```

## ライセンス

MIT (`LICENSE`)。
