# /etc/nixos/hardware-configuration.nix を、この機械のもので写す (置き換える)。
#   cp /etc/nixos/hardware-configuration.nix ./hardware-configuration.nix
# 置き換え前の OS のループマウント (snap など) が fileSystems に入っていたら消す。
#
# 写すまで NixOS の評価は assertions で止める (評価が通る最小の中身にはしない)。
# 仮の fileSystems のまま `nixos-rebuild switch` すると、起動できない世代を作ってしまうため。
# home-manager だけを使う機械 (NixOS 以外) は、この中身を使わないので写さなくてよい。
{ ... }:
{
  assertions = [
    {
      assertion = false;
      message = "hardware-configuration.nix が未設定: /etc/nixos/hardware-configuration.nix を写してから当てる";
    }
  ];
}
