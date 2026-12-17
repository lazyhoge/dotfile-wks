# den で組んだ例の機械・home が、今の mkHost・mkHome で組んだものと同じ生成物になることの検査 (評価だけ。ビルドしない。契約の検査だけ小さな script を動かす)。
# flake.nix の checks から呼ぶ。
#
# 引数:
#   lib, pkgs
#   nixos  inputs.self.nixosConfigurations (今の例 example-host と、den の例 example-host-den・example-host-den-bare)
#   homes  inputs.self.homeConfigurations  (今の例 nixos・genericLinux と、den の例)
let
  discard = builtins.unsafeDiscardStringContext;
in
{
  lib,
  pkgs,
  nixos,
  homes,
}:
let
  drvOf = x: discard x.drvPath;
  evalCheck =
    name: value:
    pkgs.runCommand name { } ''
      echo ${lib.escapeShellArg (builtins.toJSON value)} > $out
    '';

  # home.packages の並びだけを名前で揃える。
  # 並びは module を読む順で決まる。今の組み立ては機能を名前順に全部読み、den は組の includes の順に読むので、
  # 同じ機能の集まりでも home.packages の並び (PATH の順) が違い、activationPackage の drvPath が変わる。
  # 揃えるのはこの 1 か所だけ (home.packages の中身は同じで、並びだけ違う)。ほかは何も変えず、drvPath を厳密に比べる。
  sortedPackages =
    h:
    lib.sort (
      a: b: "${a.name}${discard a.outPath}" < "${b.name}${discard b.outPath}"
    ) h.config.home.packages;
  withSortedPackages =
    h: h.extendModules { modules = [ { home.packages = lib.mkForce (sortedPackages h); } ]; };

  hostSame =
    nixos.example-host-den.config.system.build.toplevel.drvPath
    == nixos.example-host.config.system.build.toplevel.drvPath;

  homeCompare =
    legacy: den:
    let
      raw = drvOf legacy.activationPackage == drvOf den.activationPackage;
      sorted =
        drvOf (withSortedPackages legacy).activationPackage
        == drvOf (withSortedPackages den).activationPackage;
    in
    {
      # 並びを揃えなくても同じか (今は違う。並びだけの違い)
      rawEqual = raw;
      # home.packages の並びを揃えたら同じか
      equalWhenPackagesSorted = sorted;
      packagesSameSet =
        lib.sort lib.lessThan (map (p: p.name) legacy.config.home.packages)
        == lib.sort lib.lessThan (map (p: p.name) den.config.home.packages);
    };

  homeNixos = homeCompare homes.nixos homes."example-user@example-host-den";
  homeGeneric = homeCompare homes.genericLinux homes."example-user@example-ubuntu";

  stampFeatures = c: (builtins.fromJSON c.environment.etc."strata/host.json".text).features;
  denHost = nixos.example-host-den.config;
  bareHost = nixos.example-host-den-bare.config;
  denHome = homes."example-user@example-host-den".config;
  bareStamp = pkgs.writeText "bare-host.json" bareHost.environment.etc."strata/host.json".text;
  denStamp = pkgs.writeText "den-host.json" denHost.environment.etc."strata/host.json".text;
  # 適用の時点の検査の呼び出し (home の activation の断片)。本物の検査の script を、印の場所だけ差し替えて走らせる
  stampCheckCmd = denHome.home.activation.strataHostStampCheck.data;
in
{
  # 機械: toplevel の drvPath が同じ (並びの正規化なし。厳密)
  den-matches-legacy-host =
    if hostSame then
      evalCheck "den-matches-legacy-host" (drvOf nixos.example-host-den.config.system.build.toplevel)
    else
      throw "den の例の機械 (example-host-den) の toplevel が、今の例 (example-host) と違う。nix-diff で見る";

  # home: activationPackage の drvPath が同じ (nixos・genericLinux の両方)。home.packages の並びだけ揃えて比べる (上の説明)
  den-matches-legacy-home =
    if
      homeNixos.equalWhenPackagesSorted
      && homeGeneric.equalWhenPackagesSorted
      && homeNixos.packagesSameSet
      && homeGeneric.packagesSameSet
    then
      evalCheck "den-matches-legacy-home" {
        nixos = homeNixos;
        genericLinux = homeGeneric;
      }
    else
      throw "den の例の home が、今の例 (nixos・genericLinux) と違う (home.packages の並びを揃えても違う)。nix-diff で見る: ${
        builtins.toJSON { inherit homeNixos homeGeneric; }
      }";

  # 約束が den の形でも働く: 印に hyprland が載り、home が hyprland を求め、足りない機械に向けると適用の時点の検査が文言を出す
  den-contract =
    let
      ok =
        stampFeatures denHost == [ "hyprland" ]
        && stampFeatures denHost == stampFeatures nixos.example-host.config
        && denHome.strata.host.requires == [ "hyprland" ]
        && stampFeatures bareHost == [ ];
    in
    if !ok then
      throw "den の形で約束が働いていない (印の features・home の requires)"
    else
      pkgs.runCommand "den-contract" { } ''
        # 揃っている機械: 何も言わない
        export STRATA_HOST_STAMP=${denStamp}
        { ${stampCheckCmd} } 2> ok.log
        [ ! -s ok.log ] || { echo "揃っているのに文言が出た:"; cat ok.log; exit 1; }
        # Hyprland の項目を選んでいない機械: 足りない機能の文言が出る (既定は警告だけで 0 を返す)
        export STRATA_HOST_STAMP=${bareStamp}
        { ${stampCheckCmd} } 2> bare.log
        grep -q "OS の側が用意していない機能: hyprland" bare.log || { echo "文言が出ない:"; cat bare.log; exit 1; }
        cp bare.log $out
      '';
}
