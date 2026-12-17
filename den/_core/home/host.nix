# 約束の home の側の口 (内部の option)。中身が自分で足す。仕組みは機能の名前を知らない。
#   requires      この home が OS の側に用意を求める機能の名前。root でしか用意できないものだけ、自分の名前を足す
#   provisioners  NixOS 以外 (strata.hostOs = genericLinux) で、root が機能を用意する手順のシェルの断片。
#                 名前は requires の名前と同じ。`$sessions` (ログイン画面の項目の置き先)・`$libexec` (起動役の置き先) が使える
# 読む側: 適用の時点の検査 (den/_core/home/host-os.nix)・NixOS 以外の設定コマンド (den/_core/home/setup-host.nix)。
# 約束の正本は den/_core/contract.nix。
{ lib, ... }:
{
  options.strata.host.requires = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [ ];
    internal = true;
    description = "この home が OS の側に用意を求める機能の名前 (各機能が自分で足す)";
  };

  options.strata.host.provisioners = lib.mkOption {
    type = lib.types.attrsOf lib.types.lines;
    default = { };
    internal = true;
    description = ''
      NixOS 以外で、root が機能を用意する手順 (シェルの断片。機能の名前ごと)。
      strata-setup-host が、requires の名前の順に流す。genericLinux で、requires にあるのに無い名前があると評価が止まる。
    '';
  };
}
