# dotfile-wks

wks-01 (開発用の NixOS 機) の設定と、他の人が使える部品 (NixOS・home-manager のモジュール) です。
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
| `nixosModules.desktop` | `lh.desktop.{audio,fcitx5,fonts,gnome,hyprland}` (GNOME・Hyprland・fcitx5 + mozc・フォント・PipeWire) |
| `nixosModules.core` | locale (日本語)・タイムゾーン (Asia/Tokyo)・gc・NetworkManager・flakes の有効化 |
| `nixosModules.default` | 上の3つをまとめたもの |

- `core` の値は flakes の有効化と `trusted-users` (リスト型で、利用者の値に足し合わさる) を除いて `lib.mkDefault` です。利用者の設定で上書きできます
- `desktop` は import しただけでは何も有効になりません。`lh.desktop.*.enable` で選びます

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
| `lh.desktop.hyprland.enable` | `false` | Hyprland (nixpkgs 版)。GNOME と併存でき、GDM のセッション選択で切り替える |

### secure-boot-shim の前提

この部品は次を行いません。先に済ませてください (手順は下の「前提」)。

1. 配布元 (Ubuntu など) の `shimx64.efi` を ESP の `EFI/<loaderDirs の各名前>/` に写す
2. lanzaboote の db 鍵を作り、MOK に登録する (`mokutil --import`)

### home-manager の部品

| 部品 | 中身 |
| --- | --- |
| `homeModules.shell` | zsh (補完・色付け・履歴検索)・fzf・eza・starship |
| `homeModules.git` | `programs.git` の共通の設定。**名前とメールは含まない** (利用者が `programs.git.settings.user` で設定) |
| `homeModules.develop` | VS Code と拡張・direnv (nix-direnv)・glab (GitLab の CLI) |
| `homeModules.wezterm` | WezTerm (日本語フォント) |
| `homeModules.hyprland` | Hyprland のデスクトップ一式 (waybar・rofi・mako・cliphist・udiskie・カーソル・テーマ・portal・fcitx5 の宣言との照合) |
| `homeModules.browser` | Vivaldi (Wayland ネイティブ・fcitx5 で日本語入力。unfree) |
| `homeModules.dev` | shell・git・develop・wezterm をまとめたもの (デスクトップには依存しない。hyprland・browser は含まない) |

### Hyprland

`lh.desktop.hyprland.enable = true` (NixOS) と `homeModules.hyprland` (home-manager) で入ります。GNOME は残るので、
ログイン画面 (GDM) の歯車でセッションを `Hyprland` に切り替えてください。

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

### direnv・glab

`homeModules.develop` は direnv (nix-direnv 付き。zsh への組み込みは home-manager の既定) と glab (GitLab の CLI) を入れます。
`.envrc` に `use flake` と書いて `direnv allow` します。

### 試験

`nix flake check` は、部品だけで組んだ `nixosConfigurations.example` と `homeConfigurations.example`
(`specialArgs` なし、ダミーの hardware と仮のユーザ) の評価を通します。実機では使いません。

## wks-01 (この repo の作者の機械の例)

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
flake.nix                                  nixosModules / homeModules (部品) / nixosConfigurations.{wks-01,example} / homeConfigurations.{desktop,example} / checks
hosts/wks-01/                         ホスト固有の値と、lh.* の有効化
  hardware-configuration.nix               仮のもの (下の手順で機械のものに差し替える)
modules/nixos/
  core/                                    全ホスト共通の土台 (locale・nix・NetworkManager)。nixosModules.core
  hardware/secure-boot-shim.nix            lh.hardware.secureBootShim (shim + MOK + lanzaboote)
  desktop/                                 lh.desktop.{audio,fcitx5,fonts,gnome,hyprland}.enable
users/lazyhoge/                          単独の home-manager (lazyhoge の名前とメール) と、部品 homeModules の実体 (programs/ と desktop/hyprland/)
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
# 1. clone する (URL は公開先のもの)
git clone <URL> ~/.dotfile

# 2. 仮の hardware-configuration.nix を、機械のもので差し替える。
#    置き換え前の OS のループマウント (snap など) が fileSystems に入っていたら消す
diff /etc/nixos/hardware-configuration.nix ~/.dotfile/hosts/wks-01/hardware-configuration.nix
cp /etc/nixos/hardware-configuration.nix ~/.dotfile/hosts/wks-01/hardware-configuration.nix

# 3. NixOS を当てる (flakes がまだ有効でなければ NIX_CONFIG="experimental-features = nix-command flakes" を付ける)
nixos-rebuild switch --flake ~/.dotfile#wks-01 --sudo

# 4. 初回の home-manager
nix run home-manager/release-26.05 -- switch --flake ~/.dotfile#desktop

# 5. 以後の home-manager
home-manager switch --flake ~/.dotfile#desktop
```

git の名前とメールは `users/lazyhoge/default.nix` にあります (メールは仮の値)。
新しいユーザにはパスワードを付けてください (`sudo passwd lazyhoge`。付けるまで GDM からログインできません)。

### 更新

`nix flake update` を実行し、`flake.lock` の差分を commit します (tarball の配布はしません)。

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
