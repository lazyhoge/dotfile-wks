# 組 (profiles) が何を提供するかの一覧 (docs/provided.md) の文を、評価から作る。
# 手で書くとずれるので、評価から作り、検査 provided-up-to-date (flake.nix) が repo の docs/provided.md と同じかを見る。
# 書き出す入口: `nix run .#gen-provided`。
#
# 版 (パッケージのバージョン・store のハッシュ) は入れない。nixpkgs を更新するたびに検査が落ちないように、名前の増減だけを見る。
#
# 引数:
#   lib          nixpkgs の lib
#   nixosModules inputs.self.nixosModules (組 minimal・desktop-gnome を使う)
#   homeModules  inputs.self.homeModules (組 cli・desktop-hyprland を使う)
#   mkHostWith   modules と追加の値から、評価用の機械 (nixosConfigurations.alice-box を持つ) を作る関数 (flake.nix)
#   mkFeatureHome 追加のモジュールから、評価用の home を作る関数 (flake.nix)
{
  lib,
  nixosModules,
  homeModules,
  mkHostWith,
  mkFeatureHome,
}:
let
  # 組の一覧 (足すときは、ここに行を足す)
  nixosProfiles = [
    "minimal"
    "desktop-gnome"
  ];
  homeProfiles = [
    "cli"
    "desktop-hyprland"
  ];

  nixosConfigOf = modules: (mkHostWith modules { }).nixosConfigurations.alice-box;
  # home の評価は hostOs = nixos で作る (genericLinux は strata-setup-host が増える。NixOS の機械に載せる home を見せる)
  homeOf =
    modules:
    mkFeatureHome {
      imports = modules;
      strata.hostOs = lib.mkForce "nixos";
    };

  isFeature = v: builtins.isAttrs v && v ? enable && builtins.isBool v.enable;
  featuresOf = strata: lib.filterAttrs (_: isFeature) strata;
  enabledOf = strata: lib.attrNames (lib.filterAttrs (_: v: v.enable) (featuresOf strata));
  disabledOf = strata: lib.attrNames (lib.filterAttrs (_: v: !v.enable) (featuresOf strata));

  nameOf = p: lib.getName p;
  namesOf = ps: lib.unique (lib.sort lib.lessThan (map nameOf (lib.filter lib.isDerivation ps)));

  bullets = items: if items == [ ] then "- (なし)\n" else lib.concatMapStrings (i: "- ${i}\n") items;
  codes = map (n: "`${n}`");
  yesNo = b: if b then "有効" else "無効";

  # core だけの機械 (何も足さない) のパッケージの名前。OS の側は、これとの差を出す
  coreOnlyNames = namesOf (nixosConfigOf [ ]).config.environment.systemPackages;

  nixosSection =
    name:
    let
      c = nixosConfigOf [ nixosModules.${name} ];
      cfg = c.config;
      added = lib.subtractLists coreOnlyNames (namesOf cfg.environment.systemPackages);
      input = cfg.i18n.inputMethod;
    in
    ''
      ### OS の側: `${name}` (`strata.nixosModules.${name}`)

      有効になる部品:

      ${bullets (map (n: "`strata.${n}.enable`") (enabledOf cfg.strata))}
      足されるパッケージ (core だけの機械との差。`environment.systemPackages`。名前だけで、版は載せない):

      ${bullets (codes added)}
      主な設定:

      | 設定 | 値 |
      |---|---|
      | ログイン画面 (GDM) | ${yesNo cfg.services.displayManager.gdm.enable} |
      | デスクトップ (GNOME) | ${yesNo cfg.services.desktopManager.gnome.enable} |
      | 既定のセッション | ${
        if cfg.services.displayManager.defaultSession == null then
          "(組は決めない)"
        else
          "`${cfg.services.displayManager.defaultSession}`"
      } |
      | 入力方式 | ${if input.enable then "`${toString input.type}`" else "(なし)"} |
      | ネットワーク (NetworkManager) | ${yesNo cfg.networking.networkmanager.enable} |
      | ロケール (`i18n.defaultLocale`) | `${cfg.i18n.defaultLocale}` |

      足し算で選ぶ部品 (この組に入っていない。機械の flake に書く):

      ${bullets (map (n: "`strata.${n}.enable = true;`") (disabledOf cfg.strata))}
    '';

  homeSection =
    name:
    let
      h = homeOf [ homeModules.${name} ];
    in
    ''
      ### home の側: `${name}` (`strata.homeModules.${name}`)

      有効になる部品:

      ${bullets (map (n: "`strata.${n}.enable`") (enabledOf h.config.strata))}
      足されるパッケージ (`home.packages`。名前だけで、版は載せない):

      ${bullets (codes (namesOf h.config.home.packages))}
      足し算で選ぶ部品 (この組に入っていない。ユーザの flake に書く):

      ${bullets (map (n: "`strata.${n}.enable = true;`") (disabledOf h.config.strata))}
    '';
in
''
  # 組が提供するもの

  このファイルは評価から作ります (`docs/provided.nix`)。手では書きません。
  変えるときは `nix run .#gen-provided` を打ちます。古いと、検査 `provided-up-to-date` が落ちます (`nix flake check`)。
  パッケージの版は載せません (nixpkgs を更新するたびに落ちないように。名前の増減だけを見ます)。

  ## OS の側 (`strata.lib.mkHost` の `modules` に渡す)

  ${lib.concatMapStringsSep "\n" nixosSection nixosProfiles}
  ## home の側 (`strata.lib.mkHome` の `modules` に渡す。評価は `strata.hostOs = "nixos"`)

  ${lib.concatMapStringsSep "\n" homeSection homeProfiles}''
