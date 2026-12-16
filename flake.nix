{
  description = "strata: NixOS・home-manager の部品集 (Secure Boot を有効のまま shim と MOK で lanzaboote を起動する部品を含む。profiles/workstation はその使用例)";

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
      # この repo 自身の既定の名前 (評価の試験と見本のため)。自分の機械は、機械ごとの flake
      # (templates.machine) で、これらの代わりに自分の値を lib.mkMachine へ渡す (README の「使い方」)。
      # 移行が済むまでの間、この repo を clone して、この2行を書き換える従来の使い方も動く
      # (ホスト名は nixosConfigurations の名前にもなり、`nixos-rebuild --flake .#<ホスト名>` で選ぶ)。
      username = "lazyhoge";
      hostname = "wks-01";
      system = "x86_64-linux";
      pkgs = inputs.nixpkgs.legacyPackages.${system};

      # 機械ごとの flake と同じ入口 (lib.mkMachine) で、この repo の標準の機械を組む。
      # 名前・git の値・hardware は評価の試験と見本のための仮の値。
      machine = inputs.self.lib.mkMachine {
        self = inputs.self;
        inherit username hostname system;
        git = {
          name = "lazyhoge";
          email = "lazyhoge@users.noreply.github.com";
        };
        hardware = ./tests/fixtures/hardware-configuration.nix;
      };

      # 利用者の立場の試験。部品だけで組み、specialArgs を渡さない。実機では使わない。
      exampleNixos = inputs.nixpkgs.lib.nixosSystem {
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

            strata = {
              secureBootShim.enable = true;
              audio.enable = true;
              fcitx5.enable = true;
              fonts.enable = true;
              gnome.enable = true;
              hyprland.enable = true;
              wireshark.enable = true;
            };

            users.users.example-user.isNormalUser = true;
          }
        ];
      };

      exampleHome = inputs.home-manager.lib.homeManagerConfiguration {
        pkgs = import inputs.nixpkgs {
          inherit system;
          config.allowUnfree = true;
        };
        modules = [
          inputs.self.homeModules.shell
          inputs.self.homeModules.git
          inputs.self.homeModules.ssh
          inputs.self.homeModules.desktop-apps
          inputs.self.homeModules.devtools
          inputs.self.homeModules.wezterm
          inputs.self.homeModules.hyprland
          inputs.self.homeModules.browser
          inputs.self.homeModules.host-os
          inputs.self.homeModules.fonts
          {
            home = {
              username = "example-user";
              homeDirectory = "/home/example-user";
              stateVersion = "26.05";
            };
            strata.hostOs = "genericLinux";
            programs.git.settings.user = {
              name = "Example User";
              email = "user@example.invalid";
            };
          }
        ];
      };
    in
    {
      # 機械ごとの flake が呼ぶ組み立ての関数 (lib/default.nix)
      lib = import ./lib inputs;

      templates = {
        machine = {
          path = ./templates/machine;
          description = "機械ごとの flake (strata を読み、名前・hardware・追加のモジュールだけを持つ)";
        };
        default = inputs.self.templates.machine;
      };

      # ------------------------------------------------------------------
      # 部品 (他の人が import して使う)。利用者の specialArgs には頼らない。
      # ------------------------------------------------------------------
      nixosModules = {
        # lanzaboote のモジュールをこの flake の input から一緒に import する包み
        secure-boot-shim = {
          imports = [
            inputs.lanzaboote.nixosModules.lanzaboote
            ./features/secure-boot-shim/nixos.nix
          ];
        };
        # 機能の部品は包み ({ imports = [ ... ]; }) を通して出す。包みを通すと読み込みの深さが
        # secure-boot-shim と揃い、リスト型の option の並び (生成物の中身の順) が変わらない。
        core = ./features/core/nixos;
        audio = {
          imports = [ ./features/audio/nixos.nix ];
        };
        fcitx5 = {
          imports = [ ./features/fcitx5/nixos.nix ];
        };
        fonts = {
          imports = [ ./features/fonts/nixos.nix ];
        };
        gnome = {
          imports = [ ./features/gnome/nixos.nix ];
        };
        hyprland = {
          imports = [ ./features/hyprland/nixos.nix ];
        };
        wireshark = {
          imports = [ ./features/wireshark/nixos.nix ];
        };
        # 基盤から上位へ。core を先頭に置くことで、リスト型オプションで core の値が先頭に来る。
        default = {
          imports = [
            inputs.self.nixosModules.core
            inputs.self.nixosModules.secure-boot-shim
            inputs.self.nixosModules.audio
            inputs.self.nixosModules.fcitx5
            inputs.self.nixosModules.fonts
            inputs.self.nixosModules.gnome
            inputs.self.nixosModules.hyprland
            inputs.self.nixosModules.wireshark
          ];
        };
      };

      homeModules = {
        shell = ./features/shell/home.nix;
        git = ./features/git/home.nix;
        ssh = ./features/ssh/home.nix;
        # devtools・desktop-apps は包みを通して出す。home.packages の並びを develop だった頃から変えないため
        # (並びが変わると home-manager-path の中身の順が変わる)。包みを通した部品は、読む側の並びの逆順で並ぶ。
        devtools = {
          imports = [ ./features/devtools/home.nix ];
        };
        desktop-apps = {
          imports = [ ./features/desktop-apps/home.nix ];
        };
        wezterm = ./features/wezterm/home.nix;
        browser = ./features/browser/home.nix;
        host-os = ./features/host-os/home.nix;
        fonts = ./features/fonts/home.nix;
        fcitx5 = ./features/fcitx5/home.nix;
        hyprland = ./features/hyprland/home;
      };

      # ------------------------------------------------------------------
      # 標準の機械 (profiles/workstation)。名前は先頭の username・hostname。
      # nixosConfigurations.<hostname>・homeConfigurations.{nixos,genericLinux}・apps.switch は lib.mkMachine が返す。
      # ------------------------------------------------------------------
      nixosConfigurations = machine.nixosConfigurations // {
        example = exampleNixos;
      };
      homeConfigurations = machine.homeConfigurations // {
        example = exampleHome;
      };
      apps = machine.apps;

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

        eval-home-nixos =
          let
            drvPath = builtins.unsafeDiscardStringContext inputs.self.homeConfigurations.nixos.activationPackage.drvPath;
          in
          pkgs.runCommand "eval-home-nixos" { } ''
            echo ${drvPath} > $out
          '';

        # 機械ごとの flake と同じ呼び方 (templates.machine の中身を埋めた形) で、別の名前・値で評価できること。
        # flake の中から別の flake は評価できないので、lib.mkMachine を直接、別の値で呼ぶ。
        eval-machine-template =
          let
            m = inputs.self.lib.mkMachine {
              self = inputs.self;
              username = "alice";
              hostname = "alice-box";
              git = {
                name = "Alice";
                email = "alice@example.invalid";
              };
              hardware = ./tests/fixtures/hardware-configuration.nix;
              nixosModules = [ { networking.domain = "example.invalid"; } ];
              homeModules = [ { home.sessionVariables.STRATA_TEST = "1"; } ];
            };
            nixosDrv = builtins.unsafeDiscardStringContext m.nixosConfigurations.alice-box.config.system.build.toplevel.drvPath;
            homeDrv = builtins.unsafeDiscardStringContext m.homeConfigurations.genericLinux.activationPackage.drvPath;
            # 値が alice 側のものに差し替わっていること
            ok =
              m.nixosConfigurations.alice-box.config.networking.hostName == "alice-box"
              && m.nixosConfigurations.alice-box.config.users.users ? alice
              && m.homeConfigurations.nixos.config.home.homeDirectory == "/home/alice"
              && m.homeConfigurations.nixos.config.programs.git.settings.user.name == "Alice"
              && m.homeConfigurations.nixos.config.home.sessionVariables.STRATA_TEST == "1";
          in
          if ok then
            pkgs.runCommand "eval-machine-template" { } ''
              echo   > $out
            ''
          else
            throw "mkMachine に渡した値が反映されていない";

        eval-home-generic-linux =
          let
            drvPath = builtins.unsafeDiscardStringContext inputs.self.homeConfigurations.genericLinux.activationPackage.drvPath;
          in
          pkgs.runCommand "eval-home-generic-linux" { } ''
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
              inputs.self.homeConfigurations.nixos.config.wayland.windowManager.hyprland.finalPackage;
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
