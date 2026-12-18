# この機械。名前・ユーザ・選ぶ機能を書く (README の「中身の選び方」)。
# `sudo nixos-rebuild switch --flake .#<ホスト名>` で当てる。ホスト名は nixosConfigurations の名前にもなる。
{ den, strata, ... }:
let
  # 2 つの値を自分のものに書き換える (CHANGE-ME のままでは当てられない)
  hostName = "CHANGE-ME"; # nixosConfigurations の名前・ホスト名
  username = "CHANGE-ME"; # この機械にアカウントを作るユーザ (下の strata.users で admin にする)

  system = "x86_64-linux"; # 変えるなら
in
{
  den.hosts.${system}.${hostName} = { };

  den.aspects.${hostName} = {
    includes = [
      # networking.hostName をこの機械の名前にする (den の部品)
      den.batteries.hostname

      # 組。標準は desktop-gnome (GNOME・Firefox・日本語の入力・NetworkManager・git・vim。home-manager を持たない人もすぐ使える。
      # 仕組みと最小の機能 (組 minimal) も入る)。
      # CLI だけの機械 (GUI・NetworkManager・日本語のロケールを入れない) は `strata.minimal` に替える。
      strata.desktop-gnome

      # 足し算で選ぶもの (組には入れていない。外すときは行ごと消す):
      # strata.hyprland   # ログイン画面に Hyprland の項目を足す (中身はユーザの flake の strata.desktop-hyprland)
      # strata.wireshark  # Wireshark と、パケットを取る権限
      #
      # 組から機能を 1 つ外すときは、この aspect の excludes に書く (例: excludes = [ strata.firefox ];)

      # Secure Boot を有効のまま shim と MOK で起動する (shim の写しと MOK の登録は README の「前提」)。使うなら下の
      # boot.loader.systemd-boot の 2 行を消して、下の strata.secureBootShim の 2 行を有効にする
      # strata.secure-boot-shim
    ];

    nixos =
      { pkgs, ... }:
      {
        # /etc/nixos/hardware-configuration.nix (nixos-generate-config が置いたもの)
        imports = [ ../hardware-configuration.nix ];

        # 必須。この機械に NixOS を入れた時点の版 (/etc/nixos/configuration.nix の system.stateVersion)。
        # strata を更新しても黙って変わらない
        system.stateVersion = "26.05";

        # この機械にアカウントを作るユーザ。admin = true で wheel (sudo) に入る。
        # 名前に . を含むとき (例: "a.b") は引用符が要るので、`strata.users."a.b"` と書く
        strata.users.${username}.admin = true;
        # strata.users.bob = { };

        # ブートローダ。Secure Boot の shim を使うなら、次の 2 行を消す
        boot.loader.systemd-boot.enable = true;
        boot.loader.efi.canTouchEfiVariables = true;

        # Secure Boot の shim を使う機械の値。loaderDirs は shim を写した ESP の `EFI/` 直下のディレクトリ、
        # efiSysMountPoint は ESP の場所 (hardware-configuration.nix の fileSystems と揃える):
        # strata.secureBootShim.loaderDirs = [ "nixos-shim" "ubuntu" ];
        # boot.loader.efi.efiSysMountPoint = "/boot/efi";

        # ログインシェルを zsh にする (シェルは機械が NixOS の書き方で決める):
        # programs.zsh.enable = true;
        # users.users.${username}.shell = pkgs.zsh;

        # NixOS の既定のセッションは組が gnome にしている。変えるなら: services.displayManager.defaultSession = "strata-hyprland";
        # その他の例: services.openssh.enable = true;
        # 自分の input (flake.nix の inputs に足したもの) の module を読むなら、このファイルの先頭の引数に inputs を足して:
        # imports = [ ../hardware-configuration.nix inputs.private.nixosModules.default ];
      };
  };
}
