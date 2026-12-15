{
  description = "Secure Boot を有効のまま shim と MOK で lanzaboote を起動するための NixOS・home-manager の部品集 (hosts/workstation と home/ はその使用例)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs:
    let
      # 各モジュールへは specialArgs / extraSpecialArgs 経由で渡す。
      # ユーザ名・ホスト名・アーキテクチャの直書きはここ 1 箇所だけにする。
      # 自分の機械で使うときは、この2行を自分の名前に書き換える
      # (ホスト名は nixosConfigurations の名前にもなり、`nixos-rebuild --flake .#<ホスト名>` で選ぶ)。
      username = "lazyhoge";
      hostname = "wks-01";
      system = "x86_64-linux";
      pkgs = inputs.nixpkgs.legacyPackages.${system};

      mkHome =
        base:
        inputs.home-manager.lib.homeManagerConfiguration {
          pkgs = import inputs.nixpkgs {
            inherit system;
            config.allowUnfree = true;
          };
          extraSpecialArgs = {
            inherit inputs username;
          };
          modules = [
            ./home
            { lh.base = base; }
          ];
        };

      # `nix run .#switch`: 土台の OS を判定して、合う home-manager の入口を当てる。
      # 判定は /etc/NIXOS の有無 (NixOS が置く印)。LH_BASE=nixos|generic で上書きできる。
      # flake の場所は、いま `nix run` している flake 自身 (inputs.self) を使う。
      # `nix run ~/.dotfile#switch` でも repo の中の `nix run .#switch` でも、別の flake と取り違えず、
      # 評価した中身と当てる中身が一致する (作業ツリーの未 commit の変更も含む)。
      # 手元の可変なディレクトリを使いたいときは LH_FLAKE=<path> で上書きする。
      # home-manager は、この flake が lock した版 (inputs.home-manager) を使う。
      switch = pkgs.writeShellApplication {
        name = "lh-switch";
        runtimeInputs = [ inputs.home-manager.packages.${system}.home-manager ];
        text = ''
          base="''${LH_BASE:-}"
          if [ -z "$base" ]; then
            if [ -e "''${LH_NIXOS_MARKER:-/etc/NIXOS}" ]; then base=nixos; else base=generic; fi
          fi
          case "$base" in
            nixos) name=desktop ;;
            generic) name=generic ;;
            *) echo "LH_BASE は nixos か generic: $base" >&2; exit 1 ;;
          esac
          flake="''${LH_FLAKE:-${inputs.self}}"
          echo "lh-switch: 土台 = $base, 入口 = $flake#$name" >&2
          exec home-manager switch --flake "$flake#$name" "$@"
        '';
      };
    in
    {
      # ------------------------------------------------------------------
      # 部品 (他の人が import して使う)。利用者の specialArgs には頼らない。
      # ------------------------------------------------------------------
      nixosModules = {
        # lanzaboote のモジュールをこの flake の input から一緒に import する包み
        secure-boot-shim = {
          imports = [
            inputs.lanzaboote.nixosModules.lanzaboote
            ./modules/nixos/hardware/secure-boot-shim.nix
          ];
        };
        desktop = ./modules/nixos/desktop;
        apps = ./modules/nixos/apps;
        core = ./modules/nixos/core;
        # 基盤から上位へ。core を先頭に置くことで、リスト型オプションで core の値が先頭に来る。
        default = {
          imports = [
            inputs.self.nixosModules.core
            inputs.self.nixosModules.secure-boot-shim
            inputs.self.nixosModules.desktop
            inputs.self.nixosModules.apps
          ];
        };
      };

      homeModules = {
        shell = ./modules/home/shell.nix;
        git = ./modules/home/git.nix;
        ssh = ./modules/home/ssh.nix;
        develop = ./modules/home/develop.nix;
        wezterm = ./modules/home/wezterm.nix;
        browser = ./modules/home/browser.nix;
        base = ./modules/home/base.nix;
        fonts = ./modules/home/fonts.nix;
        fcitx5 = ./modules/home/fcitx5.nix;
        hyprland = ./modules/home/hyprland;
        dev = {
          imports = [
            inputs.self.homeModules.shell
            inputs.self.homeModules.git
            inputs.self.homeModules.ssh
            inputs.self.homeModules.develop
            inputs.self.homeModules.wezterm
          ];
        };
      };

      # 利用者の立場の試験。部品だけで組み、specialArgs を渡さない。実機では使わない。
      nixosConfigurations.example = inputs.nixpkgs.lib.nixosSystem {
        inherit system;
        modules = [
          inputs.self.nixosModules.default
          {
            networking.hostName = "example";
            system.stateVersion = "26.05";

            # ダミーの hardware (fileSystems と boot の最小限)
            fileSystems."/" = {
              device = "/dev/disk/by-label/nixos";
              fsType = "ext4";
            };
            fileSystems."/boot/efi" = {
              device = "/dev/disk/by-label/ESP";
              fsType = "vfat";
            };
            boot.loader.efi.efiSysMountPoint = "/boot/efi";

            lh = {
              hardware.secureBootShim.enable = true;
              desktop = {
                audio.enable = true;
                fcitx5.enable = true;
                fonts.enable = true;
                gnome.enable = true;
                hyprland.enable = true;
              };
              apps.wireshark.enable = true;
            };

            users.users.example-user.isNormalUser = true;
          }
        ];
      };

      homeConfigurations.example = inputs.home-manager.lib.homeManagerConfiguration {
        pkgs = import inputs.nixpkgs {
          inherit system;
          config.allowUnfree = true;
        };
        modules = [
          inputs.self.homeModules.dev
          inputs.self.homeModules.hyprland
          inputs.self.homeModules.browser
          {
            home = {
              username = "example-user";
              homeDirectory = "/home/example-user";
              stateVersion = "26.05";
            };
            programs.git.settings.user = {
              name = "Example User";
              email = "user@example.invalid";
            };
          }
        ];
      };

      # ------------------------------------------------------------------
      # この repo の作者の機械 (hosts/workstation と home/)。名前は先頭の username・hostname (上の部品を使う)
      # ------------------------------------------------------------------
      nixosConfigurations.${hostname} = inputs.nixpkgs.lib.nixosSystem {
        inherit system;
        modules = [ ./hosts/workstation ];
        specialArgs = {
          inherit inputs username hostname;
        };
      };

      # 単独の home-manager。NixOS の switch とは別に当てる。
      # 中身の部品は同じで、違いは lh.base (土台の OS) だけ。
      #   desktop: NixOS の上。 generic: Ubuntu など NixOS 以外の上。
      # どちらを選ぶかは `nix run .#switch` が /etc/NIXOS で自動で決める。
      homeConfigurations = {
        desktop = mkHome "nixos";
        generic = mkHome "generic";
      };

      apps.${system}.switch = {
        type = "app";
        program = inputs.nixpkgs.lib.getExe switch;
      };

      checks.${system} = {
        # toplevel の評価だけを確かめる (ビルドはしない)。
        # drvPath の文字列から依存の記録を外し、評価した結果だけを強制する。
        eval-host =
          let
            drvPath =
              builtins.unsafeDiscardStringContext
                inputs.self.nixosConfigurations.${hostname}.config.system.build.toplevel.drvPath;
          in
          pkgs.runCommand "eval-host" { } ''
            echo ${drvPath} > $out
          '';

        eval-example =
          let
            drvPath = builtins.unsafeDiscardStringContext inputs.self.nixosConfigurations.example.config.system.build.toplevel.drvPath;
          in
          pkgs.runCommand "eval-example" { } ''
            echo ${drvPath} > $out
          '';

        eval-home-example =
          let
            drvPath = builtins.unsafeDiscardStringContext inputs.self.homeConfigurations.example.activationPackage.drvPath;
          in
          pkgs.runCommand "eval-home-example" { } ''
            echo ${drvPath} > $out
          '';

        eval-home-desktop =
          let
            drvPath = builtins.unsafeDiscardStringContext inputs.self.homeConfigurations.desktop.activationPackage.drvPath;
          in
          pkgs.runCommand "eval-home-desktop" { } ''
            echo ${drvPath} > $out
          '';

        eval-home-generic =
          let
            drvPath = builtins.unsafeDiscardStringContext inputs.self.homeConfigurations.generic.activationPackage.drvPath;
          in
          pkgs.runCommand "eval-home-generic" { } ''
            echo ${drvPath} > $out
          '';

        # ログイン画面から起動される Hyprland (NixOS の sessionPackages) と、
        # home-manager が設定・portal を結び付ける Hyprland (finalPackage) が同じ実体であること。
        # 食い違うと、起動するバイナリと portal・プラグインの版が合わなくなる。
        # 評価時に比べ、違えば評価が落ちる。
        hyprland-same-package =
          let
            lib = inputs.nixpkgs.lib;
            sessionHyprland =
              lib.findFirst (p: (p.name or "") == "hyprland-session")
                (throw "${hostname} の displayManager.sessionPackages に hyprland が無い")
                inputs.self.nixosConfigurations.${hostname}.config.services.displayManager.sessionPackages;
            sessionHyprlandPkg = sessionHyprland.hyprland;
            homeHyprland =
              inputs.self.homeConfigurations.desktop.config.wayland.windowManager.hyprland.finalPackage;
            same = sessionHyprlandPkg.outPath == homeHyprland.outPath;
          in
          if same then
            pkgs.runCommand "hyprland-same-package" { } ''
              echo ${builtins.unsafeDiscardStringContext sessionHyprlandPkg.outPath} > $out
            ''
          else
            throw "Hyprland が食い違う: NixOS のセッション = ${sessionHyprlandPkg.outPath}, home-manager = ${homeHyprland.outPath}";

        # repo の中身を走査して、秘密情報らしい文字列が無いことを確かめる。
        gitleaks = pkgs.runCommand "gitleaks" { nativeBuildInputs = [ pkgs.gitleaks ]; } ''
          export HOME=$TMPDIR
          gitleaks dir --no-banner --redact --verbose ${inputs.self}
          touch $out
        '';
      };

      formatter.${system} = pkgs.nixfmt;
    };
}
