# 呼ぶ側の flake が使う組み立ての関数。flake の `lib` 出力として出す。2つに分かれる。
#
#   mkHome  ユーザの単位。home-manager の設定だけ (NixOS でも Ubuntu などでも同じ)
#   mkHost  機械の単位。NixOS の設定 (OS とハード)。home は受け取らない (ユーザの flake が mkHome を別に呼ぶ)
#
#   outputs = inputs: inputs.strata.lib.mkHome { self = inputs.self; ... };
#   outputs = inputs: inputs.strata.lib.mkHost { self = inputs.self; ... };
#
# 仕組み (core/) だけを読む。中身 (features の部品・profiles の組・外の repo のモジュール) の名前は知らず、
# 呼ぶ側が `modules` にモジュールとして渡す (例: strata.nixosModules.profile-workstation)。
# 名前・ホームディレクトリ・hostName・stateVersion は、ここが小さなモジュールとして足す (specialArgs は使わない)。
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

  mkHome =
    {
      # 呼ぶ側の flake (inputs.self)。`nix run .#switch` が当てる flake を指す
      self,
      username,
      # 必須。既定値を持たない (strata の更新で黙って変わらないように)
      stateVersion,
      homeDirectory ? "/home/${username}",
      system ? "x86_64-linux",
      # 中身 (部品・組・自分の追加)。何も渡さなければ、strata の部品のパッケージが1つも無い home になる。
      # 例: [ strata.homeModules.profile-workstation { programs.git.settings.user = { name = …; email = …; }; } ]
      modules ? [ ],
      # 受け取らない。渡されたら止める (消した引数)
      profile ? null,
      git ? null,
    }:
    let
      pkgs = inputs.nixpkgs.legacyPackages.${system};
      guard =
        x:
        if profile != null then
          throw "mkHome は profile を受け取らない。中身は modules に渡す (例: strata.homeModules.profile-workstation)"
        else if git != null then
          throw "mkHome は git を受け取らない。modules に `{ programs.git.settings.user = { name = …; email = …; }; }` を書く"
        else
          guardUnset "username" [ username ] x;

      mkConfig =
        hostOs:
        guard (
          inputs.home-manager.lib.homeManagerConfiguration {
            pkgs = import inputs.nixpkgs {
              inherit system;
              config.allowUnfree = true;
            };
            modules = [
              {
                strata.hostOs = hostOs;
                home = { inherit username homeDirectory stateVersion; };
              }
            ]
            ++ modules
            # 仕組み (core)。modules が homeModules.default を読んでいれば、そちらも同じファイルを読むので重複は除かれる。
            # home.packages の並びは、そのファイルを最初に見つけた深さで決まる。浅い所 (先頭) に置くと、中身を載せた home の並びが
            # 変わり、生成物の drvPath が変わる。そのため、わざと2段の入れ子の奥で読む (中身が先に読んでいれば、そちらの位置になる)
            ++ [ { imports = [ { imports = [ ./home ]; } ]; } ];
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
      system ? "x86_64-linux",
      # 中身 (部品・組) とこの機械の値と追加 (Secure Boot の shim・ESP の位置など)。
      # 例: [ strata.nixosModules.profile-workstation { boot.loader.systemd-boot.enable = true; } ]
      modules ? [ ],
      # 受け取らない。渡されたら止める (ユーザの home は、ユーザの flake が lib.mkHome で別に作る)
      home ? null,
      # 受け取らない。渡されたら止める (消した引数)
      profile ? null,
    }:
    let
      guard = guardUnset "hostname・users のユーザ名" ([ hostname ] ++ lib.attrNames users);
      checked =
        x:
        if home != null then
          throw "mkHost は home を受け取らない。ユーザの flake を templates.home で別に作り、lib.mkHome を呼ぶ (README の B)"
        else if profile != null then
          throw "mkHost は profile を受け取らない。中身は modules に渡す (例: strata.nixosModules.profile-workstation)"
        else
          guard x;

      outputs = {
        nixosConfigurations.${hostname} = inputs.nixpkgs.lib.nixosSystem {
          inherit system;
          modules = [
            ./nixos
            hardware
            {
              networking.hostName = hostname;
              system.stateVersion = stateVersion;
              strata.users = users;
            }
          ]
          ++ modules;
        };
      };
    in
    lib.mapAttrs (_: checked) outputs;
in
{
  inherit mkHome mkHost;
}
