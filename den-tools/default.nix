# den の作法を守らせる道具 (形の検査・届き方の検査・ひな形)。strata の `lib.denTools` として出す。
# strata 自身も、同じものを使う (flake.nix)。使う側 (~/.dotfile・会社の flake) は、自分の den/ に同じ検査とひな形を持てる。
#
#   inputs.strata.lib.denTools {
#     pkgs = ...;                 # 検査の derivation と道具を作る nixpkgs
#     den = config.den;           # den の評価 (module の中の config.den。検査は den.ful.<namespace> と den.hosts・den.homes を読む)
#     namespace = "mine";         # 自分の namespace の名前 (strata 以外でもよい)
#     root = ./den;               # features/・profiles/・core.nix を置いている所 (flake の木の中の path)
#     allow = [ { file; rule; reason; } ];   # 形の検査の例外 (理由つき。無ければ [ ])
#     extraFileArgs = [ "username" ];   # 自分の den の評価に渡している追加の引数 (機能のファイルが受け取ってよい名前。無ければ [ ])
#     nixos = ...;                # nixosConfigurations (届き方の一覧のパッケージ用。無ければ { })
#     homes = ...;                # homeConfigurations (同上)
#     reachDoc = ./docs/den-reach.md;        # 届き方の一覧 (あれば、古いと検査が落ちる。無ければ一覧の検査はしない)
#     rootDir = "den";            # 道具の既定の置き場 (実行時の相対 path。--root で変えられる)
#     docPath = "docs/den-reach.md";         # gen-den-reach が書く先
#   }
#   => { checks (den-shape・den-reach・den-reach-up-to-date); apps (new-feature・new-profile・gen-den-reach); selftest }
#
# 検査そのものの試験 (selftest) は strata の checks が回す。使う側は回さなくてよい (同じ道具なので)。
inputs:
let
  inherit (inputs.nixpkgs) lib;
  shape = import ./shape.nix { inherit lib; };
  reach = import ./reach.nix { inherit lib; };
  scaffold = import ./scaffold.nix { inherit lib; };
  selftest = import ./selftest.nix {
    inherit
      lib
      inputs
      shape
      reach
      scaffold
      ;
  };
in
{
  pkgs,
  den,
  namespace,
  root,
  allow ? [ ],
  extraFileArgs ? [ ],
  nixos ? { },
  homes ? { },
  reachDoc ? null,
  basePackages ? {
    nixos = [ ];
    home = [ ];
  }, # 土台だけの機械・home のパッケージ名 (一覧からこの分を除く。無ければ全部載せる)
  rootDir ? "den",
  docPath ? "docs/den-reach.md",
  namespaces ? null,
}:
let
  nss = if namespaces == null then lib.attrNames den.ful else namespaces;
  declared = lib.subtractLists shape.metaKeys (lib.attrNames den.ful.${namespace});

  shapeViolations = shape.violations {
    ns = namespace;
    tree = shape.treeOf root;
    inherit declared allow extraFileArgs;
    # den の評価にあるほかの namespace (使う側が取り込んだ strata など) は、機能のファイルが引数に受けてよい
    otherNamespaces = lib.genAttrs (lib.remove namespace nss) (
      n: lib.subtractLists shape.metaKeys (lib.attrNames den.ful.${n})
    );
  };
  entities = reach.entities {
    inherit den;
    namespaces = nss;
  };
  reachViolations =
    map (v: v // { where = "flake 全体"; }) (reach.flakeProblems den)
    ++ lib.concatMap (e: map (v: v // { where = e.label; }) e.violations) entities;
  docFile = pkgs.writeText "den-reach.md" (
    reach.docText {
      inherit
        lib
        entities
        nixos
        homes
        ;
      namespaces = nss;
      inherit basePackages;
    }
  );

  evalCheck =
    name: value:
    pkgs.runCommand name { } ''
      echo ${lib.escapeShellArg (builtins.toJSON value)} > $out
    '';

  templates = pkgs.linkFarm "den-templates" (
    lib.mapAttrsToList (name: text: {
      inherit name;
      path = pkgs.writeText name text;
    }) scaffold.templateFiles
  );

  mkApp = name: text: {
    type = "app";
    program = lib.getExe (
      pkgs.writeShellApplication {
        name = "strata-${name}";
        inherit text;
      }
    );
  };

  # 共通の引数の読み取り (new-feature・new-profile)
  argParse = ''
    ns=${lib.escapeShellArg namespace}
    root=${lib.escapeShellArg rootDir}
    name=""
    nixos=0
    darwin=0
    home=0
    die() { echo "$1" >&2; exit 1; }
    while [ $# -gt 0 ]; do
      case "$1" in
        --nixos) nixos=1 ;;
        --darwin) darwin=1 ;;
        --home) home=1 ;;
        --ns) [ $# -ge 2 ] || die "--ns に値が要る"; ns="$2"; shift ;;
        --root) [ $# -ge 2 ] || die "--root に値が要る"; root="$2"; shift ;;
        -h|--help) echo "$usage"; exit 0 ;;
        -*) echo "知らない引数: $1" >&2; echo "$usage" >&2; exit 2 ;;
        *) [ -z "$name" ] || die "名前は 1 つだけ ($name と $1)"; name="$1" ;;
      esac
      shift
    done
    [ -n "$name" ] || { echo "$usage" >&2; exit 2; }
    [[ $name =~ ^[a-z][a-z0-9-]*$ ]] || die "名前は小文字・数字・ハイフンだけで、先頭は小文字 ($name)"
    [[ $ns =~ ^[a-z][a-z0-9-]*$ ]] || die "namespace の名前が不正 ($ns)"
    [ -d "$root" ] || die "$root が無い (repo の根で打つか、--root <den/ のあるディレクトリ> を付ける)"
    for existing in "$root/features/$name.nix" "$root/profiles/$name.nix" ; do
      [ ! -e "$existing" ] || die "既にある: $existing (何もしなかった)"
    done
  '';
  nextSteps = ''
    echo "作った: $target"
    echo "次に打つ:"
    echo "  git add $target"
    echo "  nix flake check    # 形の検査 (den-shape) と届き方の検査 (den-reach) が通ることを確かめる"
  '';

  newFeature = mkApp "new-feature" ''
    usage='使い方: new-feature <名前> [--nixos] [--darwin] [--home] [--ns <namespace>] [--root <dir>]
      den/features/<名前>.nix を作る。指定した OS の種類の分 (nixos・darwin・home) だけを持つ。1 つ以上の指定が要る。
      名前は小文字・数字・ハイフンだけ。既にあれば何もせず失敗する。'
    ${argParse}
    [ $((nixos + darwin + home)) -gt 0 ] || die "--nixos・--darwin・--home のどれかを 1 つ以上指定する"
    mkdir -p "$root/features"
    target="$root/features/$name.nix"
    sed -e "s/@NS@/$ns/g" -e "s/@NAME@/$name/g" "${templates}/feature-$nixos$darwin$home.nix" > "$target"
    ${nextSteps}
  '';
  newProfile = mkApp "new-profile" ''
    usage='使い方: new-profile <名前> [--ns <namespace>] [--root <dir>]
      den/profiles/<名前>.nix を作る (includes だけを持つ aspect)。名前は小文字・数字・ハイフンだけ。既にあれば何もせず失敗する。'
    ${argParse}
    [ $((nixos + darwin + home)) -eq 0 ] || die "new-profile に --nixos・--darwin・--home は使えない (組は includes だけ)"
    mkdir -p "$root/profiles"
    target="$root/profiles/$name.nix"
    sed -e "s/@NS@/$ns/g" -e "s/@NAME@/$name/g" "${templates}/profile.nix" > "$target"
    ${nextSteps}
  '';
  genReach = mkApp "gen-den-reach" ''
    repo="''${STRATA_REPO:-$PWD}"
    mkdir -p "$(dirname "$repo/${docPath}")"
    install -m 0644 ${docFile} "$repo/${docPath}"
    echo "gen-den-reach: $repo/${docPath} に書いた" >&2
  '';
in
{
  inherit selftest;
  checks = {
    den-shape =
      if shapeViolations == [ ] then
        evalCheck "den-shape" { inherit namespace declared; }
      else
        throw "形の検査 (den-shape) が落ちた。決まりは AGENTS.md:\n${shape.report shapeViolations}";
    den-reach =
      if reachViolations == [ ] then
        evalCheck "den-reach" (map (e: e.label) entities)
      else
        throw "届き方の検査 (den-reach) が落ちた (選んだのに何も届かない = 置き場の間違い。AGENTS.md の「落とし穴」):\n${
          lib.concatMapStringsSep "\n" (v: "  - [${v.rule}] ${v.where}: ${v.msg}") reachViolations
        }";
  }
  // lib.optionalAttrs (reachDoc != null) {
    den-reach-up-to-date = pkgs.runCommand "den-reach-up-to-date" { } ''
      if ! diff -u ${reachDoc} ${docFile} > reach.diff; then
        echo "${docPath} が、評価から作った文と違う (左: repo、右: 評価)" >&2
        cat reach.diff >&2
        echo "nix run .#gen-den-reach を打って、${docPath} を作り直す" >&2
        exit 1
      fi
      touch $out
    '';
  };
  apps = {
    new-feature = newFeature;
    new-profile = newProfile;
    gen-den-reach = genReach;
  };
}
