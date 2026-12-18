# 使う側 (と strata 自身) の flake が、den の評価に足す module。flake の出力 `denModules` として出す。
#
#   denModules.default  使う側が足す 1 行。base に、namespace strata の取り込みを足したもの
#   denModules.base     使う側と strata 自身が共通で使う糊 (namespace の取り込みを除く。strata 自身は den/namespace.nix で namespace を宣言する)
#
# 使う側の flake の評価:
#   modules = [ inputs.den.flakeModule inputs.strata.denModules.default (inputs.import-tree ./den) ];
#   specialArgs = { inherit inputs; };   # inputs.self は、使う側の flake 自身 (nix run .#switch が当てる flake)
#
# base が足すもの (どれも使う側が上書きできる優先度。mkDefault):
#   - den.migrations.user-host-content.acknowledged = true
#       ユーザの aspect の OS の分を機械へ届けない (den の移行用の既定 user-aspects を切る。OS の分は機械の aspect が選ぶ)。
#       立てないと、機械の生成物が変わる (AGENTS.md の落とし穴)
#   - den.schema.home (単独の home の既定): osConfig を渡さない instantiate と、unfree を許す pkgs
#   - flake.apps.<system>.switch: `nix run .#switch`。strata が lock した home-manager で
#       `home-manager switch --flake <この flake>#"$USER@$(hostname)"` を打つ (引数はそのまま渡す)。
#       <system> は den.homes に宣言した system。STRATA_FLAKE=<path> で当てる flake を差し替えられる
#
# strataInputs は strata 自身の inputs (flake.nix の inputs)。
strataInputs:
let
  inherit (strataInputs.nixpkgs) lib;

  base =
    { config, inputs, ... }:
    {
      # flake.apps を、system ごとに複数の module の分を足し合わせる型にする (den の仕組み)。
      # 無いと、使う側の module が flake.apps.<system> を書いたとき、こちらの分 (switch) が黙って消える (den の flake の出力の既定は浅い上書き)。
      # 使う側が同じ module を自分でも imports すると、option の二重の宣言で落ちる (imports しない)
      imports = [ strataInputs.den.flakeOutputs.apps ];

      config = {
        den.migrations.user-host-content.acknowledged = lib.mkDefault true;

        # home は OS とは別に当てる単独の home-manager。osConfig は渡さない
        # (den は `<ユーザ>@<機械>` の機械が den.hosts にあると、既定で osConfig を渡す)。pkgs は unfree を許す
        den.schema.home =
          { home, ... }:
          {
            config.pkgs = lib.mkDefault (
              import strataInputs.nixpkgs {
                inherit (home) system;
                config.allowUnfree = true;
              }
            );
            config.instantiate = lib.mkDefault strataInputs.home-manager.lib.homeManagerConfiguration;
          };

        flake.apps = lib.genAttrs (lib.attrNames config.den.homes) (
          system:
          let
            pkgs = strataInputs.nixpkgs.legacyPackages.${system};
          in
          {
            switch = {
              type = "app";
              program = lib.getExe (
                pkgs.writeShellApplication {
                  name = "strata-switch";
                  runtimeInputs = [ strataInputs.home-manager.packages.${system}.home-manager ];
                  text = ''
                    # 当てる flake は、呼ぶ側の flake 自身。`nix run ~/path#switch` でも flake の中の `nix run .#switch` でも、
                    # 別の flake と取り違えず、評価した中身と当てる中身が一致する (作業ツリーの未 commit の変更も含む)。
                    # 手元の可変なディレクトリを使いたいときは STRATA_FLAKE=<path> で上書きする。
                    flake="''${STRATA_FLAKE:-${inputs.self}}"
                    name="''${USER:-$(id -un)}@$(hostname)"
                    if ! names="$(nix eval --json "$flake#homeConfigurations" --apply builtins.attrNames)"; then
                      echo "strata-switch: $flake#homeConfigurations を評価できない (上のエラーを見る)" >&2
                      exit 1
                    fi
                    case "$names" in
                      *"\"$name\""*) ;;
                      *)
                        echo "strata-switch: この flake に home の出力 $name が無い ($flake)。ある出力名: $names" >&2
                        echo "  den.homes に \"$name\" を足す (ユーザ名@ホスト名。ホスト名は hostname の出力)" >&2
                        exit 1
                        ;;
                    esac
                    echo "strata-switch: 入口 = $flake#$name" >&2
                    exec home-manager switch --flake "$flake#$name" "$@"
                  '';
                }
              );
            };
          }
        );
      };
    };
in
{
  inherit base;
  default = {
    imports = [
      base
      (strataInputs.den.namespace "strata" [ strataInputs.self ])
    ];
  };
}
