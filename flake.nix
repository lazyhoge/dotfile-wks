{
  description = "strata: NixOS・home-manager の部品集 (Secure Boot を有効のまま shim と MOK で lanzaboote を起動する部品を含む。profiles/ の組はその使用例)";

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
    # den (機能を aspect として束ね、機械と home に付ける枠組み)。動く tag (latest・main) は追わず、リリースの tag を書く
    den.url = "github:denful/den/v0.20.0";
    # den/ の module を「置けば読まれる」にする (den の文書は github:denful/import-tree、den の template は github:vic/import-tree と書く。同じ repo)
    import-tree.url = "github:denful/import-tree";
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

      # den (機能・組を aspect にして、機械と home を組む)。flake-parts は入れず、evalModules で評価して、要る出力だけを下で並べる。
      # den/ の module は import-tree が読む (置けば読まれる)。
      denEval =
        (inputs.nixpkgs.lib.evalModules {
          modules = [
            inputs.den.flakeModule
            (inputs.import-tree ./den)
          ];
          specialArgs = { inherit inputs; };
        }).config;

      # 機械の flake (lib.mkHost) とユーザの flake (lib.mkHome) と同じ2つの入口で、この repo の標準の機械を組む。
      # 名前・git の値・hardware は評価の試験と見本のための仮の値。
      machine = inputs.self.lib.mkHost {
        self = inputs.self;
        inherit hostname system;
        stateVersion = "26.05";
        hardware = ./tests/fixtures/hardware-configuration.nix;
        users.${username}.admin = true;
        # 中身 (組 desktop-gnome と、足し算の Hyprland の項目・wireshark) は modules に渡す。
        # ログインシェルの zsh と、この機械の値 (Secure Boot の shim と ESP の位置) は、中身ではなく機械の側に書く
        modules = [
          inputs.self.nixosModules.desktop-gnome
          (
            { pkgs, ... }:
            {
              strata.hyprland.enable = true;
              strata.wireshark.enable = true;
              programs.zsh.enable = true;
              users.users.${username}.shell = pkgs.zsh;
            }
          )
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
      };
      machineHome = inputs.self.lib.mkHome {
        self = inputs.self;
        inherit username system;
        stateVersion = "26.05";
        # 中身 (組 cli・desktop-hyprland と、足し算の画面のアプリ・署名鍵) と、git の名前とメール (利用者が決める) は modules に渡す
        modules = [
          inputs.self.homeModules.cli
          inputs.self.homeModules.desktop-hyprland
          (
            { config, ... }:
            {
              strata.desktopApps.enable = true;
              # git の署名鍵 (この機械で `ssh-keygen -t ed25519` して作る。README の「ssh と git の署名」)。鍵が無い間はコミットが署名で落ちる
              strata.git.signingKey = "${config.home.homeDirectory}/.ssh/id_ed25519.pub";
              programs.git.settings.user = {
                name = "Example User";
                email = "user@example.invalid";
              };
            }
          )
        ];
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
              nixDefaults.enable = true;
              cliTools.enable = true;
              localeJa.enable = true;
              networkManager.enable = true;
              firefox.enable = true;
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
            # strata.git.enable の検査 (名前とメールが要る) のための値
            {
              programs.git.settings.user = {
                name = "Example User";
                email = "user@example.invalid";
              };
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
      hostContract = import ./core/contract.nix;
      # Secure Boot の shim を使わない機械の評価に要る最小のブートローダ (grub の assertion を避ける)
      bootloaderForEval = {
        boot.loader.systemd-boot.enable = true;
        boot.loader.efi.canTouchEfiVariables = true;
      };
      # mkHost の評価用の呼び出し (home なし、users は alice (admin) と bob)。mods は中身 (組など)、extra は追加の NixOS の値
      mkHostWith =
        mods: extra:
        inputs.self.lib.mkHost {
          self = inputs.self;
          hostname = "alice-box";
          hardware = ./tests/fixtures/hardware-configuration.nix;
          stateVersion = "26.05";
          users = {
            alice.admin = true;
            bob = { };
          };
          modules = mods ++ [
            bootloaderForEval
            extra
          ];
        };
      # 見本の機械と同じ組み合わせ (desktop-gnome + Hyprland の項目 + wireshark)
      mkHostAlice = mkHostWith [
        inputs.self.nixosModules.desktop-gnome
        {
          strata.hyprland.enable = homeLib.mkDefault true;
          strata.wireshark.enable = homeLib.mkDefault true;
        }
      ];
      evalCheck =
        name: value:
        pkgs.runCommand name { } ''
          echo ${homeLib.escapeShellArg (builtins.toJSON value)} > $out
        '';

      # 組ごとの検査 (評価だけ)。組を足すときは、下の表に行を足す。
      #   nixos: { modules = 組と足し算 (mkHost の modules); expect = 設定 c から { 項目の説明 = 真偽; } }
      #   home : { modules = 組と足し算 (mkHome の modules); expect = 設定 c から { 項目の説明 = 真偽; } }
      stampFeatures = c: (builtins.fromJSON c.environment.etc."strata/host.json".text).features;
      hasPkg = c: name: homeLib.any (p: homeLib.getName p == name) c.environment.systemPackages;
      hasIbusMozc =
        c: homeLib.any (e: homeLib.hasInfix "mozc" (e.name or "")) c.i18n.inputMethod.ibus.engines;
      nixosProfiles = {
        minimal = {
          modules = [ inputs.self.nixosModules.minimal ];
          expect = c: {
            "GDM が無効" = !c.services.displayManager.gdm.enable;
            "GNOME が無効" = !c.services.desktopManager.gnome.enable;
            "NetworkManager が無効" = !c.networking.networkmanager.enable;
            "PipeWire が無効" = !c.services.pipewire.enable;
            "zsh が無効" = !c.programs.zsh.enable;
            "ロケールが ja_JP でない" = c.i18n.defaultLocale != "ja_JP.UTF-8";
            "git がある" = c.programs.git.enable && hasPkg c "git";
            "vim がある" = c.programs.vim.enable && hasPkg c "vim";
            "印の features が空" = stampFeatures c == [ ];
          };
        };
        desktop-gnome = {
          modules = [ inputs.self.nixosModules.desktop-gnome ];
          expect = c: {
            "GDM が有効" = c.services.displayManager.gdm.enable;
            "GNOME が有効" = c.services.desktopManager.gnome.enable;
            "NetworkManager が有効" = c.networking.networkmanager.enable;
            "PipeWire が有効" = c.services.pipewire.enable;
            "Firefox が有効" = c.programs.firefox.enable;
            "ibus のエンジンに mozc" = hasIbusMozc c;
            "ロケールが ja_JP" = c.i18n.defaultLocale == "ja_JP.UTF-8";
            "既定のセッションが gnome" = c.services.displayManager.defaultSession == "gnome";
            "git がある" = c.programs.git.enable && hasPkg c "git";
            "Hyprland の項目が無い (印の features が空)" = stampFeatures c == [ ];
          };
        };
        desktop-gnome-hyprland = {
          modules = [
            inputs.self.nixosModules.desktop-gnome
            { strata.hyprland.enable = true; }
          ];
          expect = c: {
            "印の features が hyprland だけ" = stampFeatures c == [ "hyprland" ];
            "既定のセッションは gnome のまま" = c.services.displayManager.defaultSession == "gnome";
          };
        };
      };
      homeProfiles = {
        cli = {
          modules = [ inputs.self.homeModules.cli ];
          expect =
            h:
            let
              names = map (p: p.name or (p.pname or "?")) h.config.home.packages;
              guiPrefixes = featurePackagePrefixes ++ [
                "kitty-"
                "waybar-"
                "rofi-"
                "mako-"
              ];
            in
            {
              "Hyprland が無効" = !h.config.strata.hyprland.enable;
              "GUI の部品のパッケージが無い" =
                !(homeLib.any (n: homeLib.any (pre: homeLib.hasPrefix pre n) guiPrefixes) names);
              "strata.host.requires が空" = h.config.strata.host.requires == [ ];
            };
        };
        desktop-hyprland = {
          modules = [ inputs.self.homeModules.desktop-hyprland ];
          expect = h: {
            "Hyprland が有効" = h.config.strata.hyprland.enable;
            "strata.host.requires が hyprland だけ" = h.config.strata.host.requires == [ "hyprland" ];
            "端末の既定が kitty" = h.config.home.sessionVariables.TERMINAL == "kitty";
          };
        };
      };
      # 組が提供するものの一覧 (docs/provided.md) の文。評価から作る (docs/provided.nix)。検査 provided-up-to-date と nix run .#gen-provided が使う
      providedText = import ./docs/provided.nix {
        lib = homeLib;
        inherit (inputs.self) nixosModules homeModules;
        inherit mkHostWith mkFeatureHome;
      };
      providedFile = pkgs.writeText "provided.md" providedText;

      # 土台だけの機械・home のパッケージ名 (docs/provided.md と同じ流儀。届き方の一覧からこの分を除く)。使う側にも出す (lib.denBasePackages)
      denBasePackages =
        let
          names =
            ps:
            homeLib.unique (
              homeLib.sort homeLib.lessThan (map homeLib.getName (homeLib.filter homeLib.isDerivation ps))
            );
        in
        {
          nixos = names (mkHostWith [ ] { }).nixosConfigurations.alice-box.config.environment.systemPackages;
          home = names (mkFeatureHome { strata.hostOs = homeLib.mkForce "nixos"; }).config.home.packages;
        };

      # den の作法の道具 (形の検査・届き方の検査・ひな形。den-tools/)。strata 自身も、使う側と同じものを使う
      denTools = import ./den-tools inputs {
        inherit pkgs;
        den = denEval.den;
        namespace = "strata";
        root = ./den;
        allow = import ./den/_shape-allow.nix;
        nixos = inputs.self.nixosConfigurations;
        homes = inputs.self.homeConfigurations;
        reachDoc = ./docs/den-reach.md;
        basePackages = denBasePackages;
      };
      failedNames = expect: homeLib.attrNames (homeLib.filterAttrs (_: ok: !ok) expect);
      profileChecks =
        homeLib.mapAttrs' (
          name: p:
          let
            c = (mkHostWith p.modules { }).nixosConfigurations.alice-box.config;
            failed = failedNames (p.expect c);
          in
          homeLib.nameValuePair "profile-nixos-${name}" (
            if failed == [ ] then
              evalCheck "profile-nixos-${name}" (drvOf c.system.build.toplevel)
            else
              throw "NixOS の組 ${name} の検査が落ちた: ${homeLib.concatStringsSep ", " failed}"
          )
        ) nixosProfiles
        // homeLib.mapAttrs' (
          name: p:
          let
            h = mkFeatureHome { imports = p.modules; };
            failed = failedNames (p.expect h);
          in
          homeLib.nameValuePair "profile-home-${name}" (
            if failed == [ ] then
              evalCheck "profile-home-${name}" (drvOf h.activationPackage)
            else
              throw "home の組 ${name} の検査が落ちた: ${homeLib.concatStringsSep ", " failed}"
          )
        ) homeProfiles;
    in
    {
      # 自分の flake が呼ぶ組み立ての関数 mkHome・mkHost (core/lib.nix) と、外の中身が使うログイン画面の項目の関数 mkSessionEntry (core/session-entry.nix)
      lib = import ./core/lib.nix inputs // {
        mkSessionEntry = import ./core/session-entry.nix;
        # den の作法を守らせる道具 (形の検査・届き方の検査・ひな形)。使う側も自分の den/ に使える (den-tools/default.nix)
        denTools = import ./den-tools inputs;
        inherit denBasePackages;
      };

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
      # 仕組み (core) と部品 (features) と組 (profiles)。他の人が import して使う。利用者の specialArgs には頼らない。
      # core は仕組みで、中身の名前を知らない (検査 core-alone で守る)。mkHost・mkHome は core を自分で読み、中身は modules で受ける。
      # ------------------------------------------------------------------
      nixosModules = {
        # lanzaboote のモジュールをこの flake の input から一緒に import する包み
        secure-boot-shim = {
          imports = [
            inputs.lanzaboote.nixosModules.lanzaboote
            ./features/secure-boot-shim/nixos.nix
          ];
        };
        core = ./core/nixos;
        nix-defaults = ./features/nix-defaults/nixos.nix;
        cli-tools = ./features/cli-tools/nixos.nix;
        locale-ja = ./features/locale-ja/nixos.nix;
        network-manager = ./features/network-manager/nixos.nix;
        firefox = ./features/firefox/nixos.nix;
        audio = ./features/audio/nixos.nix;
        fcitx5 = ./features/fcitx5/nixos.nix;
        fonts = ./features/fonts/nixos.nix;
        gnome = ./features/gnome/nixos.nix;
        hyprland = ./features/hyprland/nixos.nix;
        wireshark = ./features/wireshark/nixos.nix;
        # 用途の組 (profiles/nixos)。部品を全部読み、有効にする部品を mkDefault で並べるだけの素のモジュール。
        # 名前・値は受け取らない (lib.mkHost を使わない人も import できる)。利用者は上に `strata.<部品>.enable = true/false` を足せる
        minimal = {
          imports = [
            inputs.self.nixosModules.default
            ./profiles/nixos/minimal.nix
          ];
        };
        desktop-gnome = {
          imports = [
            inputs.self.nixosModules.default
            ./profiles/nixos/desktop-gnome.nix
          ];
        };
        # 基盤から上位へ。core を先頭に置くことで、リスト型オプションで core の値が先頭に来る。
        default = {
          imports = [
            inputs.self.nixosModules.core
            inputs.self.nixosModules.nix-defaults
            inputs.self.nixosModules.cli-tools
            inputs.self.nixosModules.locale-ja
            inputs.self.nixosModules.network-manager
            inputs.self.nixosModules.firefox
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
            fonts = ./features/fonts/home.nix;
            fcitx5 = ./features/fcitx5/home.nix;
            hyprland = ./features/hyprland/home;
          };
        in
        features
        // {
          # 仕組み (core)。lib.mkHome が自分で読む
          core = ./core/home;

          # core と全部の機能を読む。読んだだけでは何も有効にならない (strata.<機能>.enable で有効にする)。
          # nixosModules.default と対。一覧は上の features から作り、手で二重に持たない
          default = {
            imports = [ ./core/home ] ++ builtins.attrValues features;
          };

          # 用途の組 (profiles/home)。部品を全部読み、有効にする部品を mkDefault で並べるだけの素のモジュール。
          # 名前・値は受け取らない (lib.mkHome を使わない人も import できる。user 名・homeDirectory・stateVersion・git の名前とメールは自分で足す)。
          # 利用者は上に `strata.<部品>.enable = true/false` を足せる
          cli = {
            imports = [
              inputs.self.homeModules.default
              ./profiles/home/cli.nix
            ];
          };
          desktop-hyprland = {
            imports = [
              inputs.self.homeModules.default
              ./profiles/home/desktop-hyprland.nix
            ];
          };
        };

      # ------------------------------------------------------------------
      # 見本の機械 (組 desktop-gnome + cli + desktop-hyprland)。名前は先頭の username・hostname。
      # nixosConfigurations.<hostname>・homeConfigurations.{nixos,genericLinux}・apps.switch は lib.mkHost (machine。home なし) と lib.mkHome (machineHome) が返す。
      # ------------------------------------------------------------------
      nixosConfigurations =
        machine.nixosConfigurations
        // {
          parts-only = partsOnlyNixos;
        }
        // denEval.flake.nixosConfigurations;
      homeConfigurations =
        machineHome.homeConfigurations
        // {
          parts-only = partsOnlyHome;
        }
        // denEval.flake.homeConfigurations;

      # den の namespace strata (機能・組・約束の aspect)。使う側は inputs.den.namespace "strata" [ inputs.strata ] で取り込む
      inherit (denEval.flake) denful;

      apps = machineHome.apps // {
        ${system} = machineHome.apps.${system} // {
          # den の作法のひな形・届き方の一覧の作り直し (den-tools/)
          inherit (denTools.apps) new-feature new-profile gen-den-reach;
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
          # docs/provided.md (組が提供するものの一覧) を、評価から作り直して書き出す。repo の木の中 (または STRATA_REPO) で打つ。
          # 古いと検査 provided-up-to-date が落ちる
          gen-provided = {
            type = "app";
            program = pkgs.lib.getExe (
              pkgs.writeShellApplication {
                name = "strata-gen-provided";
                text = ''
                  repo="''${STRATA_REPO:-$PWD}"
                  if [ ! -d "$repo/docs" ]; then
                    echo "docs/ が無い ($repo)。strata の木の中で打つか、STRATA_REPO=<path> を付ける" >&2
                    exit 1
                  fi
                  install -m 0644 ${providedFile} "$repo/docs/provided.md"
                  echo "strata-gen-provided: $repo/docs/provided.md に書いた" >&2
                '';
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
      packages.${system} = {
        test-nixos-session = import ./tests/nixos-session.nix { inherit inputs pkgs; };
        test-nixos-minimal = import ./tests/nixos-minimal.nix { inherit inputs pkgs; };
      };

      checks.${system} =
        profileChecks
        // denTools.checks
        // {
          # 形の検査・届き方の検査・ひな形の試験 (わざと外した例が検知されること)
          den-selftest =
            if denTools.selftest.problems == [ ] then
              pkgs.runCommand "den-selftest" { } ''
                echo ${homeLib.escapeShellArg (builtins.toJSON denTools.selftest.summary)} > $out
              ''
            else
              throw "den の検査そのものの試験が落ちた:\n${homeLib.concatStringsSep "\n" denTools.selftest.problems}";
        }
        // import ./tests/den-compat.nix {
          lib = homeLib;
          inherit pkgs;
          nixos = inputs.self.nixosConfigurations;
          homes = inputs.self.homeConfigurations;
        }
        // {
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
                stateVersion = "26.05";
                modules = [
                  inputs.self.homeModules.cli
                  {
                    programs.git.settings.user = {
                      name = "Alice";
                      email = "alice@example.invalid";
                    };
                    home.sessionVariables.STRATA_TEST = "1";
                  }
                ];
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

          # mkHost を呼べ、Secure Boot の shim が偽 (shim を使わない機械) で toplevel が評価できる。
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
              throw "mkHost の値が合わない";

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

          # mkHost の消した引数 profile を渡すと止まる。mkHome の消した引数 profile・git も止まる (どれも、渡さなければ通る)。
          eval-rejects-removed-args =
            let
              ok = x: (builtins.tryEval (builtins.unsafeDiscardStringContext x)).success;
              host =
                extra:
                ok (
                  (inputs.self.lib.mkHost (
                    {
                      self = inputs.self;
                      hostname = "alice-box";
                      hardware = ./tests/fixtures/hardware-configuration.nix;
                      stateVersion = "26.05";
                      users.alice.admin = true;
                      modules = [ bootloaderForEval ];
                    }
                    // extra
                  )).nixosConfigurations.alice-box.config.system.build.toplevel.drvPath
                );
              home =
                extra:
                ok (
                  (inputs.self.lib.mkHome (
                    {
                      self = inputs.self;
                      username = "alice";
                      stateVersion = "26.05";
                    }
                    // extra
                  )).homeConfigurations.nixos.activationPackage.drvPath
                );
            in
            if
              host { }
              && !(host { profile = "desktop-gnome"; })
              && home { }
              && !(home { profile = "cli"; })
              && !(home {
                git = {
                  name = "Alice";
                  email = "alice@example.invalid";
                };
              })
            then
              evalCheck "eval-rejects-removed-args" [ ]
            else
              throw "mkHost・mkHome に消した引数 (profile・git) を渡しても止まる (または渡さなくても止まる)";

          # mkHost に home を渡すと、評価が止まる (home なしなら通る)。ユーザの home は mkHome で別に作る。
          eval-mkhost-rejects-home =
            let
              try =
                extra:
                (builtins.tryEval (
                  builtins.unsafeDiscardStringContext
                    (inputs.self.lib.mkHost (
                      {
                        self = inputs.self;
                        hostname = "alice-box";
                        hardware = ./tests/fixtures/hardware-configuration.nix;
                        stateVersion = "26.05";
                        users.alice.admin = true;
                        modules = [ bootloaderForEval ];
                      }
                      // extra
                    )).nixosConfigurations.alice-box.config.system.build.toplevel.drvPath
                )).success;
            in
            if
              try { }
              && !(try {
                home = {
                  username = "alice";
                  stateVersion = "26.05";
                };
              })
            then
              evalCheck "eval-mkhost-rejects-home" [ ]
            else
              throw "mkHost に home を渡しても止まらない (または home なしで止まる)";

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
                      stateVersion = "26.05";
                      # git の CHANGE-ME の検査は features/git/home.nix の assertion (組 cli が git を有効にする)
                      modules = [
                        inputs.self.homeModules.cli
                        {
                          programs.git.settings.user = {
                            name = gitName;
                            email = "alice@example.invalid";
                          };
                        }
                      ];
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

          # ログイン画面の項目 (NixOS の sessionPackages) が strata-hyprland を提供し、版を持たない。既定のセッションは gnome のまま。
          # 項目の Exec は起動役の絶対パス1つだけ (引用符・空白があると GDM が黙って既定のセッションに落ちる)。
          # 起動役は home の現在の世代の strata-hyprland-session を起動するだけで、中身に store のパスを含まない
          # (含むと、home の更新に OS の側が追従する必要が出る)。core/session-entry.nix
          hyprland-session-entry =
            let
              cfg = inputs.self.nixosConfigurations.${hostname}.config;
              pkgsWith = homeLib.filter (
                p: homeLib.elem "strata-hyprland" (p.providedSessions or [ ])
              ) cfg.services.displayManager.sessionPackages;
            in
            if pkgsWith == [ ] then
              throw "${hostname} の displayManager.sessionPackages に strata-hyprland が無い"
            else if cfg.services.displayManager.defaultSession != "gnome" then
              throw "${hostname} の defaultSession が gnome でない (組 desktop-gnome の既定。Hyprland の項目を足しても変わらない)"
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
                # 起動役を偽の HOME で走らせる。(a) 入口が無いとき: 理由と直し方を標準エラーに出し、0 でない値で終わる。(b) 入口が在るとき: それを exec する
                fakehome=$TMPDIR/fakehome
                mkdir -p "$fakehome"
                if HOME="$fakehome" "$launcher" 2> entry.err; then
                  echo "入口が無いのに起動役が 0 で終わった" >&2; exit 1
                fi
                grep -q 'strata: このユーザの home に Hyprland (strata) の入口が無い' entry.err
                grep -q "$fakehome/.local/state/home-manager/gcroots/current-home/home-path/bin/strata-hyprland-session" entry.err
                grep -q 'nix run .#switch' entry.err
                bindir=$fakehome/.local/state/home-manager/gcroots/current-home/home-path/bin
                mkdir -p "$bindir"
                printf '#!%s\necho entry-ran "$@"\n' ${pkgs.runtimeShell} > "$bindir/strata-hyprland-session"
                # 実行権が無い入口は、無いのと同じ扱い
                if HOME="$fakehome" "$launcher" 2>/dev/null; then echo "実行権の無い入口で 0 になった" >&2; exit 1; fi
                chmod +x "$bindir/strata-hyprland-session"
                test "$(HOME="$fakehome" "$launcher")" = "entry-ran"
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
                test "$(jq -r '.contract' "$STRATA_HOST_STAMP")" = 2
                # NixOS 以外は OS の nixpkgs が無いので、印に nixpkgs を載せない
                test "$(jq -r 'has("nixpkgs")' "$STRATA_HOST_STAMP")" = false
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
              nixosConfig = (mkHostAlice { }).nixosConfigurations.alice-box.config;
            in
            if
              on.contract == hostContract.version
              && hostContract.version == 2
              # 版 2: OS の nixpkgs の版が載る (release は lib.trivial.release と同じ)
              && on.nixpkgs.release == nixosConfig.system.nixos.release
              && on.nixpkgs.release == homeLib.trivial.release
              && on.nixpkgs.version == nixosConfig.system.nixos.version
              && homeLib.elem "hyprland" on.features
              && !(homeLib.elem "hyprland" off.features)
            then
              evalCheck "nixos-host-stamp" [
                on
                off
              ]
            else
              throw "NixOS の印 (/etc/strata/host.json) の features が、有効な機能と合わない";

          # 適用の時点の印の検査 (core/home/host-os.nix の activation と同じ mkStampCheck) を、実際に走らせる。
          # 足りる印では何も言わず 0。足りない印・印が無い・contract が違うときは警告を出して 0。strict では非 0。
          host-stamp-check =
            let
              requirements = [ "hyprland" ];
              run =
                strict:
                hostContract.mkStampCheck {
                  inherit pkgs strict requirements;
                  fix = "直し方 $f";
                  release = pkgs.lib.trivial.release;
                };
              enough = pkgs.writeText "enough.json" (hostContract.stampText [ "hyprland" ]);
              lacking = pkgs.writeText "lacking.json" (hostContract.stampText [ ]);
              # 版 1 の印 (古い OS の印を新しい home が読む場面)
              v1Stamp = pkgs.writeText "v1.json" (
                builtins.toJSON {
                  contract = 1;
                  features = [ "hyprland" ];
                }
              );
              nixpkgsStamp =
                release:
                pkgs.writeText "nixpkgs-${release}.json" (
                  hostContract.mkStampText {
                    features = [ "hyprland" ];
                    nixpkgs = {
                      inherit release;
                      version = "${release}.20000101.0000000";
                    };
                  }
                );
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
              # (a) 版 1 の印を読める (nixpkgs の情報なしとして扱う)
              ok ${homeLib.getExe (run false)} ${v1Stamp}
              ok ${homeLib.getExe (run true)} ${v1Stamp}
              # (d) release が同じなら何も出ない。(e) nixpkgs の無い版 2 の印 (NixOS 以外。enough) も何も出ない (上)
              ok ${homeLib.getExe (run false)} ${nixpkgsStamp pkgs.lib.trivial.release}
              ok ${homeLib.getExe (run true)} ${nixpkgsStamp pkgs.lib.trivial.release}
              # (b) release が違うと、両方の版と直し方を出して 0。(c) strict なら 1
              warn_nixpkgs() {
                msg="$(STRATA_HOST_STAMP="$2" "$1" 2>&1)" || { echo "警告だけのはずが非 0 ($2)" >&2; exit 1; }
                case "$msg" in *"nixpkgs の版が離れている"*"OS = 00.01"*"この home = ${pkgs.lib.trivial.release}"*"nix flake update strata"*) ;; *) echo "nixpkgs の警告が出ていない ($2): $msg" >&2; exit 1 ;; esac
                case "$msg" in *"直し方 hyprland"*) echo "機能は足りているのに機能の警告が出た: $msg" >&2; exit 1 ;; esac
              }
              warn_nixpkgs ${homeLib.getExe (run false)} ${nixpkgsStamp "00.01"}
              fail ${homeLib.getExe (run true)} ${nixpkgsStamp "00.01"}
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

          # 組が提供するもの (docs/provided.md) が、評価から作った文と同じ。違えば差分と直し方を出して落とす。
          # 文は docs/provided.nix が評価から作る (パッケージの名前の増減だけを見る。版は入れない)。
          provided-up-to-date =
            pkgs.runCommand "provided-up-to-date"
              {
                nativeBuildInputs = [ pkgs.diffutils ];
              }
              ''
                if ! diff -u ${./docs/provided.md} ${providedFile} > provided.diff; then
                  echo "docs/provided.md が、評価から作った文と違う (左: repo、右: 評価)" >&2
                  cat provided.diff >&2
                  echo "nix run .#gen-provided を打って、docs/provided.md を作り直す" >&2
                  exit 1
                fi
                touch $out
              '';

          # 仕組み (core/) は中身の名前を知らない: core/ だけを store に写した木から lib.nix を読み、mkHost・mkHome が評価できる。
          # features/・profiles/ を import していれば、写した木に無いので評価が落ちる。
          # core だけの home に部品のパッケージが無く、core が持つ option の名前 (options.strata) が決めた一覧と一致する
          # (一覧に無い名前が増えたら、増えた名前を出して落とす。仕組みに中身が混ざり込んだ印)。
          core-alone =
            let
              coreSrc = builtins.path {
                path = ./core;
                name = "strata-core";
              };
              coreLib = import "${coreSrc}/lib.nix" inputs;
              h = coreLib.mkHost {
                self = inputs.self;
                hostname = "core-only-host";
                hardware = ./tests/fixtures/hardware-configuration.nix;
                stateVersion = "26.05";
                users.alice.admin = true;
                modules = [ bootloaderForEval ];
              };
              m = coreLib.mkHome {
                self = inputs.self;
                username = "alice";
                stateVersion = "26.05";
              };
              host = h.nixosConfigurations.core-only-host;
              home = m.homeConfigurations.nixos;
              homeGeneric = m.homeConfigurations.genericLinux;
              # 決めた一覧 (名前の順)。足すときは、仕組みに置くべきものか (中身ではないか) を確かめてから足す
              expectedNixos = [
                "host"
                "sessionEntries"
                "users"
              ];
              expectedHome = [
                "host"
                "hostOs"
                "setupHost"
                "strictHostCheck"
              ];
              nixosNames = homeLib.attrNames host.options.strata;
              homeNames = homeLib.attrNames home.options.strata;
              diff =
                expected: actual:
                homeLib.subtractLists expected actual
                ++ map (n: "(無い) " + n) (homeLib.subtractLists actual expected);
              names = map (p: p.name or (p.pname or "?")) home.config.home.packages;
              leaked = hasFeaturePackage names;
            in
            if diff expectedNixos nixosNames != [ ] then
              throw "core の NixOS の option strata.* が決めた一覧と違う: ${homeLib.concatStringsSep ", " (diff expectedNixos nixosNames)}"
            else if diff expectedHome homeNames != [ ] then
              throw "core の home の option strata.* が決めた一覧と違う: ${homeLib.concatStringsSep ", " (diff expectedHome homeNames)}"
            else if leaked != [ ] then
              throw "core だけの home に部品のパッケージが入っている: ${homeLib.concatStringsSep ", " leaked}"
            else
              evalCheck "core-alone" [
                (drvOf host.config.system.build.toplevel)
                (drvOf home.activationPackage)
                (drvOf homeGeneric.activationPackage)
                names
              ];

          # 約束は外の中身にも開いている: 中身 (ここでは試験用の小さなモジュール) が自分で名乗ると、仕組みに載る。
          #   NixOS の側: provides.example = true → 印の features に example が載る (名前の順)。項目 (sessionEntries) も作られる
          #   home の側 : requires = [ "example" ] で印に無いと、適用の時点の検査が知らせる (host-stamp-check と同じ形)
          #   NixOS 以外: provisioners.example が無いと評価が止まる (builtins.tryEval。eval-change-me と同じ作り)
          contract-open =
            let
              externalNixos = {
                strata.host.provides.example = true;
                strata.sessionEntries.example = {
                  displayName = "Example";
                  desktopNames = [ "Example" ];
                };
              };
              cfgOf = extra: (mkHostAlice extra).nixosConfigurations.alice-box.config;
              stampOf = extra: builtins.fromJSON (cfgOf extra).environment.etc."strata/host.json".text;
              on = stampOf externalNixos;
              off = stampOf { };
              offFalse = stampOf {
                strata.host.provides.example = true;
                strata.host.provides.hyprland = homeLib.mkForce false;
              };
              entryOk = homeLib.any (
                p: homeLib.elem "strata-example" (p.providedSessions or [ ])
              ) (cfgOf externalNixos).services.displayManager.sessionPackages;

              requirements = [ "example" ];
              run =
                strict:
                hostContract.mkStampCheck {
                  inherit pkgs strict requirements;
                  fix = "直し方 $f";
                };
              stampWith = pkgs.writeText "with-example.json" (
                (cfgOf externalNixos).environment.etc."strata/host.json".text
              );
              stampWithout = pkgs.writeText "without-example.json" (
                (cfgOf { }).environment.etc."strata/host.json".text
              );

              # NixOS 以外の home。requires に example を足し、provisioners を足すか足さないか
              genericOk =
                extra:
                (builtins.tryEval (
                  builtins.unsafeDiscardStringContext (mkFeatureHome extra).activationPackage.drvPath
                )).success;
              requiresExample = {
                strata.host.requires = [ "example" ];
              };
            in
            if
              !(on.contract == hostContract.version)
              ||
                on.features != [
                  "example"
                  "hyprland"
                ]
              || off.features != [ "hyprland" ]
              || offFalse.features != [ "example" ]
              || !entryOk
            then
              throw "外の中身が名乗った機能が、印の features・ログインの項目に載らない (または載りすぎる): ${
                builtins.toJSON {
                  inherit
                    on
                    off
                    offFalse
                    entryOk
                    ;
                }
              }"
            else if
              !(genericOk { })
              || !(genericOk {
                imports = [
                  requiresExample
                  { strata.hostOs = homeLib.mkForce "nixos"; }
                ];
              })
            then
              throw "genericLinux でない home が、requires だけで止まる (止まるのは genericLinux だけ)"
            else if genericOk requiresExample then
              throw "genericLinux で requires にあるのに provisioners に無い名前があるのに、評価が止まらない"
            else if
              !(genericOk {
                imports = [ requiresExample ];
                strata.host.provisioners.example = "true";
              })
            then
              throw "genericLinux で provisioners を足しても、評価が止まる"
            else
              pkgs.runCommand "contract-open" { } ''
                ok() {
                  msg="$(STRATA_HOST_STAMP="$2" "$1" 2>&1)"
                  [ -z "$msg" ] || { echo "足りる印なのに出力がある: $msg" >&2; exit 1; }
                }
                warn() {
                  msg="$(STRATA_HOST_STAMP="$2" "$1" 2>&1)" || { echo "警告だけのはずが非 0 ($2)" >&2; exit 1; }
                  case "$msg" in *"用意が足りない"*"直し方 example"*) ;; *) echo "警告が出ていない ($2): $msg" >&2; exit 1 ;; esac
                }
                fail() {
                  if STRATA_HOST_STAMP="$2" "$1" 2>/dev/null; then echo "strict なのに 0 ($2)" >&2; exit 1; fi
                }
                ok ${homeLib.getExe (run false)} ${stampWith}
                ok ${homeLib.getExe (run true)} ${stampWith}
                warn ${homeLib.getExe (run false)} ${stampWithout}
                fail ${homeLib.getExe (run true)} ${stampWithout}
                echo ${homeLib.escapeShellArg (builtins.toJSON { inherit on off; })} > $out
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

          # 見本の機械の home で機能を1つ切っても評価でき、その機能のパッケージが無い。
          feature-profile-hyprland-off =
            let
              h = machineHome.homeConfigurations.nixos.extendModules {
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
              lua = inputs.self.homeConfigurations.nixos.config.xdg.configFile."wezterm/wezterm.lua".source;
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
