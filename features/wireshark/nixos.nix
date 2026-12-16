{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.lh.apps.wireshark;
in
{
  options.lh.apps.wireshark.enable =
    lib.mkEnableOption "Wireshark (GUI) と、パケットを取る権限 (wireshark グループ)";

  config = lib.mkIf cfg.enable {
    # パケットを取る dumpcap は setcap 付きのラッパ (security.wrappers) が要り、これは
    # NixOS 側でしか置けない。home-manager の home.packages に wireshark を入れると
    # 権限の無い実体が二重に並ぶので、home 側には入れない。
    # GUI を含む pkgs.wireshark を指定する (既定は CLI のみの wireshark-cli)。
    programs.wireshark = {
      enable = true;
      package = pkgs.wireshark;
    };

    # 取る権限は wireshark グループの利用者だけに与える。
    # グループへの追加は利用者の側 (profiles/<名前>/nixos.nix の users.users.<name>.extraGroups) で行う。
  };
}
