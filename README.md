# dotfile-wks

開発用の NixOS 機 (hosts/workstation と home/) の設定と、他の人が使える部品 (NixOS・home-manager のモジュール) です。
部品の使い方は「部品として使う」を見てください。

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
    dotfile-wks = {
      url = "github:lazyhoge/dotfile-wks";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, home-manager, dotfile-wks, ... }: {
    nixosConfigurations.my-host = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        ./hardware-configuration.nix
        dotfile-wks.nixosModules.secure-boot-shim   # lanzaboote も一緒に入る
        dotfile-wks.nixosModules.desktop
        home-manager.nixosModules.home-manager
        {
          networking.hostName = "my-host";
          system.stateVersion = "26.05";

          # ESP の場所は機械に合わせる
          boot.loader.efi.efiSysMountPoint = "/boot/efi";
          lh.hardware.secureBootShim = {
            enable = true;
            loaderDirs = [ "nixos-shim" ];
          };
          lh.desktop = {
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
              imports = [ dotfile-wks.homeModules.dev ];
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

単独の home-manager (`homeManagerConfiguration`) で使うなら、`modules = [ dotfile-wks.homeModules.dev { ... } ]` とします。
VS Code (`homeModules.develop`) は unfree なので、`pkgs` を `config.allowUnfree = true` で作るか、
NixOS モジュール経由 (`useGlobalPkgs`) なら NixOS 側で許可してください (`nixosModules.core` は `allowUnfree` を既定で許可します)。

### NixOS の部品

| 部品 | 中身 |
| --- | --- |
| `nixosModules.secure-boot-shim` | `lh.hardware.secureBootShim` と、この flake の input の lanzaboote のモジュール |
| `nixosModules.desktop` | `lh.desktop.{audio,fcitx5,fonts,gnome,hyprland}` (GNOME・Hyprland のログイン画面の項目・fcitx5 + mozc・フォント・PipeWire) |
| `nixosModules.apps` | `lh.apps.wireshark` (Wireshark とパケットを取る権限) |
| `nixosModules.core` | locale (日本語)・タイムゾーン (Asia/Tokyo)・gc・NetworkManager・flakes の有効化 |
| `nixosModules.default` | 上の4つをまとめたもの |

- `core` の値は flakes の有効化と `trusted-users` (リスト型で、利用者の値に足し合わさる) を除いて `lib.mkDefault` です。利用者の設定で上書きできます
- `desktop` は import しただけでは何も有効になりません。`lh.desktop.*.enable` で選びます
- `apps` も同じで、`lh.apps.*.enable` で選びます。`lh.apps.wireshark` は wireshark グループを作るだけなので、使うユーザを `users.users.<name>.extraGroups = [ "wireshark" ]` に入れてください

オプション:

| オプション | 既定 | 意味 |
| --- | --- | --- |
| `lh.hardware.secureBootShim.enable` | `false` | 有効にする |
| `lh.hardware.secureBootShim.loaderDirs` | `[ "nixos-shim" ]` | shim を写した `EFI/` 直下のディレクトリ |
| `lh.hardware.secureBootShim.pkiBundle` | `"/var/lib/sbctl"` | lanzaboote の鍵の置き場 |
| `lh.hardware.secureBootShim.configurationLimit` | `5` | ESP に残す世代数 |
| `lh.desktop.audio.enable` | `false` | PipeWire |
| `lh.desktop.fcitx5.enable` | `false` | fcitx5 + mozc |
| `lh.desktop.fonts.enable` | `false` | Noto CJK + UDEV Gothic |
| `lh.desktop.gnome.enable` | `false` | GNOME + GDM |
| `lh.desktop.hyprland.enable` | `false` | ログイン画面のセッション一覧に Hyprland (nixpkgs 版) を載せる。中身は home-manager 側。GNOME と併存でき、GDM のセッション選択で切り替える |
| `lh.apps.wireshark.enable` | `false` | Wireshark (GUI) と、パケットを取る権限 (dumpcap の setcap ラッパと wireshark グループ) |

### secure-boot-shim の前提

この部品は次を行いません。先に済ませてください (手順は下の「前提」)。

1. 配布元 (Ubuntu など) の `shimx64.efi` を ESP の `EFI/<loaderDirs の各名前>/` に写す
2. lanzaboote の db 鍵を作り、MOK に登録する (`mokutil --import`)

### home-manager の部品

| 部品 | 中身 |
| --- | --- |
| `homeModules.shell` | zsh (補完・色付け・履歴検索)・fzf・eza・starship |
| `homeModules.git` | `programs.git` の共通の設定。**名前とメールは含まない** (利用者が `programs.git.settings.user` で設定)。`lh.git.signingKey` に公開鍵のパスを入れると SSH 署名を有効にする (既定は署名しない) |
| `homeModules.ssh` | `programs.ssh` の共通の設定 (`AddKeysToAgent`・github.com のみ)。agent は GNOME の gcr-ssh-agent を使い、`SSH_AUTH_SOCK` を zsh にも届ける |
| `homeModules.develop` | VS Code と拡張 (direnv を含む)・direnv (nix-direnv)・glab・drawio・remmina・端末の道具 (ripgrep・fd・bat・jq・btop・gh・zoxide)・neovim (`EDITOR`・`vi`・`vim`)。wireshark は NixOS 側 (`lh.apps.wireshark`) |
| `homeModules.wezterm` | WezTerm (日本語フォント) |
| `homeModules.hyprland` | Hyprland のデスクトップ一式 (waybar・rofi・mako・cliphist・udiskie・カーソル・テーマ・portal・fcitx5 の宣言との照合) |
| `homeModules.browser` | Vivaldi (Wayland ネイティブ・fcitx5 で日本語入力。unfree) |
| `homeModules.base` | `lh.base` (`nixos` か `generic`)。`generic` (Ubuntu など NixOS 以外) では `targets.genericLinux` と GPU の設定を有効にし、どちらでも、`lh.base` と実際の OS が食い違うと activation で止める |
| `homeModules.fonts` | フォント (Noto CJK + UDEV Gothic) と既定のフォント。一覧は NixOS の `lh.desktop.fonts` と共通 (`modules/shared/fonts.nix`) |
| `homeModules.fcitx5` | `lh.fcitx5.enable`。fcitx5 + mozc を home-manager 側に置く。NixOS の `lh.desktop.fcitx5` とはどちらか一方だけ有効にする |
| `homeModules.dev` | shell・git・ssh・develop・wezterm をまとめたもの (デスクトップには依存しない。hyprland・browser は含まない) |

### Hyprland

`lh.desktop.hyprland.enable = true` (NixOS) と `homeModules.hyprland` (home-manager) で入ります。

- **NixOS は「この機械で Hyprland にログインできる」ことだけ**を持ちます (`services.displayManager.sessionPackages` と、GNOME が無くても要る `hardware.graphics`・polkit・XWayland・dconf)。`programs.hyprland` は使いません
- **デスクトップの中身は home-manager** が持ちます。Hyprland 本体の設定・portal (`xdg-desktop-portal-hyprland` と `-gtk`)・waybar などです。portal は home-manager の `xdg.portal` が `~/.nix-profile` に置き、`NIX_XDG_DESKTOP_PORTAL_DIR` (systemd のユーザの環境) で指します
- 両方とも同じ nixpkgs の `hyprland` を使います。食い違わないことは `nix flake check` の `hyprland-same-package` が確かめます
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

### ssh と git の署名

`homeModules.ssh` は github.com だけを書いた ssh の設定で、私的なホストは含みません。
agent は NixOS の `services.gnome.gcr-ssh-agent` (GNOME と一緒に有効になる。無い構成では自分で有効にする) を使い、
`programs.ssh.startAgent` は有効にしません (同時には有効にできません)。

`homeModules.git` の `lh.git.signingKey` に公開鍵のパスを入れると、コミットに SSH 署名を付けます (home/ では `~/.ssh/id_ed25519.pub`)。
鍵はリポジトリに置かず、**機械で最初に作ります**。

```sh
ssh-keygen -t ed25519 -C <この機械の名前>
# 公開鍵 (~/.ssh/id_ed25519.pub) を GitHub / GitLab に登録する
# (認証用の鍵と、署名用の鍵 (Signing Key) の両方に登録する)
home-manager switch --flake ~/.dotfile#desktop   # allowed_signers が鍵から作られる
```

- 鍵が無いうちは、`lh.git.signingKey` を入れていると **commit が署名で落ちます** (`No such file` など)。
  回避は、鍵を作るまで `git -c commit.gpgsign=false commit ...` で打つか、`home/default.nix` の `lh.git.signingKey` を消す (署名しない) ことです
- `allowed_signers` (`~/.config/git/allowed_signers`) は home-manager の適用時に公開鍵から作ります。鍵を作る前に適用した場合は、作ったあとにもう一度適用してください

### direnv・glab・端末の道具

`homeModules.develop` は direnv (nix-direnv 付き。zsh への組み込みは home-manager の既定) と glab (GitLab の CLI) を入れます。
`.envrc` に `use flake` と書いて `direnv allow` します。
VS Code には direnv の拡張 (`mkhl.direnv`) も入ります。端末の道具として ripgrep・fd・bat・jq・btop・gh・zoxide (zsh に組み込み)・neovim (`EDITOR`、`vi`・`vim` の別名) も入ります。drawio と remmina も入り、Wireshark は NixOS の `lh.apps.wireshark` で入れます。

### 試験

`nix flake check` は、部品だけで組んだ `nixosConfigurations.example` と `homeConfigurations.example`
(`specialArgs` なし、ダミーの hardware と仮のユーザ) の評価を通します。実機では使いません。

## 作者の機械 (hosts/workstation と home/)

以降は、上の部品を使った作者の機械の設定と、その手順です。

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
flake.nix                                  nixosModules / homeModules (部品) / nixosConfigurations.{<hostname>,example} / homeConfigurations.{desktop,generic,example} / apps.switch / checks
hosts/workstation/                         機械の設定 (lh.* の有効化・ユーザ)。ホスト名は flake.nix の hostname
  hardware-configuration.nix               仮のもの (下の手順で機械のものに差し替える)
modules/nixos/
  core/                                    全ホスト共通の土台 (locale・nix・NetworkManager)。nixosModules.core
  hardware/secure-boot-shim.nix            lh.hardware.secureBootShim (shim + MOK + lanzaboote)
  desktop/                                 lh.desktop.{audio,fcitx5,fonts,gnome,hyprland}.enable
  apps/                                    lh.apps.wireshark.enable
modules/home/                              部品 homeModules の実体 (shell・git・ssh・develop・wezterm・browser・base・fonts・fcitx5・hyprland/)
modules/shared/                            NixOS と home-manager が同じ値を読む定義 (fonts.nix・fcitx5-settings.nix)
home/                                      単独の home-manager の入口 (git の名前とメール・署名の鍵)。ユーザ名は flake.nix の username
.github/workflows/check.yml                CI (nix flake check と gitleaks)
```

`lh.hardware.secureBootShim` のオプション:

| オプション | 既定 | 意味 |
| --- | --- | --- |
| `enable` | `false` | 有効にする |
| `loaderDirs` | `[ "nixos-shim" ]` | shim を写した `EFI/` 直下のディレクトリ。`"ubuntu"` などは利用者が足す |
| `pkiBundle` | `"/var/lib/sbctl"` | lanzaboote の鍵の置き場 |
| `configurationLimit` | `5` | ESP に残す世代数 |

ESP の場所は `boot.loader.efi.efiSysMountPoint` (この機械では `/boot/efi`) で決めます。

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

```sh
# 1. clone する
git clone https://github.com/lazyhoge/dotfile-wks ~/.dotfile

# 1-b. 名前を自分のものに変える。直すのは次の2か所だけ
#   flake.nix の先頭:              username = "..."; と hostname = "...";
#   home/default.nix:              programs.git.settings.user の name と email
#   (ディレクトリ名に人やホストの名前は入っていないので、変えるのはこの2か所だけ)
#   変えたファイルは git が追跡しているので、commit しなくても flake から見える

# 2. 仮の hardware-configuration.nix を、機械のもので差し替える。
#    置き換え前の OS のループマウント (snap など) が fileSystems に入っていたら消す
diff /etc/nixos/hardware-configuration.nix ~/.dotfile/hosts/workstation/hardware-configuration.nix
cp /etc/nixos/hardware-configuration.nix ~/.dotfile/hosts/workstation/hardware-configuration.nix

# 3. NixOS を当てる (flakes がまだ有効でなければ NIX_CONFIG="experimental-features = nix-command flakes" を付ける)
nixos-rebuild switch --flake ~/.dotfile#<hostname> --sudo   # <hostname> は flake.nix の hostname の値

# 4. home-manager (初回も以後も、これ1つ。NixOS なら desktop、それ以外なら generic を自動で選ぶ)
cd ~/.dotfile && nix run .#switch
```

git の名前とメールは `home/default.nix` にあります (メールは仮の値)。
新しいユーザにはパスワードを付けてください (`sudo passwd <username>`。付けるまで GDM からログインできません)。

### 更新

`nix flake update` を実行し、`flake.lock` の差分を commit します (tarball の配布はしません)。

### 入口の選び方 (`nix run .#switch`)

`nix run .#switch` は `/etc/NIXOS` があれば `.#desktop` (`lh.base = "nixos"`)、無ければ `.#generic` (`lh.base = "generic"`) を選び、
この flake が lock した home-manager で `home-manager switch --flake <この flake>#<選んだ名前>` を打ちます。追加の引数はそのまま渡します
(例: `nix run .#switch -- -b backup`)。`nix run ~/.dotfile#switch` でも動きます。

- `LH_BASE=nixos|generic` で判定を上書きできます。`LH_FLAKE=<path>` で当てる flake を手元のディレクトリに替えられます
- 名前を手で選び違えても (generic なのに NixOS、など)、activation が「違う」と分かる文言で止めます

### fcitx5 と フォントの置き場 (試し)

- フォントは NixOS (`lh.desktop.fonts`。GDM など、ユーザの外で描くものに要る) と home-manager (`homeModules.fonts`) の両方に入れます。
  一覧は `modules/shared/fonts.nix` の1か所で、同じ package なので store では重なりません
- fcitx5 は home-manager (`lh.fcitx5.enable`) に試しに移してあります。`profile` の宣言はプロファイルの `etc/xdg/fcitx5` に置き、
  起動のとき `XDG_CONFIG_DIRS` で渡します (NixOS の `/etc/xdg/fcitx5` と同じ形)。home-manager の `i18n.inputMethod.fcitx5.settings` は使いません。
  `~/.config/fcitx5` ごと読み取り専用の symlink になり、fcitx5 が毎回書き戻す `profile` が全部失敗するためです
- 起動は Hyprland の `exec-once` のまま (`lh-fcitx5` が `XDG_CONFIG_DIRS` を足して fcitx5 を起動)。home-manager の `fcitx5-daemon` ユニットは自動起動しません
- switch のたびに、宣言と `~/.config/fcitx5` の中身を照合し、ずれていたら警告します

**fcitx5 を NixOS 側へ戻す**: 次の2つを反対にして、NixOS と home-manager を当て直します。

```nix
# hosts/workstation/default.nix
lh.desktop.fcitx5.enable = true;   # false から
# home/default.nix
lh.fcitx5.enable = false;          # true から
```

(NixOS 側の `i18n.inputMethod.enable = false` の上書きは、`lh.desktop.fcitx5.enable` に連動して外れます。)

## NixOS 以外 (Ubuntu) で使う

home-manager の設定は同じものを使え、土台の OS に合わせて自動で切り替わります (`lh.base = "generic"`)。

1. **Nix を入れる** (公式のインストーラ、multi-user):

   ```sh
   sh <(curl -L https://nixos.org/nix/install) --daemon
   ```

2. **flakes を有効にする** (`~/.config/nix/nix.conf`):

   ```
   experimental-features = nix-command flakes
   ```

3. **clone して名前を変える。** 「使い方」の 1・1-b と同じ (`flake.nix` の `username`、`home/default.nix` の git の名前とメール)。
   NixOS 用の `hostname`・`hosts/` は使わない
4. **当てる:**

   ```sh
   cd ~/.dotfile && nix run .#switch
   ```

   既存の `~/.config` のファイルと衝突したら `nix run .#switch -- -b backup` で退避します
5. **GPU の初回設定** (sudo で1回)。switch の最後に home-manager が `non-nixos-gpu-setup` を使う指示を出すので、そのとおりに打つ
   (GPU の driver が変わったときも、同じ指示が出る)
6. **zsh をログインシェルにする:**

   ```sh
   command -v zsh   # home-manager の zsh のパス (~/.nix-profile/bin/zsh か ~/.local/state/nix/profiles/profile/bin/zsh)
   echo "<そのパス>" | sudo tee -a /etc/shells
   chsh -s <そのパス>
   ```

7. **Hyprland をログイン画面に出す。** `/usr/share/wayland-sessions/hyprland.desktop` を作る
   (Exec は home-manager の profile の `start-hyprland`。パスは `command -v start-hyprland` で確かめる):

   ```ini
   [Desktop Entry]
   Name=Hyprland
   Comment=home-manager の Hyprland
   Exec=/home/<username>/.nix-profile/bin/start-hyprland
   Type=Application
   ```

8. **Ubuntu の ibus と fcitx5 が両方動かないようにする。** `im-config -n fcitx5` を打つ (または「言語サポート」の
   キーボード入力メソッドを `fcitx5` か `none` にする)。`~/.xinputrc` の `run_im` が ibus のままだと、`GTK_IM_MODULE` などが ibus を指す。
   GNOME のセッションでは gnome-shell が ibus を使うので、Hyprland のセッションだけ fcitx5 にしたいなら、GNOME 側は触らない。
   fcitx5 の起動は Hyprland の `exec-once` (`lh-fcitx5`)

### 持っていけないもの

- **Secure Boot (shim・MOK・lanzaboote):** NixOS の boot の仕組みなので、Ubuntu では要らない (Ubuntu 自身の shim を使う)
- **ログイン画面 (GDM の設定):** Ubuntu のログイン画面に任せる。Hyprland の項目だけ上の手順で足す
- **wireshark の権限:** NixOS の `lh.apps.wireshark` (setcap ラッパと wireshark グループ) は持っていけない。Ubuntu では `apt install wireshark` で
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

## 検査

```sh
nix flake check                          # NixOS と home-manager の評価、gitleaks
```

## ライセンス

MIT (`LICENSE`)。
