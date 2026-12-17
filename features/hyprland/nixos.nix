{
  config,
  lib,
  ...
}:
let
  cfg = config.strata.hyprland;
  shared = import ./shared.nix;
in
{
  # 約束の口 (strata.host.provides・strata.sessionEntries) は仕組み (core/nixos) が持つ。単独で import されても足りるように読む
  imports = [
    ../../core/nixos/host.nix
    ../../core/nixos/session-entries.nix
  ];

  options.strata.hyprland.enable = lib.mkEnableOption "Hyprland をログイン画面のセッション一覧に載せる (中身は home-manager の homeModules.hyprland)";

  config = lib.mkIf cfg.enable {
    # 役割分担:
    #   NixOS (ここ)        : 「この機械で Hyprland にログインできる」ことだけ。
    #                         ログイン画面 (GDM など) の項目と、デスクトップが頼るシステムの常駐。
    #   home-manager        : Hyprland 本体・portal・環境変数など「デスクトップの中身」
    #                         (features/hyprland/home、homeModules.hyprland)。
    #
    # ログイン画面の項目は版を持たない (core/session-entry.nix。ここは名前を宣言するだけで、項目は core が作る)。
    # ユーザの home-manager の現在の世代の strata-hyprland-session を起動するだけなので、
    # Hyprland の版はユーザの home が決め、NixOS の側の Hyprland と食い違うことが無い。
    # (nixpkgs の hyprland.desktop を写す形は、home と OS の版の一致を検査で守る必要があった)
    # ユーザの home が strata.hyprland を有効にしていないと、この項目を選んでもログインできない。
    # その食い違いは、home の適用の時点の検査 (strata.host.requires) が知らせる。
    #
    # programs.hyprland.enable は使わない。それは hyprland 本体のほか portal
    # (xdg-desktop-portal-hyprland / -gtk) までシステム側に入れ、home-manager の portal と
    # 二重になるため。
    strata.sessionEntries.hyprland = {
      inherit (shared) displayName desktopNames;
    };
    # 約束: この機械の OS の側が Hyprland のログインを用意した (印 /etc/strata/host.json に載る)
    strata.host.provides.hyprland = true;

    # programs.hyprland (nixos/modules/programs/wayland/{hyprland,wayland-session}.nix) が
    # 暗黙に入れていた前提のうち、GNOME が無い利用者でも要るもの。
    # GNOME 側が同じ値を立てていても衝突しないよう mkDefault で置く。
    hardware.graphics.enable = lib.mkDefault true;
    security.polkit.enable = lib.mkDefault true; # 権限の確認ダイアログ (udiskie・NetworkManager など) の相手
    programs.xwayland.enable = lib.mkDefault true; # X11 のアプリ (Hyprland 本体の enableXWayland の既定と合わせる)
    programs.dconf.enable = lib.mkDefault true; # GTK アプリの設定の保存先 (home-manager の dconf も要る)

    # home のデスクトップが頼るシステムの常駐。これまでは GNOME を有効にした副作用で入っていた。
    services.udisks2.enable = lib.mkDefault true; # udiskie (USB メモリなどの自動マウント) の相手
    services.gnome.gcr-ssh-agent.enable = lib.mkDefault true; # ssh の agent の受付 (/run/user/<uid>/gcr/ssh)

    # portal (xdg-desktop-portal-hyprland / -gtk) もここでは置かない。home-manager が
    # systemd.user.packages (features/hyprland/home/portal.nix) で持つ。
  };
}
