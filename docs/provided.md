# 組が提供するもの

このファイルは評価から作ります (`docs/provided.nix`)。手では書きません。
変えるときは `nix run .#gen-provided` を打ちます。古いと、検査 `provided-up-to-date` が落ちます (`nix flake check`)。
パッケージの版は載せません (nixpkgs を更新するたびに落ちないように。名前の増減だけを見ます)。

## OS の側 (`strata.lib.mkHost` の `modules` に渡す)

### OS の側: `minimal` (`strata.nixosModules.minimal`)

有効になる部品:

- `strata.cliTools.enable`
- `strata.nixDefaults.enable`

足されるパッケージ (core だけの機械との差。`environment.systemPackages`。名前だけで、版は載せない):

- `git`
- `vim`

主な設定:

| 設定 | 値 |
|---|---|
| ログイン画面 (GDM) | 無効 |
| デスクトップ (GNOME) | 無効 |
| 既定のセッション | (組は決めない) |
| 入力方式 | (なし) |
| ネットワーク (NetworkManager) | 無効 |
| ロケール (`i18n.defaultLocale`) | `en_US.UTF-8` |

足し算で選ぶ部品 (この組に入っていない。機械の flake に書く):

- `strata.audio.enable = true;`
- `strata.fcitx5.enable = true;`
- `strata.firefox.enable = true;`
- `strata.fonts.enable = true;`
- `strata.gnome.enable = true;`
- `strata.hyprland.enable = true;`
- `strata.localeJa.enable = true;`
- `strata.networkManager.enable = true;`
- `strata.secureBootShim.enable = true;`
- `strata.wireshark.enable = true;`


### OS の側: `desktop-gnome` (`strata.nixosModules.desktop-gnome`)

有効になる部品:

- `strata.audio.enable`
- `strata.cliTools.enable`
- `strata.firefox.enable`
- `strata.fonts.enable`
- `strata.gnome.enable`
- `strata.localeJa.enable`
- `strata.networkManager.enable`
- `strata.nixDefaults.enable`

足されるパッケージ (core だけの機械との差。`environment.systemPackages`。名前だけで、版は載せない):

- `X11-fonts`
- `accountsservice`
- `adwaita-icon-theme`
- `at-spi2-core`
- `autostart-ibus-daemon`
- `avahi`
- `baobab`
- `bluez`
- `bolt`
- `colord`
- `dconf`
- `decibels`
- `dleyna`
- `epiphany`
- `evolution-with-plugins`
- `firefox`
- `gdm`
- `geoclue`
- `git`
- `glib`
- `glycin-thumbnailer`
- `gnome-backgrounds`
- `gnome-bluetooth`
- `gnome-browser-connector`
- `gnome-calculator`
- `gnome-calendar`
- `gnome-characters`
- `gnome-clocks`
- `gnome-color-manager`
- `gnome-connections`
- `gnome-console`
- `gnome-contacts`
- `gnome-control-center`
- `gnome-disk-utility`
- `gnome-font-viewer`
- `gnome-initial-setup`
- `gnome-keyring`
- `gnome-logs`
- `gnome-maps`
- `gnome-menus`
- `gnome-music`
- `gnome-online-accounts`
- `gnome-remote-desktop`
- `gnome-session`
- `gnome-settings-daemon`
- `gnome-shell`
- `gnome-system-monitor`
- `gnome-text-editor`
- `gnome-tour`
- `gnome-user-docs`
- `gnome-user-share`
- `gnome-weather`
- `gst-thumbnailers`
- `gtk+3`
- `gtk3-immodule.cache`
- `gvfs`
- `ibus-with-plugins`
- `iceauth`
- `localsearch`
- `loupe`
- `modemmanager`
- `nautilus`
- `networkmanager`
- `nixos-background-info`
- `nixos-icons`
- `orca`
- `papers`
- `pipewire`
- `polkit`
- `power-profiles-daemon`
- `rtkit`
- `rygel`
- `seahorse`
- `setxkbmap`
- `showtime`
- `simple-scan`
- `snapshot`
- `speech-dispatcher`
- `sushi`
- `tecla`
- `tinysparql`
- `udisks`
- `upower`
- `vim`
- `wireplumber`
- `wpa_supplicant`
- `xauth`
- `xdg-desktop-portal`
- `xdg-desktop-portal-gnome`
- `xdg-desktop-portal-gtk`
- `xdg-user-dirs`
- `xdg-user-dirs-gtk`
- `xdg-utils`
- `xf86-input-evdev`
- `xf86-input-libinput`
- `xinput`
- `xlsclients`
- `xorg-server`
- `xprop`
- `xrandr`
- `xrdb`
- `xset`
- `xsetroot`
- `xterm`
- `yelp`

主な設定:

| 設定 | 値 |
|---|---|
| ログイン画面 (GDM) | 有効 |
| デスクトップ (GNOME) | 有効 |
| 既定のセッション | `gnome` |
| 入力方式 | `ibus` |
| ネットワーク (NetworkManager) | 有効 |
| ロケール (`i18n.defaultLocale`) | `ja_JP.UTF-8` |

足し算で選ぶ部品 (この組に入っていない。機械の flake に書く):

- `strata.fcitx5.enable = true;`
- `strata.hyprland.enable = true;`
- `strata.secureBootShim.enable = true;`
- `strata.wireshark.enable = true;`


## home の側 (`strata.lib.mkHome` の `modules` に渡す。評価は `strata.hostOs = "nixos"`)

### home の側: `cli` (`strata.homeModules.cli`)

有効になる部品:

- `strata.devtools.enable`
- `strata.git.enable`
- `strata.shell.enable`
- `strata.ssh.enable`

足されるパッケージ (`home.packages`。名前だけで、版は載せない):

- `bat`
- `btop`
- `direnv`
- `dummy-xdg-mime-dirs1`
- `dummy-xdg-mime-dirs2`
- `eza`
- `fd`
- `fzf`
- `gh`
- `git`
- `glab`
- `hm-session-vars.sh`
- `home-configuration-reference-manpage`
- `home-manager`
- `jq`
- `man-db`
- `neovim`
- `nix-zsh-completions`
- `ripgrep`
- `shared-mime-info`
- `starship`
- `zoxide`
- `zsh`

足し算で選ぶ部品 (この組に入っていない。ユーザの flake に書く):

- `strata.browser.enable = true;`
- `strata.desktopApps.enable = true;`
- `strata.fcitx5.enable = true;`
- `strata.fonts.enable = true;`
- `strata.hyprland.enable = true;`
- `strata.wezterm.enable = true;`


### home の側: `desktop-hyprland` (`strata.homeModules.desktop-hyprland`)

有効になる部品:

- `strata.browser.enable`
- `strata.fcitx5.enable`
- `strata.fonts.enable`
- `strata.hyprland.enable`
- `strata.wezterm.enable`

足されるパッケージ (`home.packages`。名前だけで、版は載せない):

- `adwaita-qt`
- `awww`
- `brightnessctl`
- `cliphist`
- `dummy-fc-dir1`
- `dummy-fc-dir2`
- `dummy-xdg-mime-dirs1`
- `dummy-xdg-mime-dirs2`
- `fcitx5-with-addons`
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
- `kitty`
- `mako`
- `man-db`
- `network-manager-applet`
- `nordzy-cursor-theme`
- `noto-fonts`
- `noto-fonts-cjk-sans`
- `noto-fonts-cjk-serif`
- `noto-fonts-color-emoji`
- `nwg-displays`
- `pamixer`
- `playerctl`
- `qadwaitadecorations`
- `rofi`
- `shared-mime-info`
- `strata-hyprland-session`
- `udev-gothic-nf`
- `vivaldi`
- `waybar`
- `wev`
- `wezterm`
- `wf-recorder`
- `wl-clipboard`
- `xdg-desktop-portal`
- `xdg-desktop-portal-gtk`
- `xdg-desktop-portal-hyprland`
- `xwayland`

足し算で選ぶ部品 (この組に入っていない。ユーザの flake に書く):

- `strata.desktopApps.enable = true;`
- `strata.devtools.enable = true;`
- `strata.git.enable = true;`
- `strata.shell.enable = true;`
- `strata.ssh.enable = true;`

