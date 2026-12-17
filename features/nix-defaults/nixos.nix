# nix の掃除・信頼するユーザなどの既定。flakes の有効化だけは仕組み (core/nixos/nix.nix) が持つ。
{ config, lib, ... }:
{
  options.strata.nixDefaults.enable = lib.mkEnableOption "nix の gc・auto-optimise-store・trusted-users の既定";

  config = lib.mkIf config.strata.nixDefaults.enable {
    nix = {
      # root として走るので刈れるのは /nix/var/nix/profiles 配下だけ。
      # 単独の home-manager の世代は ~/.local/state/nix/profiles にあり
      # ここでは届かないため、profiles/home/cli.nix 側にも nix.gc を置く。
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
