# 呼ぶ側の flake が使う組み立ての関数。flake の `lib` 出力として出す。2つに分かれる。
#
#   mkHome  ユーザの単位。home-manager の設定だけ (NixOS でも Ubuntu などでも同じ)
#   mkHost  機械の単位。NixOS の設定 (OS とハード)。home を渡すと mkHome の出力も一緒に返す
#
#   outputs = inputs: inputs.strata.lib.mkHome { self = inputs.self; ... };
#   outputs = inputs: inputs.strata.lib.mkHost { self = inputs.self; ... };
#
# 役割 (profiles/<名前>) は名前・値を受け取らない素のモジュールで、名前・ホームディレクトリ・git の値・
# hostName・stateVersion は、ここが小さなモジュールとして足す (specialArgs は使わない)。
# nixpkgs・home-manager は strata (この repo) の input を使うので、呼ぶ側の flake は input を strata の1つだけにできる。
inputs:
let
  inherit (inputs.nixpkgs) lib;
  placeholder = "CHANGE-ME";

  # ひな形の CHANGE-ME が残っていたら、評価の時点で分かる文言で止める
  guardUnset =
    what: values: x:
    if lib.elem placeholder values then
      throw "flake.nix の ${what} に ${placeholder} が残っている。自分の値に書き換えてから当てる"
    else
      x;

  # 役割の名前から、役割のモジュールを引く。null は役割なし (部品だけを読む)
  roleModule =
    layer: profile:
    if profile == null then
      inputs.self."${layer}Modules".default
    else
      inputs.self."${layer}Modules"."profile-${profile}"
        or (throw "strata に ${layer} の役割 ${profile} は無い");

  mkHome =
    {
      # 呼ぶ側の flake (inputs.self)。`nix run .#switch` が当てる flake を指す
      self,
      username,
      # { name, email }
      git,
      # 必須。既定値を持たない (strata の更新で黙って変わらないように)
      stateVersion,
      # 役割。null なら役割なし (modules で部品を自分で選ぶ)
      profile ? "workstation",
      homeDirectory ? "/home/${username}",
      system ? "x86_64-linux",
      # 自分の追加 (ソフト・設定・機能を切る行)
      modules ? [ ],
    }:
    let
      pkgs = inputs.nixpkgs.legacyPackages.${system};
      guard = guardUnset "username・git.name・git.email" [
        username
        git.name
        git.email
      ];

      mkConfig =
        hostOs:
        guard (
          inputs.home-manager.lib.homeManagerConfiguration {
            pkgs = import inputs.nixpkgs {
              inherit system;
              config.allowUnfree = true;
            };
            modules = [
              (roleModule "home" profile)
              {
                strata.hostOs = hostOs;
                home = { inherit username homeDirectory stateVersion; };
                # git の名前とメールは利用者が決める (部品には入れない)
                programs.git.settings.user = { inherit (git) name email; };
              }
            ]
            ++ modules;
          }
        );

      # `nix run .#switch`: ホストの OS を判定して、合う home-manager の入口を当てる。
      # 判定は /etc/NIXOS の有無 (NixOS が置く印)。STRATA_HOST_OS=nixos|genericLinux で上書きできる。
      # flake の場所は、呼ぶ側の flake 自身 (self) を使う。
      # `nix run ~/.dotfile#switch` でも flake の中の `nix run .#switch` でも、別の flake と取り違えず、
      # 評価した中身と当てる中身が一致する (作業ツリーの未 commit の変更も含む)。
      # 手元の可変なディレクトリを使いたいときは STRATA_FLAKE=<path> で上書きする。
      # home-manager は、strata が lock した版 (inputs.home-manager) を使う。
      switch = pkgs.writeShellApplication {
        name = "strata-switch";
        runtimeInputs = [ inputs.home-manager.packages.${system}.home-manager ];
        text = ''
          host_os="''${STRATA_HOST_OS:-}"
          if [ -z "$host_os" ]; then
            if [ -e "''${STRATA_NIXOS_MARKER:-/etc/NIXOS}" ]; then host_os=nixos; else host_os=genericLinux; fi
          fi
          case "$host_os" in
            nixos) name=nixos ;;
            genericLinux) name=genericLinux ;;
            *) echo "STRATA_HOST_OS は nixos か genericLinux: $host_os" >&2; exit 1 ;;
          esac
          flake="''${STRATA_FLAKE:-${self}}"
          echo "strata-switch: ホストの OS = $host_os, 入口 = $flake#$name" >&2
          exec home-manager switch --flake "$flake#$name" "$@"
        '';
      };
    in
    {
      # 単独の home-manager。NixOS の switch とは別に当てる。
      # 中身の部品は同じで、違いは strata.hostOs (ホストの OS) だけ。
      #   nixos: NixOS の上。 genericLinux: Ubuntu など NixOS 以外の上。
      # どちらを選ぶかは `nix run .#switch` が /etc/NIXOS で自動で決める。
      homeConfigurations = {
        nixos = mkConfig "nixos";
        genericLinux = mkConfig "genericLinux";
      };

      # CHANGE-ME のままなら、switch の中身を作る前に止める
      apps.${system}.switch = {
        type = "app";
        program = guard (lib.getExe switch);
      };
    };

  # mkHost に home を渡したとき、OS の側 (NixOS) と home の食い違いを、評価の時点で分かる文言で止める
  # (assertions なので、toplevel の評価が落ちる)。
  #  - home が OS の側の用意を求める機能 (strata.hostRequirements) が、NixOS の側で有効であること
  #  - fcitx5 は、NixOS の側と home の側の、ちょうど一方だけで有効にすること (両方真は止める。両方偽は入力方式を使わない構成として通す)
  # 約束の正本は host-contract.nix。適用の時点の検査 (印) は、mkHost を使わない人のために別に在る。
  homeConsistency =
    homeConfig:
    { config, ... }:
    {
      assertions =
        map (f: {
          assertion = config.strata.${f}.enable;
          message = "mkHost に渡した home が OS の側の用意を求める機能 ${f} が、この機械 (NixOS) で有効でない。modules に strata.${f}.enable = true を足す (home 側で ${f} を使わないなら、home の modules で strata.${f}.enable = false にする)";
        }) homeConfig.strata.hostRequirements
        ++ [
          {
            assertion = !(config.strata.fcitx5.enable && homeConfig.strata.fcitx5.enable);
            message = "fcitx5 が NixOS の側 (strata.fcitx5.enable) と mkHost に渡した home (strata.fcitx5.enable) の両方で有効。どちらか一方だけにする (入力方式を使わないなら両方 false)";
          }
        ];
    };

  mkHost =
    {
      # 呼ぶ側の flake (inputs.self)
      self,
      hostname,
      # hardware-configuration.nix のパス、または NixOS モジュール
      hardware,
      # 必須。既定値を持たない (strata の更新で黙って変わらないように)
      stateVersion,
      # この機械にアカウントを作るユーザ。`{ alice = { admin = true; }; bob = { }; }` (admin で wheel)
      users,
      # 役割。null なら役割なし
      profile ? "workstation",
      system ? "x86_64-linux",
      # この機械の値と追加 (Secure Boot の shim・ESP の位置など)
      modules ? [ ],
      # 任意。mkHome の引数 (self・system は省く)。渡すと、同じ lock で mkHome の出力も一緒に返す。
      # home.username は users に居ること
      home ? null,
    }:
    let
      guard = guardUnset "hostname・users のユーザ名" ([ hostname ] ++ lib.attrNames users);
      homeUserMissing = home != null && !(users ? ${home.username});
      checked =
        x:
        if homeUserMissing then
          throw "mkHost の home.username (${home.username}) が users に居ない。users に足す (users = { ${home.username} = { }; })"
        else
          guard x;

      homeOutputs = lib.optionalAttrs (home != null) (mkHome ({ inherit self system; } // home));

      outputs = {
        nixosConfigurations.${hostname} = inputs.nixpkgs.lib.nixosSystem {
          inherit system;
          modules = [
            hardware
            (roleModule "nixos" profile)
            {
              networking.hostName = hostname;
              system.stateVersion = stateVersion;
              strata.users = users;
            }
          ]
          ++ lib.optional (home != null) (homeConsistency homeOutputs.homeConfigurations.nixos.config)
          ++ modules;
        };
      }
      // homeOutputs;
    in
    lib.mapAttrs (_: checked) outputs;
in
{
  inherit mkHome mkHost;
}
