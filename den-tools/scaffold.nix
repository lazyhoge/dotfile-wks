# ひな形 (新しい機能・組のファイルを、決まった形で作る)。文面はここ 1 か所。
# 作る道具 (nix run .#new-feature・new-profile) も、検査の試験 (default.nix の selftest。ひな形がそのまま形の検査を通るか) も、
# 同じ文面を使う。印は @NS@ (namespace の名前) と @NAME@ (機能・組の名前)。
{ lib }:
let
  lines = ls: lib.concatStringsSep "\n" ls + "\n";

  # nixos・darwin・home のうち、指定したものだけを持つ機能。指定が 0 個のものは作らない (何も届かない aspect になるため)
  featureText =
    {
      nixos,
      darwin,
      home,
    }:
    let
      block = key: label: [
        "    ${key} = {"
        "      # ここに書く (${label})"
        "    };"
      ];
      body =
        lib.optionals nixos (block "nixos" "NixOS の設定")
        ++ lib.optionals darwin (block "darwin" "nix-darwin の設定")
        ++ lib.optionals home (block "homeManager" "home-manager の設定");
    in
    lines (
      [
        "# 機能 @NAME@ (aspect @NS@.@NAME@)。書き方の決まりは AGENTS.md。"
        "# OS の分 (nixos・darwin) は機械の aspect が、home の分 (homeManager) はユーザの aspect が includes に並べて選ぶ。"
        "# 中身は無条件で書く (並べたものだけが効く。enable の option・mkIf は作らない)。値の option は、この module の中で宣言する。"
        "{"
        "  @NS@.@NAME@ = {"
      ]
      ++ body
      ++ [
        "  };"
        "}"
      ]
    );

  profileText = lines [
    "# 組 @NAME@ (aspect @NS@.@NAME@): 機能を束ねるだけの aspect。書き方の決まりは AGENTS.md。"
    "{ @NS@, ... }:"
    "{"
    "  @NS@.@NAME@.includes = ["
    "    # ここに並べる (例: @NS@.git)"
    "  ];"
    "}"
  ];

  flagCombos = lib.filter (c: c.nixos || c.darwin || c.home) (
    lib.concatMap
      (
        n:
        lib.concatMap
          (
            d:
            map
              (h: {
                nixos = n;
                darwin = d;
                home = h;
              })
              [
                false
                true
              ]
          )
          [
            false
            true
          ]
      )
      [
        false
        true
      ]
  );
  bit = b: if b then "1" else "0";
  comboKey = c: "${bit c.nixos}${bit c.darwin}${bit c.home}";

  render =
    ns: name: text:
    builtins.replaceStrings [ "@NS@" "@NAME@" ] [ ns name ] text;
in
{
  inherit
    featureText
    profileText
    flagCombos
    comboKey
    render
    ;
  # 道具が使う文面の一覧 (ファイル名 -> 文面)
  templateFiles =
    lib.listToAttrs (
      map (c: {
        name = "feature-${comboKey c}.nix";
        value = featureText c;
      }) flagCombos
    )
    // {
      "profile.nix" = profileText;
    };
}
