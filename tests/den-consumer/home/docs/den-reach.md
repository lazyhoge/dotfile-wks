# 届き方の一覧

このファイルは評価から作ります (`den-tools/reach.nix`)。手では書きません。
変えるときは `nix run .#gen-den-reach` を打ちます。古いと、検査 `den-reach-up-to-date` が落ちます (`nix flake check`)。
版は載せません (名前の増減だけを見ます)。

見方: 機械の aspect が選んだものは OS の分 (nixos・darwin・os) が、ユーザ・home の aspect が選んだものは home の分 (homeManager) が届きます。
選んだのにその分が無いものは、検査 `den-reach` が落とします (置き場の間違い)。

### home example-user@example-host-den (x86_64-linux)

選んだ aspect (includes をたどった全部。den.ful の namespace のもの。関数の includes は中身を見られず 0 個):

| aspect | OS の分 | home の分 | 備考 |
|---|---|---|---|
| `strata/browser` | - | ○ |  |
| `strata/cli` | - | ○ |  |
| `strata/core` | ○ | ○ |  |
| `strata/desktop-apps` | - | ○ |  |
| `strata/desktop-hyprland` | - | ○ |  |
| `strata/devtools` | - | ○ |  |
| `strata/fcitx5` | ○ | ○ |  |
| `strata/fonts` | ○ | ○ |  |
| `strata/git` | - | ○ |  |
| `strata/hyprland` | ○ | ○ |  |
| `strata/shell` | - | ○ |  |
| `strata/ssh` | - | ○ |  |
| `strata/wezterm` | - | ○ |  |

実際に入った機能 (`<namespace>.<名前>.enable` が true):

- `strata.browser`
- `strata.desktopApps`
- `strata.devtools`
- `strata.fcitx5`
- `strata.fonts`
- `strata.git`
- `strata.hyprland`
- `strata.shell`
- `strata.ssh`
- `strata.wezterm`

実際に入ったパッケージ (`home.packages`。名前だけで、版は載せない):

- `adwaita-qt`
- `awww`
- `bat`
- `brightnessctl`
- `btop`
- `cliphist`
- `direnv`
- `drawio`
- `dummy-fc-dir1`
- `dummy-fc-dir2`
- `dummy-xdg-mime-dirs1`
- `dummy-xdg-mime-dirs2`
- `eza`
- `fcitx5-with-addons`
- `fd`
- `fzf`
- `gh`
- `git`
- `glab`
- `gnome-themes-extra`
- `grimblast`
- `gtk2-immodule.cache`
- `gtk3-immodule.cache`
- `hm-session-vars.sh`
- `home-configuration-reference-manpage`
- `home-manager`
- `hyprland`
- `hyprpicker`
- `index.theme`
- `jq`
- `kitty`
- `mako`
- `man-db`
- `neovim`
- `network-manager-applet`
- `nix-zsh-completions`
- `nordzy-cursor-theme`
- `noto-fonts`
- `noto-fonts-cjk-sans`
- `noto-fonts-cjk-serif`
- `noto-fonts-color-emoji`
- `nwg-displays`
- `pamixer`
- `playerctl`
- `qadwaitadecorations`
- `remmina`
- `ripgrep`
- `rofi`
- `shared-mime-info`
- `starship`
- `strata-hyprland-session`
- `udev-gothic-nf`
- `vivaldi`
- `vscode`
- `waybar`
- `wev`
- `wezterm`
- `wf-recorder`
- `wl-clipboard`
- `xdg-desktop-portal`
- `xdg-desktop-portal-gtk`
- `xdg-desktop-portal-hyprland`
- `xwayland`
- `zoxide`
- `zsh`

### home example-user@example-private (x86_64-linux)

選んだ aspect (includes をたどった全部。den.ful の namespace のもの。関数の includes は中身を見られず 0 個):

| aspect | OS の分 | home の分 | 備考 |
|---|---|---|---|
| `mine/greeting` | - | ○ |  |
| `strata/browser` | - | ○ |  |
| `strata/cli` | - | ○ |  |
| `strata/core` | ○ | ○ |  |
| `strata/desktop-apps` | - | ○ |  |
| `strata/desktop-hyprland` | - | ○ |  |
| `strata/devtools` | - | ○ |  |
| `strata/fcitx5` | ○ | ○ |  |
| `strata/fonts` | ○ | ○ |  |
| `strata/git` | - | ○ |  |
| `strata/hyprland` | ○ | ○ |  |
| `strata/shell` | - | ○ |  |
| `strata/ssh` | - | ○ |  |
| `strata/wezterm` | - | ○ |  |

実際に入った機能 (`<namespace>.<名前>.enable` が true):

- `strata.browser`
- `strata.desktopApps`
- `strata.devtools`
- `strata.fcitx5`
- `strata.fonts`
- `strata.git`
- `strata.hyprland`
- `strata.shell`
- `strata.ssh`
- `strata.wezterm`

実際に入ったパッケージ (`home.packages`。名前だけで、版は載せない):

- `adwaita-qt`
- `awww`
- `bat`
- `brightnessctl`
- `btop`
- `cliphist`
- `direnv`
- `drawio`
- `dummy-fc-dir1`
- `dummy-fc-dir2`
- `dummy-xdg-mime-dirs1`
- `dummy-xdg-mime-dirs2`
- `eza`
- `fcitx5-with-addons`
- `fd`
- `fzf`
- `gh`
- `git`
- `glab`
- `gnome-themes-extra`
- `grimblast`
- `gtk2-immodule.cache`
- `gtk3-immodule.cache`
- `hm-session-vars.sh`
- `home-configuration-reference-manpage`
- `home-manager`
- `hyprland`
- `hyprpicker`
- `index.theme`
- `jq`
- `kitty`
- `mako`
- `man-db`
- `neovim`
- `network-manager-applet`
- `nix-zsh-completions`
- `nordzy-cursor-theme`
- `noto-fonts`
- `noto-fonts-cjk-sans`
- `noto-fonts-cjk-serif`
- `noto-fonts-color-emoji`
- `nwg-displays`
- `pamixer`
- `playerctl`
- `qadwaitadecorations`
- `remmina`
- `ripgrep`
- `rofi`
- `shared-mime-info`
- `starship`
- `strata-hyprland-session`
- `udev-gothic-nf`
- `vivaldi`
- `vscode`
- `waybar`
- `wev`
- `wezterm`
- `wf-recorder`
- `wl-clipboard`
- `xdg-desktop-portal`
- `xdg-desktop-portal-gtk`
- `xdg-desktop-portal-hyprland`
- `xwayland`
- `zoxide`
- `zsh`

### home example-user@example-ubuntu (x86_64-linux)

選んだ aspect (includes をたどった全部。den.ful の namespace のもの。関数の includes は中身を見られず 0 個):

| aspect | OS の分 | home の分 | 備考 |
|---|---|---|---|
| `strata/browser` | - | ○ |  |
| `strata/cli` | - | ○ |  |
| `strata/core` | ○ | ○ |  |
| `strata/desktop-apps` | - | ○ |  |
| `strata/desktop-hyprland` | - | ○ |  |
| `strata/devtools` | - | ○ |  |
| `strata/fcitx5` | ○ | ○ |  |
| `strata/fonts` | ○ | ○ |  |
| `strata/git` | - | ○ |  |
| `strata/hyprland` | ○ | ○ |  |
| `strata/shell` | - | ○ |  |
| `strata/ssh` | - | ○ |  |
| `strata/wezterm` | - | ○ |  |

実際に入った機能 (`<namespace>.<名前>.enable` が true):

- `strata.browser`
- `strata.desktopApps`
- `strata.devtools`
- `strata.fcitx5`
- `strata.fonts`
- `strata.git`
- `strata.hyprland`
- `strata.shell`
- `strata.ssh`
- `strata.wezterm`

実際に入ったパッケージ (`home.packages`。名前だけで、版は載せない):

- `adwaita-qt`
- `awww`
- `bat`
- `brightnessctl`
- `btop`
- `cliphist`
- `direnv`
- `drawio`
- `dummy-fc-dir1`
- `dummy-fc-dir2`
- `dummy-xdg-mime-dirs1`
- `dummy-xdg-mime-dirs2`
- `eza`
- `fcitx5-with-addons`
- `fd`
- `fzf`
- `gh`
- `git`
- `glab`
- `gnome-themes-extra`
- `grimblast`
- `gtk2-immodule.cache`
- `gtk3-immodule.cache`
- `hm-session-vars.sh`
- `home-configuration-reference-manpage`
- `home-manager`
- `hyprland`
- `hyprpicker`
- `index.theme`
- `jq`
- `kitty`
- `mako`
- `man-db`
- `neovim`
- `network-manager-applet`
- `nix-zsh-completions`
- `non-nixos-gpu`
- `nordzy-cursor-theme`
- `noto-fonts`
- `noto-fonts-cjk-sans`
- `noto-fonts-cjk-serif`
- `noto-fonts-color-emoji`
- `nwg-displays`
- `pamixer`
- `playerctl`
- `qadwaitadecorations`
- `remmina`
- `ripgrep`
- `rofi`
- `shared-mime-info`
- `starship`
- `strata-hyprland-session`
- `strata-setup-host`
- `udev-gothic-nf`
- `vivaldi`
- `vscode`
- `waybar`
- `wev`
- `wezterm`
- `wf-recorder`
- `wl-clipboard`
- `xdg-desktop-portal`
- `xdg-desktop-portal-gtk`
- `xdg-desktop-portal-hyprland`
- `xwayland`
- `zoxide`
- `zsh`
