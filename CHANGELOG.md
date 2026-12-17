# 変更履歴

利用者の flake を壊す変更と、挙動が変わる変更を書きます。新しいものが上です。
版の tag はまだ付けていません (実機での確認の後に付けます)。

## 未リリース

### 壊す変更 (dotfile-wks からの移行)

- repo の名前が `dotfile-wks` から `strata` に変わりました。input は `github:lazyhoge/strata` です
- option の名前空間が `lh.*` から `strata.*` に変わりました。機能の名前は NixOS と home で同じです (`lh.desktop.hyprland.enable` → `strata.hyprland.enable` など)。旧い名前の互換はありません
- `lib.mkMachine` と `templates.machine` は無くなりました。ユーザの単位の `lib.mkHome` (`templates.home`) と、機械の単位の `lib.mkHost` (`templates.host`) に分かれました
- `homeConfigurations.generic` は `homeConfigurations.genericLinux` に、`lh.base` は `strata.hostOs` (`nixos`・`genericLinux`) に変わりました
- 役割 (`profiles/workstation`) は、Secure Boot の shim・ESP の場所・ブートローダを持たなくなりました。機械の flake の `modules` に書きます (ひな形 `host` に例があります)
- NixOS の側は Hyprland の本体を持たなくなりました。ログイン画面の項目 (`strata-hyprland`) は、利用者の home の現在の世代の Hyprland を起動します。home を当てていない利用者は、この項目から入れません
- `homeModules.develop` は `devtools` (CLI) と `desktop-apps` (GUI) に分かれました
- `lib.mkHost` は `home` を受け取らなくなりました (渡すと評価が止まる)。自分専用の NixOS 機 (場面 C) は無くなり、NixOS の機械は B (機械の flake を `/etc/nixos` に、ユーザの flake を `~/.dotfile` に) に揃いました。評価の時点の検査 (home が頼る機能が OS の側で無効・fcitx5 が両方で有効) は無くなり、前者は適用の時点の印の検査が残ります。更新は機械の flake とユーザの flake の2か所です

- 日本語入力の持ち方が変わりました。GNOME のセッションは OS の側の ibus + mozc (`strata.gnome` が有効にし、全ユーザの入力ソースに mozc を入れる)、Hyprland のセッションは home の側の fcitx5 + mozc です。「OS の側と home の側のどちらか一方だけ」の約束は要りません。home の fcitx5 は GNOME のセッションで起動しなくなりました (`NotShowIn=GNOME`)。Hyprland の入口 (`strata-hyprland-session`) は、そのセッションの中だけ `GTK_IM_MODULE`・`QT_IM_MODULE` を外し `XMODIFIERS=@im=fcitx` にします

### 足したもの

- 層の間の約束の検査: OS の側の印 (`/etc/strata/host.json`) と、適用の時点の検査
- NixOS 以外の OS の側の用意を1コマンドで置く `strata-setup-host` (GPU の初回設定・ログイン画面の項目・印)。Ubuntu でも Hyprland にログイン画面から入れます
- home の機能がすべて `strata.<機能>.enable` で切れます
- 画面つきの試験: `nix build .#test-nixos-session` (NixOS の VM)・`nix run .#test-ubuntu-vm` (Ubuntu の VM)・`nix run .#verify-session` (実機)
- 権限の確認の常駐 (hyprpolkitagent) と portal の窓口・裏方を、home の側が持ちます

### 直したもの

- ログイン画面の項目の `Exec` に引用符があると、GDM が Hyprland を起動せずに既定のセッションへ落ちる
- ユーザの systemd が動いたまま home を初めて当てて Hyprland に入ると、portal の裏方が見つからない (home を当てるたびに、ユーザの D-Bus に登録を読み直させます)
- 機械のひな形で、名前に `.` を含むユーザ名が書けない
