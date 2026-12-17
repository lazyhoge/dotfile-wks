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
      # この repo 自身の評価の試験のための仮の名前。自分の値は、自分の flake
      # のひな形 (templates.home・templates.host) で、自分の値を lib.mkHome・lib.mkHost へ渡す (README の「使い方」)。
      # ホスト名は nixosConfigurations の名前にもなり、`nixos-rebuild --flake .#<ホスト名>` で選ぶ。
      username = "example-user";
      hostname = "example-host";
      system = "x86_64-linux";
      pkgs = inputs.nixpkgs.legacyPackages.${system};

      # 機械ごとの flake と同じ入口 (lib.mkHost に home を渡す形) で、この repo の標準の機械を組む。
      # 名前・git の値・hardware は評価の試験と見本のための仮の値。
      machine = inputs.self.lib.mkHost {
        self = inputs.self;
        inherit hostname system;
        stateVersion = "26.05";
        hardware = ./tests/fixtures/hardware-configuration.nix;
        users.${username}.admin = true;
        # この機械の値 (Secure Boot の shim と ESP の位置) は、役割 (profiles/workstation) ではなく機械の側に書く
        modules = [
          {
            strata.secureBootShim = {
              enable = true;
              loaderDirs = [
                "nixos-shim"
                "ubuntu"
              ];
            };
            boot.loader.efi.efiSysMountPoint = "/boot/efi";
          }
        ];
        home = {
          inherit username;
          stateVersion = "26.05";
          git = {
            name = "Example User";
            email = "user@example.invalid";
          };
        };
      };

      # 利用者の立場の試験。部品だけで組み、specialArgs を渡さない。実機では使わない。
      partsOnlyNixos = inputs.nixpkgs.lib.nixosSystem {
        inherit system;
        modules = [
          inputs.self.nixosModules.default
          {
            networking.hostName = "parts-only";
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

      partsOnlyHome = inputs.home-manager.lib.homeManagerConfiguration {
        pkgs = import inputs.nixpkgs {
          inherit system;
          config.allowUnfree = true;
        };
        modules = [
          inputs.self.homeModules.default
          {
            strata = {
              hostOs = "genericLinux";
              shell.enable = true;
              git.enable = true;
              ssh.enable = true;
              devtools.enable = true;
              desktopApps.enable = true;
              wezterm.enable = true;
              browser.enable = true;
              fonts.enable = true;
              hyprland.enable = true;
            };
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

      # 機能の独立の検査 (checks.feature-*) 用。homeModules.default だけで組み、
      # 機能は strata.<名前>.enable で足す (評価だけ。ビルドしない)。
      homeLib = inputs.nixpkgs.lib;
      mkFeatureHome =
        extra:
        inputs.home-manager.lib.homeManagerConfiguration {
          pkgs = import inputs.nixpkgs {
            inherit system;
            config.allowUnfree = true;
          };
          modules = [
            inputs.self.homeModules.default
            {
              home = {
                username = "example-user";
                homeDirectory = "/home/example-user";
                stateVersion = "26.05";
              };
              strata.hostOs = "genericLinux";
            }
            extra
          ];
        };
      # 機能の名前の一覧。homeModules が持つ strata.<名前>.enable の option から作る (手で二重に持たない)。
      # strata.hostOs は機能ではなく値なので、enable を持つものだけを拾う。
      featureNames =
        let
          strataOptions = (mkFeatureHome { }).options.strata;
        in
        homeLib.filter (n: strataOptions.${n} ? enable) (homeLib.attrNames strataOptions);
      # 機能のパッケージ (名前の先頭)。無効にした機能のものが home.packages に入っていないことを見る。
      featurePackagePrefixes = [
        "hyprland-"
        "vivaldi-"
        "wezterm-"
        "vscode-"
      ];
      # home を評価し (assertions を含む)、home.packages の名前の一覧を返す。評価が落ちれば check も落ちる。
      evalHome =
        extra:
        let
          h = mkFeatureHome extra;
          names = map (p: p.name or (p.pname or "?")) h.config.home.packages;
        in
        builtins.seq (builtins.unsafeDiscardStringContext h.activationPackage.drvPath) names;
      hasFeaturePackage =
        names: homeLib.filter (n: homeLib.any (pre: homeLib.hasPrefix pre n) featurePackagePrefixes) names;
      drvOf = x: builtins.unsafeDiscardStringContext x.drvPath;
      hostContract = import ./lib/host-contract.nix;
      # Secure Boot の shim を使わない機械の評価に要る最小のブートローダ (grub の assertion を避ける)
      bootloaderForEval = {
        boot.loader.systemd-boot.enable = true;
        boot.loader.efi.canTouchEfiVariables = true;
      };
      # mkHost の評価用の呼び出し (home なし、users は alice (admin) と bob)。extra は追加の NixOS の値
      mkHostAlice =
        extra:
        inputs.self.lib.mkHost {
          self = inputs.self;
          hostname = "alice-box";
          hardware = ./tests/fixtures/hardware-configuration.nix;
          stateVersion = "26.05";
          users = {
            alice.admin = true;
            bob = { };
          };
          modules = [
            bootloaderForEval
            extra
          ];
        };
      evalCheck =
        name: value:
        pkgs.runCommand name { } ''
          echo ${homeLib.escapeShellArg (builtins.toJSON value)} > $out
        '';
    in
    {
      # 自分の flake が呼ぶ組み立ての関数 mkHome・mkHost (lib/default.nix)
      lib = import ./lib inputs;

      templates = {
        home = {
          path = ./templates/home;
          description = "ユーザの flake (home-manager だけ。Ubuntu などでも NixOS でも同じ。名前と追加のモジュールだけを持つ)";
        };
        host = {
          path = ./templates/host;
          description = "機械の flake (NixOS。ホスト名・hardware・ユーザ・追加のモジュールを持つ)";
        };
        default = inputs.self.templates.home;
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
        core = ./features/core/nixos;
        audio = ./features/audio/nixos.nix;
        fcitx5 = ./features/fcitx5/nixos.nix;
        fonts = ./features/fonts/nixos.nix;
        gnome = ./features/gnome/nixos.nix;
        hyprland = ./features/hyprland/nixos.nix;
        wireshark = ./features/wireshark/nixos.nix;
        # 標準の役割 (profiles/workstation)。名前・値を受け取らない素のモジュール。lib.mkHost を使わない人も import できる
        profile-workstation = {
          imports = [
            inputs.self.nixosModules.default
            ./profiles/workstation/nixos.nix
          ];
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

      homeModules =
        let
          features = {
            shell = ./features/shell/home.nix;
            git = ./features/git/home.nix;
            ssh = ./features/ssh/home.nix;
            devtools = ./features/devtools/home.nix;
            desktop-apps = ./features/desktop-apps/home.nix;
            wezterm = ./features/wezterm/home.nix;
            browser = ./features/browser/home.nix;
            host-os = ./features/host-os/home.nix;
            fonts = ./features/fonts/home.nix;
            fcitx5 = ./features/fcitx5/home.nix;
            hyprland = ./features/hyprland/home;
          };
        in
        features
        // {
          # 全部の機能と host-os を読む。読んだだけでは何も有効にならない (strata.<機能>.enable で有効にする)。
          # nixosModules.default と対。一覧は上の features から作り、手で二重に持たない
          # (読む順は名前の順。順で変わるのは home.packages の並びだけ)。
          default = {
            imports = builtins.attrValues features;
          };

          # 標準の役割 (profiles/workstation)。名前・値を受け取らない素のモジュール。lib.mkHome を使わない人も import できる
          # (user 名・homeDirectory・stateVersion・git の名前とメールは自分で足す)。
          profile-workstation = {
            imports = [
              inputs.self.homeModules.default
              ./profiles/workstation/home.nix
            ];
          };
        };

      # ------------------------------------------------------------------
      # 標準の機械 (profiles/workstation)。名前は先頭の username・hostname。
      # nixosConfigurations.<hostname>・homeConfigurations.{nixos,genericLinux}・apps.switch は lib.mkHost (home 付き) が返す。
      # ------------------------------------------------------------------
      nixosConfigurations = machine.nixosConfigurations // {
        parts-only = partsOnlyNixos;
      };
      homeConfigurations = machine.homeConfigurations // {
        parts-only = partsOnlyHome;
      };
      apps = machine.apps // {
        ${system} = machine.apps.${system} // {
          # ログインした Hyprland のセッションを項目ごとに判定する (tests/session/verify.sh)。実機でも、ログインした後に
          # nix run github:lazyhoge/strata#verify-session で打てる。2つの VM の試験も、この入口を通す
          verify-session = {
            type = "app";
            program = pkgs.lib.getExe (
              pkgs.writeShellApplication {
                name = "strata-verify-session";
                runtimeInputs = with pkgs; [
                  wtype
                  zenity
                ];
                text = ''exec bash ${./tests/session/verify.sh} "$@"'';
              }
            );
          };
          # Ubuntu の VM で README の手順をなぞる試験 (手元で打つ。CI には入れない。tests/ubuntu-vm/run.sh)
          test-ubuntu-vm = {
            type = "app";
            program = pkgs.lib.getExe (
              pkgs.writeShellApplication {
                name = "strata-test-ubuntu-vm";
                runtimeInputs = with pkgs; [
                  qemu_kvm
                  cloud-utils
                  cdrkit
                  openssh
                  imagemagick
                  socat
                  curl
                  git
                  gnutar
                  coreutils
                  findutils
                  gnugrep
                  gnused
                  procps
                ];
                text = ''exec bash ${./tests/ubuntu-vm/run.sh} "$@"'';
              }
            );
          };
        };
      };

      # VM の試験 (重いので nix flake check では走らせない。打ち方は README の「試験」)
      packages.${system}.test-nixos-session = import ./tests/nixos-session.nix { inherit inputs pkgs; };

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

        eval-parts-only =
          let
            drvPath = builtins.unsafeDiscardStringContext inputs.self.nixosConfigurations.parts-only.config.system.build.toplevel.drvPath;
          in
          pkgs.runCommand "eval-parts-only" { } ''
            echo ${drvPath} > $out
          '';

        eval-home-parts-only =
          let
            drvPath = builtins.unsafeDiscardStringContext inputs.self.homeConfigurations.parts-only.activationPackage.drvPath;
          in
          pkgs.runCommand "eval-home-parts-only" { } ''
            echo ${drvPath} > $out
          '';

        eval-home-nixos =
          let
            drvPath = builtins.unsafeDiscardStringContext inputs.self.homeConfigurations.nixos.activationPackage.drvPath;
          in
          pkgs.runCommand "eval-home-nixos" { } ''
            echo ${drvPath} > $out
          '';

        # mkHome を単独で、別の名前・値 (alice) で呼べ、値が反映されている。
        # 自分の flake と同じ呼び方。flake の中から別の flake は評価できないので、lib.mkHome を直接呼ぶ。
        eval-mkhome =
          let
            m = inputs.self.lib.mkHome {
              self = inputs.self;
              username = "alice";
              git = {
                name = "Alice";
                email = "alice@example.invalid";
              };
              stateVersion = "26.05";
              modules = [ { home.sessionVariables.STRATA_TEST = "1"; } ];
            };
            c = m.homeConfigurations.nixos.config;
            ok =
              c.home.username == "alice"
              && c.home.homeDirectory == "/home/alice"
              && c.home.stateVersion == "26.05"
              && c.programs.git.settings.user.name == "Alice"
              && c.programs.git.settings.user.email == "alice@example.invalid"
              && c.home.sessionVariables.STRATA_TEST == "1"
              && m.homeConfigurations.genericLinux.config.strata.hostOs == "genericLinux"
              && m.apps.${system}.switch.type == "app";
          in
          if ok then
            evalCheck "eval-mkhome" [
              (drvOf m.homeConfigurations.nixos.activationPackage)
              (drvOf m.homeConfigurations.genericLinux.activationPackage)
            ]
          else
            throw "mkHome に渡した値が反映されていない";

        # mkHost を home なしで呼べ、Secure Boot の shim が偽 (shim を使わない機械) で toplevel が評価できる。
        eval-mkhost-no-shim =
          let
            m = mkHostAlice { };
            c = m.nixosConfigurations.alice-box.config;
            ok =
              !c.strata.secureBootShim.enable
              && c.networking.hostName == "alice-box"
              && c.system.stateVersion == "26.05"
              && !(m ? homeConfigurations);
          in
          if ok then
            evalCheck "eval-mkhost-no-shim" (drvOf c.system.build.toplevel)
          else
            throw "mkHost (home なし) の値が合わない";

        # mkHost に users を2人 (admin 1人) 渡し、admin だけが wheel に居る。wireshark が有効なら2人とも wireshark に居る。
        eval-mkhost-users =
          let
            u = (mkHostAlice { }).nixosConfigurations.alice-box.config.users.users;
            has = user: g: homeLib.elem g user.extraGroups;
            ok =
              (mkHostAlice { }).nixosConfigurations.alice-box.config.strata.wireshark.enable
              && has u.alice "wheel"
              && !(has u.bob "wheel")
              && has u.alice "networkmanager"
              && has u.bob "networkmanager"
              && has u.alice "wireshark"
              && has u.bob "wireshark"
              && u.alice.isNormalUser
              && u.bob.isNormalUser;
            # wireshark を切ると、誰も wireshark に居ない
            off =
              (mkHostAlice { strata.wireshark.enable = false; }).nixosConfigurations.alice-box.config.users.users;
          in
          if ok && !(has off.alice "wireshark") && !(has off.bob "wireshark") then
            evalCheck "eval-mkhost-users" (map (n: u.${n}.extraGroups) (homeLib.attrNames u))
          else
            throw "mkHost の users から作ったユーザのグループが合わない";

        # mkHost の home.username が users に居ないと、評価が止まる (居れば通る)。
        eval-mkhost-home-user-missing =
          let
            try =
              username:
              builtins.tryEval (
                builtins.unsafeDiscardStringContext
                  (inputs.self.lib.mkHost {
                    self = inputs.self;
                    hostname = "alice-box";
                    hardware = ./tests/fixtures/hardware-configuration.nix;
                    stateVersion = "26.05";
                    users.alice.admin = true;
                    modules = [ bootloaderForEval ];
                    home = {
                      inherit username;
                      stateVersion = "26.05";
                      git = {
                        name = "Alice";
                        email = "alice@example.invalid";
                      };
                    };
                  }).nixosConfigurations.alice-box.config.system.build.toplevel.drvPath
              );
          in
          if (try "alice").success && !(try "carol").success then
            evalCheck "eval-mkhost-home-user-missing" [ ]
          else
            throw "home.username が users に居ないのに評価が通った (または居るのに止まった)";

        # mkHost に home を渡したときの、NixOS の側と home の側の食い違いを、評価の時点で止める (tryEval)。
        #  - home が頼る機能 (hyprland) を NixOS の側で切ると止まる。両方有効なら通る
        #  - fcitx5 は NixOS の側と home の側の両方が真なら止まる。一方だけ・両方偽なら通る
        eval-mkhost-home-consistency =
          let
            try =
              {
                nixos ? { },
                home ? { },
              }:
              (builtins.tryEval (
                builtins.unsafeDiscardStringContext
                  (inputs.self.lib.mkHost {
                    self = inputs.self;
                    hostname = "alice-box";
                    hardware = ./tests/fixtures/hardware-configuration.nix;
                    stateVersion = "26.05";
                    users.alice.admin = true;
                    modules = [
                      bootloaderForEval
                      nixos
                    ];
                    home = {
                      username = "alice";
                      stateVersion = "26.05";
                      git = {
                        name = "Alice";
                        email = "alice@example.invalid";
                      };
                      modules = [ home ];
                    };
                  }).nixosConfigurations.alice-box.config.system.build.toplevel.drvPath
              )).success;
            fcitx5 = v: { strata.fcitx5.enable = v; };
          in
          if
            try { }
            && !(try { nixos.strata.hyprland.enable = false; })
            # home 側でも hyprland を切れば (要求が無くなるので) 通る
            && try {
              nixos.strata.hyprland.enable = false;
              home.strata.hyprland.enable = false;
            }
            # profile-workstation は home の fcitx5 を既定で有効にする
            && !(try { nixos = fcitx5 true; })
            && try {
              nixos = fcitx5 true;
              home = fcitx5 false;
            }
            && try {
              nixos = fcitx5 false;
              home = fcitx5 true;
            }
            && try {
              nixos = fcitx5 false;
              home = fcitx5 false;
            }
          then
            evalCheck "eval-mkhost-home-consistency" [ ]
          else
            throw "mkHost に home を渡したときの NixOS と home の食い違いの検査が、期待どおりに止める・通すになっていない";

        # CHANGE-ME の残った mkHome・mkHost は評価が止まる (値を埋めれば通る)。
        eval-change-me =
          let
            homeOk =
              username: gitName:
              (builtins.tryEval (
                builtins.unsafeDiscardStringContext
                  (inputs.self.lib.mkHome {
                    self = inputs.self;
                    inherit username;
                    git = {
                      name = gitName;
                      email = "alice@example.invalid";
                    };
                    stateVersion = "26.05";
                  }).homeConfigurations.nixos.activationPackage.drvPath
              )).success;
            hostOk =
              hostname: user:
              (builtins.tryEval (
                builtins.unsafeDiscardStringContext
                  (inputs.self.lib.mkHost {
                    self = inputs.self;
                    inherit hostname;
                    hardware = ./tests/fixtures/hardware-configuration.nix;
                    stateVersion = "26.05";
                    users.${user} = { };
                    modules = [ bootloaderForEval ];
                  }).nixosConfigurations.${hostname}.config.system.build.toplevel.drvPath
              )).success;
          in
          if
            homeOk "alice" "Alice"
            && hostOk "alice-box" "alice"
            && !(homeOk "CHANGE-ME" "Alice")
            && !(homeOk "alice" "CHANGE-ME")
            && !(hostOk "CHANGE-ME" "alice")
            && !(hostOk "alice-box" "CHANGE-ME")
          then
            evalCheck "eval-change-me" [ ]
          else
            throw "CHANGE-ME が残っていても mkHome・mkHost が止まらない (または値を埋めても止まる)";

        eval-home-generic-linux =
          let
            drvPath = builtins.unsafeDiscardStringContext inputs.self.homeConfigurations.genericLinux.activationPackage.drvPath;
          in
          pkgs.runCommand "eval-home-generic-linux" { } ''
            echo ${drvPath} > $out
          '';

        # ログイン画面の項目 (NixOS の sessionPackages) が strata-hyprland を提供し、版を持たない。
        # 項目の Exec は起動役の絶対パス1つだけ (引用符・空白があると GDM が黙って既定のセッションに落ちる)。
        # 起動役は home の現在の世代の strata-hyprland-session を起動するだけで、中身に store のパスを含まない
        # (含むと、home の更新に OS の側が追従する必要が出る)。features/hyprland/session-entry.nix
        hyprland-session-entry =
          let
            cfg = inputs.self.nixosConfigurations.${hostname}.config;
            pkgsWith = homeLib.filter (
              p: homeLib.elem "strata-hyprland" (p.providedSessions or [ ])
            ) cfg.services.displayManager.sessionPackages;
          in
          if pkgsWith == [ ] then
            throw "${hostname} の displayManager.sessionPackages に strata-hyprland が無い"
          else if cfg.services.displayManager.defaultSession != "strata-hyprland" then
            throw "${hostname} の defaultSession が strata-hyprland でない"
          else
            pkgs.runCommand "hyprland-session-entry" { } ''
              f=${homeLib.head pkgsWith}/share/wayland-sessions/strata-hyprland.desktop
              launcher=$(sed -n 's/^Exec=//p' "$f")
              case "$launcher" in
                /*) ;;
                *) echo "項目の Exec が絶対パスでない: $launcher" >&2; exit 1 ;;
              esac
              case "$launcher" in
                *[[:space:]\"\']*) echo "項目の Exec に空白か引用符がある: $launcher" >&2; exit 1 ;;
              esac
              test -x "$launcher"
              if grep -q /nix/store "$launcher"; then
                echo "起動役が store のパスを含む (版を持つ)" >&2
                exit 1
              fi
              grep -q 'current-home/home-path/bin/strata-hyprland-session' "$launcher"
              grep -q '^DesktopNames=Hyprland$' "$f"
              cp "$f" $out
            '';

        # strata-setup-host (NixOS 以外の OS の側の用意) を、置き先を一時ディレクトリに差し替えて走らせる。
        # 項目と印ができ、2回走らせても結果が同じ。
        setup-host =
          pkgs.runCommand "setup-host"
            {
              nativeBuildInputs = [ pkgs.jq ];
              script = homeLib.getExe inputs.self.homeConfigurations.genericLinux.config.strata.setupHost;
            }
            ''
              export STRATA_SETUP_UNPRIVILEGED=1
              export STRATA_SESSIONS_DIR=$TMPDIR/usr-local/share/wayland-sessions
              export STRATA_LIBEXEC_DIR=$TMPDIR/usr-local/libexec
              export STRATA_HOST_STAMP=$TMPDIR/etc/strata/host.json
              "$script"
              entry=$STRATA_SESSIONS_DIR/strata-hyprland.desktop
              launcher=$STRATA_LIBEXEC_DIR/strata-hyprland-launch
              test -f "$entry"
              test -x "$launcher"
              grep -q '^DesktopNames=Hyprland$' "$entry"
              # 項目の Exec は、置いた起動役の絶対パスそのもの (引用符・空白なし)
              test "$(sed -n 's/^Exec=//p' "$entry")" = "$launcher"
              if grep -q /nix/store "$entry" "$launcher"; then echo "項目か起動役が store のパスを含む" >&2; exit 1; fi
              test "$(jq -r '.contract' "$STRATA_HOST_STAMP")" = 1
              test "$(jq -r '.features | join(",")' "$STRATA_HOST_STAMP")" = hyprland
              sha256sum "$entry" "$launcher" "$STRATA_HOST_STAMP" > first.sum
              "$script"
              sha256sum "$entry" "$launcher" "$STRATA_HOST_STAMP" > second.sum
              diff first.sum second.sum
              # root でないときは、root の確認で止まる
              if env -u STRATA_SETUP_UNPRIVILEGED "$script" 2> err.log; then
                echo "root でないのに通った" >&2; exit 1
              fi
              grep -q sudo err.log
              touch $out
            '';

        # NixOS の構成が置く印 (environment.etc."strata/host.json") に、有効な機能 (hyprland) が入っている。
        # 切った構成では入っていない。
        nixos-host-stamp =
          let
            features =
              extra:
              (builtins.fromJSON
                (mkHostAlice extra).nixosConfigurations.alice-box.config.environment.etc."strata/host.json".text
              );
            on = features { };
            off = features { strata.hyprland.enable = false; };
          in
          if
            on.contract == hostContract.version
            && homeLib.elem "hyprland" on.features
            && !(homeLib.elem "hyprland" off.features)
          then
            evalCheck "nixos-host-stamp" [
              on
              off
            ]
          else
            throw "NixOS の印 (/etc/strata/host.json) の features が、有効な機能と合わない";

        # 適用の時点の印の検査 (features/host-os/home.nix の activation と同じ mkStampCheck) を、実際に走らせる。
        # 足りる印では何も言わず 0。足りない印・印が無い・contract が違うときは警告を出して 0。strict では非 0。
        host-stamp-check =
          let
            requirements = [ "hyprland" ];
            run =
              strict:
              hostContract.mkStampCheck {
                inherit pkgs strict requirements;
                fix = "直し方 $f";
              };
            enough = pkgs.writeText "enough.json" (hostContract.stampText [ "hyprland" ]);
            lacking = pkgs.writeText "lacking.json" (hostContract.stampText [ ]);
            otherVersion = pkgs.writeText "other.json" (
              builtins.toJSON {
                contract = hostContract.version + 1;
                features = [ "hyprland" ];
              }
            );
            # NixOS の構成が実際に置く印 (機能を切った構成と、そのままの構成)
            nixosStamp =
              extra:
              pkgs.writeText "nixos-stamp.json"
                (mkHostAlice extra).nixosConfigurations.alice-box.config.environment.etc."strata/host.json".text;
          in
          pkgs.runCommand "host-stamp-check" { } ''
            # 何も言わず 0
            ok() {
              msg="$(STRATA_HOST_STAMP="$2" "$1" 2>&1)"
              [ -z "$msg" ] || { echo "足りる印なのに出力がある: $msg" >&2; exit 1; }
            }
            # 警告を出して 0
            warn() {
              msg="$(STRATA_HOST_STAMP="$2" "$1" 2>&1)" || { echo "警告だけのはずが非 0 ($2)" >&2; exit 1; }
              case "$msg" in *"用意が足りない"*"直し方 hyprland"*) ;; *) echo "警告が出ていない ($2): $msg" >&2; exit 1 ;; esac
            }
            # 非 0
            fail() {
              if STRATA_HOST_STAMP="$2" "$1" 2>/dev/null; then echo "strict なのに 0 ($2)" >&2; exit 1; fi
            }
            ok ${homeLib.getExe (run false)} ${enough}
            ok ${homeLib.getExe (run true)} ${enough}
            ok ${homeLib.getExe (run false)} ${nixosStamp { }}
            warn ${homeLib.getExe (run false)} ${lacking}
            warn ${homeLib.getExe (run false)} /nonexistent/host.json
            warn ${homeLib.getExe (run false)} ${otherVersion}
            warn ${homeLib.getExe (run false)} ${nixosStamp { strata.hyprland.enable = false; }}
            fail ${homeLib.getExe (run true)} ${lacking}
            fail ${homeLib.getExe (run true)} /nonexistent/host.json
            fail ${homeLib.getExe (run true)} ${otherVersion}
            # 要求が無い home は、印が無くても何も言わない
            msg="$(STRATA_HOST_STAMP=/nonexistent ${
              homeLib.getExe (
                hostContract.mkStampCheck {
                  inherit pkgs;
                  strict = true;
                  requirements = [ ];
                  fix = "";
                }
              )
            } 2>&1)"
            [ -z "$msg" ]
            touch $out
          '';

        # 全部の機能を無効にした home (homeModules.default だけ) が評価でき、機能のパッケージが入っていない。
        feature-all-disabled =
          let
            names = evalHome { };
            leaked = hasFeaturePackage names;
          in
          if leaked == [ ] then
            evalCheck "feature-all-disabled" names
          else
            throw "機能を無効にしたのに入っているパッケージ: ${homeLib.concatStringsSep ", " leaked}";

        # 機能を1つだけ有効にした home が、機能ごとに評価できる。
        feature-each-alone = evalCheck "feature-each-alone" (
          homeLib.genAttrs featureNames (n: evalHome { strata.${n}.enable = true; })
        );

        # 標準の機械の home (profiles/workstation) で機能を1つ切っても評価でき、その機能のパッケージが無い。
        feature-profile-hyprland-off =
          let
            h = machine.homeConfigurations.nixos.extendModules {
              modules = [ { strata.hyprland.enable = false; } ];
            };
            names = map (p: p.name or (p.pname or "?")) h.config.home.packages;
            leaked = homeLib.filter (n: homeLib.hasPrefix "hyprland-" n) names;
          in
          builtins.seq (builtins.unsafeDiscardStringContext h.activationPackage.drvPath) (
            if leaked == [ ] then
              evalCheck "feature-profile-hyprland-off" names
            else
              throw "strata.hyprland.enable = false なのに入っているパッケージ: ${homeLib.concatStringsSep ", " leaked}"
          );

        # home が置く wezterm の設定を Lua で実行し、エラーにならず表 (config) を返すことを確かめる
        # (extraConfig だけで config.font に書くと、config が未定義で起動のたびに落ちた。2026-12-17 の実機)。
        # wezterm 本体はサンドボックスでエラーを出さないので使わず、`require 'wezterm'` を空の代役にする
        # (代役の関数はどれも表を返す。設定の値そのものではなく、Lua として成り立つかを見る)。
        wezterm-config =
          let
            lua =
              inputs.self.homeConfigurations.nixos.config.xdg.configFile."wezterm/wezterm.lua".source;
            stub = pkgs.writeText "wezterm-stub.lua" ''
              local any
              any = setmetatable({}, { __index = function() return any end, __call = function() return any end })
              package.preload.wezterm = function() return any end
              local ok, res = pcall(dofile, ${builtins.toJSON "${lua}"})
              if not ok then io.stderr:write("wezterm の設定が Lua のエラーになる: ", tostring(res), "\n"); os.exit(1) end
              if type(res) ~= "table" then io.stderr:write("wezterm の設定が表を返さない\n"); os.exit(1) end
            '';
          in
          pkgs.runCommand "wezterm-config" { nativeBuildInputs = [ pkgs.lua5_4 ]; } ''
            lua ${stub}
            cp ${lua} $out
          '';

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
