# 機械の flake (NixOS)。strata (公開の repo) を読み、この機械の名前・hardware・ユーザ・追加のモジュールだけを持つ。
# nixpkgs・home-manager は strata の input をそのまま使う (lock を二重にしない)。
# 更新は `nix flake update strata`。この flake は公開しない。
#
# 共有の機械なら、各ユーザは自分の flake (templates.home) を別に持つ。
# 自分専用の機械なら、下の home を足すと、同じ lock で自分の home も一緒に組める。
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

      # /etc/nixos/hardware-configuration.nix の写し
      hardware = ./hardware-configuration.nix;

      # 必須。この機械に NixOS を入れた時点の版 (/etc/nixos/configuration.nix の system.stateVersion)。
      # strata を更新しても黙って変わらない
      stateVersion = "26.05";

      # profile = "workstation";   # 既定。null なら役割なし
      # system = "x86_64-linux";   # 既定。変えるなら

      # この機械の値と追加のモジュール
      modules = [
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

        # その他の例:
        #   { services.openssh.enable = true; }
        #   inputs.private.nixosModules.default
      ];

      # 自分専用の機械なら、自分の home もここに足せる (同じ lock で homeConfigurations と switch も返る)。
      # username は users に居ること。名前は mkHome と同じ (templates.home を見る)。
      # home = {
      #   username = "CHANGE-ME";
      #   git = {
      #     name = "CHANGE-ME";
      #     email = "CHANGE-ME";
      #   };
      #   stateVersion = "26.05";
      #   modules = [ ];
      # };
    };
}
