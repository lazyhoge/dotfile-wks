# 届き方の一覧

このファイルは評価から作ります (`den-tools/reach.nix`)。手では書きません。
変えるときは `nix run .#gen-den-reach` を打ちます。古いと、検査 `den-reach-up-to-date` が落ちます (`nix flake check`)。
版は載せません (名前の増減だけを見ます)。

見方: 機械の aspect が選んだものは OS の分 (nixos・darwin・os) が、ユーザ・home の aspect が選んだものは home の分 (homeManager) が届きます。
選んだのにその分が無いものは、検査 `den-reach` が落とします (置き場の間違い)。

### 機械 example-host-den (x86_64-linux)

選んだ aspect (includes をたどった全部。den.ful の namespace のもの。関数の includes は中身を見られず 0 個):

| aspect | OS の分 | home の分 | 備考 |
|---|---|---|---|
| `strata/audio` | ○ | - |  |
| `strata/cli-tools` | ○ | - |  |
| `strata/core` | ○ | ○ |  |
| `strata/desktop-gnome` | ○ | - |  |
| `strata/firefox` | ○ | - |  |
| `strata/fonts` | ○ | ○ |  |
| `strata/gnome` | ○ | - |  |
| `strata/hyprland` | ○ | ○ |  |
| `strata/locale-ja` | ○ | - |  |
| `strata/minimal` | - | - | 組 (たどった先で判定) |
| `strata/network-manager` | ○ | - |  |
| `strata/nix-defaults` | ○ | - |  |
| `strata/secure-boot-shim` | ○ | - |  |
| `strata/wireshark` | ○ | - |  |

実際に入った機能 (`<namespace>.<名前>.enable` が true):

- `strata.audio`
- `strata.cliTools`
- `strata.firefox`
- `strata.fonts`
- `strata.gnome`
- `strata.hyprland`
- `strata.localeJa`
- `strata.networkManager`
- `strata.nixDefaults`
- `strata.secureBootShim`
- `strata.wireshark`

実際に入ったパッケージ (`environment.systemPackages`。名前だけで、版は載せない):

- `X11-fonts`
- `accountsservice`
- `acl`
- `adwaita-icon-theme`
- `at-spi2-core`
- `attr`
- `autostart-ibus-daemon`
- `avahi`
- `baobab`
- `bash-interactive`
- `bcache-tools`
- `bind`
- `bluez`
- `bolt`
- `bzip2`
- `colord`
- `coreutils-full`
- `cpio`
- `curl`
- `dbus`
- `dbus-broker`
- `dconf`
- `decibels`
- `diffutils`
- `dleyna`
- `dosfstools`
- `e2fsprogs`
- `efibootmgr`
- `epiphany`
- `evolution-with-plugins`
- `findutils`
- `firefox`
- `fontconfig`
- `fuse`
- `gawk`
- `gdm`
- `geoclue`
- `git`
- `glib`
- `glibc`
- `glibc-locales`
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
- `gnugrep`
- `gnused`
- `gnutar`
- `gst-thumbnailers`
- `gtk+3`
- `gtk3-immodule.cache`
- `gvfs`
- `gzip`
- `hicolor-icon-theme`
- `hostname-debian`
- `ibus-with-plugins`
- `iceauth`
- `iproute2`
- `iptables`
- `iputils`
- `kbd`
- `kexec-tools`
- `kmod`
- `less`
- `libcap`
- `libressl`
- `linux-pam`
- `localsearch`
- `loupe`
- `lvm2`
- `man-db`
- `mkpasswd`
- `modemmanager`
- `mtools`
- `nano`
- `nautilus`
- `ncurses`
- `networkmanager`
- `nix`
- `nix-bash-completions`
- `nix-info`
- `nix-zsh-completions`
- `nixos-background-info`
- `nixos-build-vms`
- `nixos-configuration-reference-manpage`
- `nixos-enter`
- `nixos-firewall-tool`
- `nixos-generate-config`
- `nixos-help`
- `nixos-icons`
- `nixos-install`
- `nixos-manual-html`
- `nixos-option`
- `nixos-rebuild-ng`
- `nixos-version`
- `openresolv`
- `openssh`
- `orca`
- `papers`
- `patch`
- `perl`
- `pipewire`
- `polkit`
- `power-profiles-daemon`
- `procps`
- `rsync`
- `rtkit`
- `rygel`
- `sbsigntool`
- `seahorse`
- `setxkbmap`
- `shadow`
- `shared-mime-info`
- `showtime`
- `simple-scan`
- `snapshot`
- `sound-theme-freedesktop`
- `speech-dispatcher`
- `strace`
- `sudo`
- `sushi`
- `systemd`
- `tecla`
- `texinfo-interactive`
- `time`
- `tinysparql`
- `udisks`
- `upower`
- `util-linux`
- `vim`
- `which`
- `wireplumber`
- `wireshark-qt`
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
- `xwayland`
- `xz`
- `yelp`
- `zsh`
- `zstd`

### 機械 example-host-den のユーザ example-user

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

### 機械 example-host-den-bare (x86_64-linux)

選んだ aspect (includes をたどった全部。den.ful の namespace のもの。関数の includes は中身を見られず 0 個):

| aspect | OS の分 | home の分 | 備考 |
|---|---|---|---|
| `strata/audio` | ○ | - |  |
| `strata/cli-tools` | ○ | - |  |
| `strata/core` | ○ | ○ |  |
| `strata/desktop-gnome` | ○ | - |  |
| `strata/firefox` | ○ | - |  |
| `strata/fonts` | ○ | ○ |  |
| `strata/gnome` | ○ | - |  |
| `strata/locale-ja` | ○ | - |  |
| `strata/minimal` | - | - | 組 (たどった先で判定) |
| `strata/network-manager` | ○ | - |  |
| `strata/nix-defaults` | ○ | - |  |

実際に入った機能 (`<namespace>.<名前>.enable` が true):

- `strata.audio`
- `strata.cliTools`
- `strata.firefox`
- `strata.fonts`
- `strata.gnome`
- `strata.localeJa`
- `strata.networkManager`
- `strata.nixDefaults`

実際に入ったパッケージ (`environment.systemPackages`。名前だけで、版は載せない):

- `X11-fonts`
- `accountsservice`
- `acl`
- `adwaita-icon-theme`
- `at-spi2-core`
- `attr`
- `autostart-ibus-daemon`
- `avahi`
- `baobab`
- `bash-interactive`
- `bcache-tools`
- `bind`
- `bluez`
- `bolt`
- `bzip2`
- `colord`
- `coreutils-full`
- `cpio`
- `curl`
- `dbus`
- `dbus-broker`
- `dconf`
- `decibels`
- `diffutils`
- `dleyna`
- `dosfstools`
- `e2fsprogs`
- `epiphany`
- `evolution-with-plugins`
- `findutils`
- `firefox`
- `fontconfig`
- `fuse`
- `gawk`
- `gdm`
- `geoclue`
- `git`
- `glib`
- `glibc`
- `glibc-locales`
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
- `gnugrep`
- `gnused`
- `gnutar`
- `gst-thumbnailers`
- `gtk+3`
- `gtk3-immodule.cache`
- `gvfs`
- `gzip`
- `hicolor-icon-theme`
- `hostname-debian`
- `ibus-with-plugins`
- `iceauth`
- `iproute2`
- `iptables`
- `iputils`
- `kbd`
- `kexec-tools`
- `kmod`
- `less`
- `libcap`
- `libressl`
- `linux-pam`
- `localsearch`
- `loupe`
- `lvm2`
- `man-db`
- `mkpasswd`
- `modemmanager`
- `mtools`
- `nano`
- `nautilus`
- `ncurses`
- `networkmanager`
- `nix`
- `nix-bash-completions`
- `nix-info`
- `nixos-background-info`
- `nixos-build-vms`
- `nixos-configuration-reference-manpage`
- `nixos-enter`
- `nixos-firewall-tool`
- `nixos-generate-config`
- `nixos-help`
- `nixos-icons`
- `nixos-install`
- `nixos-manual-html`
- `nixos-option`
- `nixos-rebuild-ng`
- `nixos-version`
- `openresolv`
- `openssh`
- `orca`
- `papers`
- `patch`
- `perl`
- `pipewire`
- `polkit`
- `power-profiles-daemon`
- `procps`
- `rsync`
- `rtkit`
- `rygel`
- `seahorse`
- `setxkbmap`
- `shadow`
- `shared-mime-info`
- `showtime`
- `simple-scan`
- `snapshot`
- `sound-theme-freedesktop`
- `speech-dispatcher`
- `strace`
- `sudo`
- `sushi`
- `systemd`
- `tecla`
- `texinfo-interactive`
- `time`
- `tinysparql`
- `udisks`
- `upower`
- `util-linux`
- `vim`
- `which`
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
- `xz`
- `yelp`
- `zstd`

### 機械 example-host-den-bare のユーザ example-user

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
