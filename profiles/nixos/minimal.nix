# 組 minimal (NixOS): CLI だけで足りる機械。nixosModules.minimal として出る。
# 部品 (nixosModules.default) を読み、有効にする部品を並べるだけ。GUI・NetworkManager・日本語のロケール・zsh は入れない。
# ホスト名・stateVersion・ユーザ・hardware・Secure Boot の値は機械の側 (lib.mkHost) が決める。
# 利用者は `strata.<部品>.enable = true/false` を足せる。ログインシェルを zsh にするなら、機械の flake に
# `programs.zsh.enable = true; users.users.<名前>.shell = pkgs.zsh;` と書く。
{ lib, ... }:
{
  strata = {
    nixDefaults.enable = lib.mkDefault true;
    cliTools.enable = lib.mkDefault true;
  };
}
