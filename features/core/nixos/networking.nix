{ lib, ... }:
{
  # 全ホスト共通の土台。hostName のようなホスト固有値は
  # ここではなく profiles/<名前>/nixos.nix に置く。
  networking.networkmanager.enable = lib.mkDefault true;
}
