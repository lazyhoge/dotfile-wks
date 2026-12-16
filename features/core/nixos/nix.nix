{ lib, ... }:
{
  nix = {
    # root として走るので刈れるのは /nix/var/nix/profiles 配下だけ。
    # 単独の home-manager の世代は ~/.local/state/nix/profiles にあり
    # ここでは届かないため、profiles/workstation/home.nix 側にも nix.gc を置く。
    # 値は mkDefault なので、利用者は上書きできる。
    gc = {
      automatic = lib.mkDefault true;
      dates = lib.mkDefault "weekly";
      options = lib.mkDefault "--delete-older-than 7d";
    };
    settings = {
      auto-optimise-store = lib.mkDefault true;
      # flakes の有効化は押しつける (リスト型なので利用者の値と足し合わさる)
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      # リスト型なので mkDefault にせず、利用者の値に足し合わせる
      trusted-users = [
        "root"
        "@wheel"
      ];
    };
  };

  # 単独の home-manager 側の unfree (vscode など) は、利用者の homeConfigurations の pkgs で許可する
  nixpkgs.config.allowUnfree = lib.mkDefault true;
}
