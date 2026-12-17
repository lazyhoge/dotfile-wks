{ lib, ... }:
{
  # 全ホスト共通の設定。hostName のようなホスト固有値は
  # ここではなく機械の flake (lib.mkHost) が足す。
  networking.networkmanager.enable = lib.mkDefault true;
}
