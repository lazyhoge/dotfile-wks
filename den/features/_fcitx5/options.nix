# fcitx5 の値の口の宣言だけの module (home-manager)。書く側 (den/features/fcitx5.nix の home の分) と、
# 読む側 (den/features/_hyprland/home の fcitx5 の照合・exec-once) の両方が imports する。
# 同じファイルを両方が imports しても、module system が 1 つにまとめる。
{ lib, ... }:
{
  options.strata.fcitx5 = {
    declaredDir = lib.mkOption {
      type = lib.types.str;
      default = "/etc/xdg/fcitx5";
      description = "宣言の置き場。hyprland の照合が、~/.config 側と比べる相手。NixOS 側の宣言なら /etc/xdg/fcitx5。";
    };

    command = lib.mkOption {
      type = lib.types.str;
      default = "fcitx5";
      description = "Hyprland の exec-once が打つ起動コマンド。";
    };
  };
}
