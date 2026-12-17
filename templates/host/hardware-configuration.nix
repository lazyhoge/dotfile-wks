# 機械の flake を /etc/nixos に置くとき (README の B)、このファイルは使われない (nix flake init は、そこに元からある本物を上書きしない)。
# 別の場所に置くときは、この機械のもので写す (置き換える)。
#   cp /etc/nixos/hardware-configuration.nix ./hardware-configuration.nix
# 置き換え前の OS のループマウント (snap など) が fileSystems に入っていたら消す。
#
# 写すまで NixOS の評価は assertions で止める (評価が通る最小の中身にはしない)。
# 仮の fileSystems のまま `nixos-rebuild switch` すると、起動できない世代を作ってしまうため。
{ ... }:
{
  assertions = [
    {
      assertion = false;
      message = "hardware-configuration.nix が未設定: /etc/nixos/hardware-configuration.nix を写してから当てる";
    }
  ];
}
