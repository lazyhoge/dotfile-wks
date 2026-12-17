# 機能 nix-defaults (aspect strata.nix-defaults): nix の gc・auto-optimise-store・trusted-users の既定。
# flakes の有効化だけは仕組み (strata.core) が持つ。OS の分は機械の aspect が選ぶ。
{ lib, ... }:
{
  strata.nix-defaults.nixos = {
    nix = {
      # root として走るので刈れるのは /nix/var/nix/profiles 配下だけ。
      # 単独の home-manager の世代は ~/.local/state/nix/profiles にあり
      # ここでは届かないため、組 cli (den/profiles/cli.nix) 側にも nix.gc を置く。
      # 値は mkDefault なので、利用者は上書きできる。
      gc = {
        automatic = lib.mkDefault true;
        dates = lib.mkDefault "weekly";
        options = lib.mkDefault "--delete-older-than 7d";
      };
      settings = {
        auto-optimise-store = lib.mkDefault true;
        # リスト型なので mkDefault にせず、利用者の値に足し合わせる
        trusted-users = [
          "root"
          "@wheel"
        ];
      };
    };
  };
}
