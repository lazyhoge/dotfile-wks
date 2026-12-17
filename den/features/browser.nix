# 機能 browser (aspect strata.browser): ブラウザ (vivaldi)。home の分はユーザの aspect が選ぶ。
{
  strata.browser.homeManager =
    { pkgs, ... }:
    {
      # ブラウザ。Hyprland の $mainMod, B と BROWSER (den/features/_hyprland/home) が指す。
      # vivaldi のラッパは NIXOS_OZONE_WL を見ないので、Wayland ネイティブ起動を引数で明示する。
      # XWayland のままだと fcitx5 (waylandFrontend = true) に繋がらず日本語入力に切り替えられない。
      # hint=auto にしておけば WAYLAND_DISPLAY が無い環境では X11 に戻る。
      # unfree なので、利用者の nixpkgs で allowUnfree が要る。
      home.packages = [
        (pkgs.vivaldi.override {
          commandLineArgs = "--ozone-platform-hint=auto --enable-wayland-ime=true";
        })
      ];
    };
}
