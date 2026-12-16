# 機械ごとの flake が呼ぶ組み立ての関数。flake の `lib` 出力として出す。
#
#   outputs = inputs: inputs.base.lib.mkMachine { self = inputs.self; ... };
#
# この repo の「標準の機械」(profiles/workstation) を、名前・hardware・git の値・
# 追加のモジュールだけ差し替えて組む。nixpkgs・home-manager はこの repo (base) の input を使うので、
# 機械ごとの flake は input を base の1つだけにできる。
inputs:
let
  inherit (inputs.nixpkgs) lib;
  placeholder = "CHANGE-ME";
in
{
  mkMachine =
    {
      # 呼ぶ側の flake (inputs.self)。`nix run .#switch` が当てる flake を指す
      self,
      username,
      hostname,
      # hardware-configuration.nix のパス、または NixOS モジュール
      hardware,
      # { name, email }
      git,
      system ? "x86_64-linux",
      # 追加の NixOS モジュール・home-manager モジュール (非公開の設定はここに足す)
      nixosModules ? [ ],
      homeModules ? [ ],
    }:
    let
      pkgs = inputs.nixpkgs.legacyPackages.${system};

      # ひな形の CHANGE-ME が残っていたら、評価の時点で分かる文言で止める
      unset = lib.filter (v: v == placeholder) [
        username
        hostname
        git.name
        git.email
      ];
      guard =
        x:
        if unset != [ ] then
          throw "flake.nix の username・hostname・git.name・git.email に ${placeholder} が残っている。自分の値に書き換えてから当てる"
        else
          x;

      mkHome =
        base:
        guard (
          inputs.home-manager.lib.homeManagerConfiguration {
            pkgs = import inputs.nixpkgs {
              inherit system;
              config.allowUnfree = true;
            };
            extraSpecialArgs = {
              inherit inputs username git;
            };
            modules = [
              ../profiles/workstation/home.nix
              { strata.hostOs = base; }
            ]
            ++ homeModules;
          }
        );

      # `nix run .#switch`: 土台の OS を判定して、合う home-manager の入口を当てる。
      # 判定は /etc/NIXOS の有無 (NixOS が置く印)。LH_BASE=nixos|generic で上書きできる。
      # flake の場所は、呼ぶ側の flake 自身 (self) を使う。
      # `nix run ~/.dotfile#switch` でも flake の中の `nix run .#switch` でも、別の flake と取り違えず、
      # 評価した中身と当てる中身が一致する (作業ツリーの未 commit の変更も含む)。
      # 手元の可変なディレクトリを使いたいときは LH_FLAKE=<path> で上書きする。
      # home-manager は、base が lock した版 (inputs.home-manager) を使う。
      switch = pkgs.writeShellApplication {
        name = "lh-switch";
        runtimeInputs = [ inputs.home-manager.packages.${system}.home-manager ];
        text = ''
          base="''${LH_BASE:-}"
          if [ -z "$base" ]; then
            if [ -e "''${LH_NIXOS_MARKER:-/etc/NIXOS}" ]; then base=nixos; else base=generic; fi
          fi
          case "$base" in
            nixos) name=nixos ;;
            generic) name=generic ;;
            *) echo "LH_BASE は nixos か generic: $base" >&2; exit 1 ;;
          esac
          flake="''${LH_FLAKE:-${self}}"
          echo "lh-switch: 土台 = $base, 入口 = $flake#$name" >&2
          exec home-manager switch --flake "$flake#$name" "$@"
        '';
      };

      # CHANGE-ME のままなら、switch の中身を作る前に止める
      switchProgram = guard (lib.getExe switch);
    in
    {
      nixosConfigurations.${hostname} = guard (
        inputs.nixpkgs.lib.nixosSystem {
          inherit system;
          modules = [
            hardware
            ../profiles/workstation/nixos.nix
          ]
          ++ nixosModules;
          specialArgs = {
            inherit inputs username hostname;
          };
        }
      );

      # 単独の home-manager。NixOS の switch とは別に当てる。
      # 中身の部品は同じで、違いは strata.hostOs (土台の OS) だけ。
      #   nixos: NixOS の上。 generic: Ubuntu など NixOS 以外の上。
      # どちらを選ぶかは `nix run .#switch` が /etc/NIXOS で自動で決める。
      homeConfigurations = {
        nixos = mkHome "nixos";
        generic = mkHome "generic";
      };

      apps.${system}.switch = {
        type = "app";
        program = switchProgram;
      };
    };
}
