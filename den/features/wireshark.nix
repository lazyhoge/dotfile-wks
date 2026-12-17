# 機能 wireshark (aspect strata.wireshark): Wireshark (GUI) と、パケットを取る権限 (wireshark グループ)。
# strata.users は仕組み (strata.core) が宣言する。OS の分は機械の aspect が選ぶ。
{ lib, ... }:
{
  strata.wireshark.nixos =
    { config, pkgs, ... }:
    {
      # パケットを取る dumpcap は setcap 付きのラッパ (security.wrappers) が要り、これは
      # NixOS 側でしか置けない。home-manager の home.packages に wireshark を入れると
      # 権限の無い実体が二重に並ぶので、home 側には入れない。
      # GUI を含む pkgs.wireshark を指定する (既定は CLI のみの wireshark-cli)。
      programs.wireshark = {
        enable = true;
        package = pkgs.wireshark;
      };

      # 取る権限は wireshark グループの利用者だけに与える。
      # strata.users (この機械にアカウントを作るユーザ) の全員をグループに入れる。
      # strata.users を使わない機械は、users.users.<name>.extraGroups = [ "wireshark" ] で入れる。
      users.users = lib.genAttrs (lib.attrNames config.strata.users) (_: {
        extraGroups = [ "wireshark" ];
      });
    };
}
