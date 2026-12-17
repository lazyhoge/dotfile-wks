# 検査そのものの試験。評価だけで、落ちるときは throw で理由を出す。
#   1. 形の検査: tests/den-shape-cases.nix の外した例が、想定した規則だけで検知される。全部の規則に、外した例が 1 つ以上ある
#   2. ひな形: new-feature・new-profile が作る文面 (全部の組み合わせ) が、形の検査をそのまま通る
#   3. 届き方の検査: tests/den-reach-fixture.nix の外した例が、想定した規則だけで検知される。全部の規則に、外した例が 1 つ以上ある
{
  lib,
  inputs,
  shape,
  reach,
  scaffold,
}:
let
  # --- 形の検査 ---
  fileOf = name: spec: {
    inherit name;
    type = spec.type or "regular";
    path = builtins.toFile (if lib.hasSuffix ".nix" name then name else "${name}.nix") (
      if builtins.isString spec then spec else ""
    );
  };
  entries =
    dir: kind: files:
    lib.mapAttrsToList (
      n: spec:
      (fileOf n spec)
      // {
        inherit kind;
        rel = "${dir}/${n}";
      }
    ) files;
  treeOfCase = c: {
    features = entries "features" "feature" (c.features or { });
    profiles = entries "profiles" "profile" (c.profiles or { });
    core = entries "." "feature" (c.core or { });
  };

  cases = import ../tests/den-shape-cases.nix;
  sortedRules = vs: lib.sort lib.lessThan (lib.unique (map (v: v.rule) vs));
  shapeResult =
    c:
    let
      vs = shape.violations {
        ns = "strata";
        tree = treeOfCase c;
        inherit (c) declared;
        allow = c.allow or [ ];
      };
    in
    {
      inherit (c) name;
      expected = lib.sort lib.lessThan c.expect;
      got = sortedRules vs;
      detail = shape.report vs;
    };
  shapeResults = map shapeResult cases;
  shapeWrong = lib.filter (r: r.expected != r.got) shapeResults;
  coveredRules = lib.unique (lib.concatMap (c: c.expect) cases);
  uncoveredRules = lib.subtractLists coveredRules (lib.attrNames shape.rules);

  # --- ひな形 ---
  scaffoldTrees =
    map (
      c:
      let
        text = scaffold.render "strata" "zz-sample" (scaffold.featureText c);
      in
      {
        name = "feature-${scaffold.comboKey c}";
        tree = {
          features = [
            {
              rel = "features/zz-sample.nix";
              kind = "feature";
              name = "zz-sample.nix";
              type = "regular";
              path = builtins.toFile "zz-sample.nix" text;
            }
          ];
          profiles = [ ];
          core = [ ];
        };
      }
    ) scaffold.flagCombos
    ++ [
      {
        name = "profile";
        tree = {
          features = [ ];
          profiles = [
            {
              rel = "profiles/zz-sample.nix";
              kind = "profile";
              name = "zz-sample.nix";
              type = "regular";
              path = builtins.toFile "zz-sample.nix" (scaffold.render "strata" "zz-sample" scaffold.profileText);
            }
          ];
          core = [ ];
        };
      }
    ];
  scaffoldWrong = lib.filter (r: r.vs != [ ]) (
    map (t: {
      inherit (t) name;
      vs = shape.violations {
        ns = "strata";
        inherit (t) tree;
        declared = [ "zz-sample" ];
      };
    }) scaffoldTrees
  );

  # --- 届き方の検査 ---
  fxDen =
    (lib.evalModules {
      modules = [
        inputs.den.flakeModule
        ../tests/den-reach-fixture.nix
      ];
      specialArgs = { inherit inputs; };
    }).config.den;
  reachExpect = {
    "機械 ok-host (x86_64-linux)" = [ ];
    "機械 ok-host のユーザ ok-user" = [ ];
    "機械 bad-os (x86_64-linux)" = [ "os-missing" ];
    "機械 bad-os のユーザ ok-user" = [ ];
    "機械 bad-group (x86_64-linux)" = [ "os-missing" ];
    "機械 bad-group のユーザ ok-user" = [ ];
    "機械 bad-empty (x86_64-linux)" = [ "empty-aspect" ];
    "機械 bad-empty のユーザ ok-user" = [ ];
    "機械 bad-own-home (x86_64-linux)" = [ "host-own-home" ];
    "機械 bad-own-home のユーザ ok-user" = [ ];
    "機械 bad-user-host (x86_64-linux)" = [ ];
    "機械 bad-user-host のユーザ bad-user" = [ "home-missing" ];
    "機械 own-os-host (x86_64-linux)" = [ ];
    "機械 own-os-host のユーザ own-os-user" = [ "user-own-os" ];
    "home ok-user@elsewhere (x86_64-linux)" = [ ];
    "home bad-user@elsewhere (x86_64-linux)" = [ "home-missing" ];
  };
  reachEntities = reach.entities {
    den = fxDen;
    namespaces = [ "fx" ];
  };
  reachGot = lib.listToAttrs (
    map (e: {
      name = e.label;
      value = sortedRules e.violations;
    }) reachEntities
  );
  reachWrong = lib.filter (l: (reachGot.${l} or null) != reachExpect.${l}) (
    lib.attrNames reachExpect
  );
  reachMissing = lib.subtractLists (lib.attrNames reachExpect) (lib.attrNames reachGot);
  reachCovered = lib.unique (lib.concatLists (lib.attrValues reachExpect));
  reachUncovered = lib.subtractLists reachCovered (lib.attrNames reach.rules);

  problems =
    map (
      r:
      "形の検査 ${r.name}: 想定 [${lib.concatStringsSep ", " r.expected}] に対し検知 [${lib.concatStringsSep ", " r.got}]\n${r.detail}"
    ) shapeWrong
    ++ lib.optional (
      uncoveredRules != [ ]
    ) "形の検査: 外した例が無い規則 (検査できていない): ${lib.concatStringsSep ", " uncoveredRules}"
    ++ map (r: "ひな形 ${r.name} が形の検査を通らない:\n${shape.report r.vs}") scaffoldWrong
    ++ map (
      l:
      "届き方の検査 ${l}: 想定 [${lib.concatStringsSep ", " reachExpect.${l}}] に対し検知 [${
        lib.concatStringsSep ", " (reachGot.${l} or [ "(entity が無い)" ])
      }]"
    ) reachWrong
    ++ lib.optional (
      reachMissing != [ ]
    ) "届き方の検査: 表に無い entity: ${lib.concatStringsSep ", " reachMissing}"
    ++ lib.optional (
      reachUncovered != [ ]
    ) "届き方の検査: 外した例が無い規則 (検査できていない): ${lib.concatStringsSep ", " reachUncovered}";
in
{
  inherit problems;
  summary = {
    shapeCases = lib.length cases;
    shapeRules = lib.length (lib.attrNames shape.rules);
    scaffolds = lib.length scaffoldTrees;
    reachEntities = lib.length (lib.attrNames reachExpect);
    reachRules = lib.length (lib.attrNames reach.rules);
  };
}
