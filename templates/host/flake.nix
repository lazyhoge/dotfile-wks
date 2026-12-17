# 機械の flake (NixOS)。strata (公開の repo) を読み、この機械の名前・hardware・ユーザ・追加のモジュールだけを持つ。
# nixpkgs・home-manager は strata の input をそのまま使う (lock を二重にしない)。
# 更新は `nix flake update strata`。この flake は公開しない。
#
# この flake は /etc/nixos に置く (`sudo nixos-rebuild switch` が引数なしで拾う。hardware-configuration.nix は
# nixos-generate-config が元からそこに置く)。ユーザの home は、各ユーザが templates.home でユーザの flake (~/.dotfile) を別に作る。
{
  inputs = {
    strata.url = "github:lazyhoge/strata";

    # 非公開の input を足すときの例 (自分の設定を別の repo に置く場合):
    # private.url = "git+ssh://git@example.invalid/me/private-config";
    # private.inputs.nixpkgs.follows = "strata/nixpkgs";
  };

  outputs =
    inputs:
    inputs.strata.lib.mkHost {
      self = inputs.self;

      # 2つの値を自分のものに書き換える (CHANGE-ME のままでは当てられない)
      hostname = "CHANGE-ME"; # nixosConfigurations の名前。`nixos-rebuild --flake .#<hostname>` で選ぶ
      users = {
        # この機械にアカウントを作るユーザ。admin = true で wheel (sudo) に入る。
        # 名前に . を含むとき (例: "a.b") は引用符が要るので、引用符つきで書いてある
        "CHANGE-ME" = {
          admin = true;
        };
        # bob = { };
      };

      # /etc/nixos/hardware-configuration.nix (nixos-generate-config が置いたもの)
      hardware = ./hardware-configuration.nix;

      # 必須。この機械に NixOS を入れた時点の版 (/etc/nixos/configuration.nix の system.stateVersion)。
      # strata を更新しても黙って変わらない
      stateVersion = "26.05";

      # system = "x86_64-linux";   # 既定。変えるなら

      # 中身 (部品・組) と、この機械の値と追加のモジュール。mkHost が自分で読むのは仕組み (core) と hardware と modules だけ
      modules = [
        # 組。標準は desktop-gnome (GNOME・Firefox・日本語の入力・NetworkManager・git・vim。home-manager を持たない人もすぐ使える)。
        # CLI だけの機械 (GUI・NetworkManager・日本語のロケールを入れない) は `inputs.strata.nixosModules.minimal` に替える。
        # 組の上に `strata.<部品>.enable = true/false` を足して、部品を足し引きできる (README の「中身の選び方」)
        inputs.strata.nixosModules.desktop-gnome

        # 足し算で選ぶもの (組には入れていない):
        #   { strata.hyprland.enable = true; }   # ログイン画面に Hyprland の項目を足す (中身はユーザの flake の desktop-hyprland)
        #   { strata.wireshark.enable = true; }  # Wireshark と、パケットを取る権限
        # ログインシェルを zsh にする (シェルは機械の flake が NixOS の書き方で決める):
        #   ({ pkgs, ... }: { programs.zsh.enable = true; users.users."<ユーザ名>".shell = pkgs.zsh; })

        # ブートローダ。Secure Boot の shim を使うなら、次の2行を消して下の shim の設定にする
        {
          boot.loader.systemd-boot.enable = true;
          boot.loader.efi.canTouchEfiVariables = true;
        }

        # Secure Boot を有効のまま shim と MOK で起動する例 (shim の写しと MOK の登録は README の「前提」)。
        # loaderDirs は shim を写した ESP の `EFI/` 直下のディレクトリ、efiSysMountPoint は ESP の場所
        # (hardware-configuration.nix の fileSystems と揃える):
        #   {
        #     strata.secureBootShim = {
        #       enable = true;
        #       loaderDirs = [ "nixos-shim" "ubuntu" ];
        #     };
        #     boot.loader.efi.efiSysMountPoint = "/boot/efi";
        #   }

        # NixOS の既定のセッションは組が gnome にしている。変えるなら: { services.displayManager.defaultSession = "strata-hyprland"; }
        # その他の例:
        #   { services.openssh.enable = true; }
        #   inputs.private.nixosModules.default
      ];
    };
}
