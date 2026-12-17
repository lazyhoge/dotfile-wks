# 届き方の検査 (選んだのに何も届かない = 置き場の間違い、を見つける)。評価だけで、ビルドしない。
# den の文書 (explanation/where-config-lands) の通り、機械の scope が運ぶのは nixos・darwin・os だけ、ユーザの scope が運ぶのは homeManager だけで、
# 機械の aspect に書いた homeManager の分は黙って捨てられる。den は警告も出さないので、ここで見つける。
#
# 使う den の道具: entity.aspects (den が解いた木。identity を持つ)。除外 (excludes・constraint) された aspect を判定から外すのに使う。
# 使えなかった道具: entity.aspects は機械の scope にユーザの scope の分も混ぜるので (class の分け方が無い)、
# 「機械が選んだ aspect」だけは取れない。そこで includes を静的にたどる (関数の includes は中身を見られず、数だけ数える)。
{ lib }:
let
  osClasses = [
    "nixos"
    "darwin"
    "os"
  ];
  allClasses = osClasses ++ [
    "homeManager"
    "user"
  ];

  rules = {
    os-missing = "機械の aspect が選んだのに、OS の分 (nixos・darwin・os) を 1 つも持たない (home の分は機械の scope では捨てられる)";
    home-missing = "ユーザの aspect が選んだのに、homeManager の分を持たない (OS の分はユーザの scope では届かない)";
    empty-aspect = "選んだ aspect が、何も持たず includes も空 (何も届かない)";
    host-own-home = "機械自身の aspect に homeManager の分がある (機械の scope では捨てられる)";
    user-own-os = "ユーザ・home 自身の aspect に OS の分がある (機械へは届かない。den.migrations.user-host-content.acknowledged を立てていないと移行用の既定で届く)";
    host-migration-ack = "機械を宣言しているのに den.migrations.user-host-content.acknowledged が true でない (ユーザの aspect の OS の分が移行用の既定で機械へ届き、機械の生成物が変わる)";
    migration-key-missing = "den.migrations.user-host-content.acknowledged の鍵が den に無い (den の版が上がって消えた・名前が変わった可能性。この検査と AGENTS.md の落とし穴を見直す。黙って通さないため落とす)";
  };

  hasAny = ks: a: lib.any (k: a ? ${k}) ks;
  incsOf = a: a.includes or [ ];
  isGroup = a: !(hasAny allClasses a) && incsOf a != [ ];

  # a と、includes をたどった先の全部 (深さ 20 まで)
  descend =
    depth: a:
    [ a ]
    ++ lib.optionals (depth < 20) (
      lib.concatMap (descend (depth + 1)) (lib.filter builtins.isAttrs (incsOf a))
    );
  opaqueIn = a: lib.count (i: !(builtins.isAttrs i)) (incsOf a);

  locOf = a: a.meta.loc or [ ];
  # den.ful.<namespace>.<名前> に置いた aspect か (meta.loc で分かる)
  inNamespace =
    namespaces: a:
    let
      loc = locOf a;
    in
    lib.length loc >= 4
    && builtins.elemAt loc 0 == "den"
    && builtins.elemAt loc 1 == "ful"
    && lib.elem (builtins.elemAt loc 2) namespaces;
  # den の identity (entity.aspects の .identity) と同じ形: "<namespace>/<名前>"
  idOf = a: lib.concatStringsSep "/" (lib.drop 2 (locOf a));

  # 1 つの entity (機械・home・機械のユーザ) の解析。
  #   role  "os" (機械) か "home" (ユーザ・home)
  #   roots 出発点の aspect (自分自身の aspect)
  #   resolvedIds  den が解いた木にある identity の集合 (除外されたものを外す)
  analyze =
    {
      namespaces,
      role,
      roots,
      resolvedIds,
    }:
    let
      reached = lib.concatMap (
        r: lib.concatMap (descend 1) (lib.filter builtins.isAttrs (incsOf r))
      ) roots;
      judgedNodes = builtins.attrValues (
        builtins.listToAttrs (
          map (a: {
            name = idOf a;
            value = a;
          }) (lib.filter (a: inNamespace namespaces a && lib.elem (idOf a) resolvedIds) reached)
        )
      );
      need = if role == "os" then osClasses else [ "homeManager" ];
      needRule = if role == "os" then "os-missing" else "home-missing";
      perNode =
        a:
        if isGroup a || hasAny need a then
          [ ]
        else if hasAny allClasses a then
          [
            {
              rule = needRule;
              msg = "${idOf a}: ${rules.${needRule}}";
            }
          ]
        else
          [
            {
              rule = "empty-aspect";
              msg = "${idOf a}: ${rules.empty-aspect}";
            }
          ];
      rootProblems =
        if role == "os" then
          lib.optional (lib.any (r: r ? homeManager) roots) {
            rule = "host-own-home";
            msg = rules.host-own-home;
          }
        else
          lib.optional (lib.any (r: hasAny osClasses r) roots) {
            rule = "user-own-os";
            msg = rules.user-own-os;
          };
    in
    {
      violations = rootProblems ++ lib.concatMap perNode judgedNodes;
      rows = lib.sort (a: b: a.id < b.id) (
        map (a: {
          id = idOf a;
          os = hasAny osClasses a;
          home = a ? homeManager;
          group = isGroup a;
        }) judgedNodes
      );
      opaque = lib.foldl' (n: a: n + opaqueIn a) 0 (lib.concatMap (descend 0) roots);
    };

  # flake 全体の問題。機械を 1 つも宣言しない flake (home だけ) には求めない。
  # 鍵が無いとき (den の版が変わった) は黙って通さず、migration-key-missing で落とす。
  flakeProblems =
    den:
    let
      hasHosts = lib.any (sys: den.hosts.${sys} != { }) (lib.attrNames (den.hosts or { }));
      ack = (den.migrations or { }).user-host-content.acknowledged or null;
    in
    lib.optional (hasHosts && ack == null) {
      rule = "migration-key-missing";
      msg = rules.migration-key-missing;
    }
    ++ lib.optional (hasHosts && ack == false) {
      rule = "host-migration-ack";
      msg = rules.host-migration-ack;
    };

  kindsOf =
    attrs:
    lib.concatMap (sys: lib.mapAttrsToList (n: e: { inherit sys n e; }) attrs.${sys}) (
      lib.attrNames attrs
    );
in
{
  inherit rules flakeProblems;

  # den の評価 (config.den) から、全部の機械・home・ユーザを解析する。
  #   戻り値: [ { label, kind ("host"|"user"|"home"), name, violations, rows, opaque } ]
  entities =
    {
      den,
      namespaces ? lib.attrNames den.ful,
    }:
    let
      idsOf = e: map (a: a.identity) e.aspects;
      userAspect = u: den.aspects.${u};
      hostEntries = lib.concatMap (
        h:
        let
          ids = idsOf h.e;
        in
        [
          (
            {
              label = "機械 ${h.n} (${h.sys})";
              kind = "host";
              name = h.n;
            }
            // analyze {
              inherit namespaces;
              role = "os";
              roots = [ h.e.aspect ];
              resolvedIds = ids;
            }
          )
        ]
        ++ map (
          u:
          {
            label = "機械 ${h.n} のユーザ ${u}";
            kind = "user";
            name = u;
          }
          // analyze {
            inherit namespaces;
            role = "home";
            roots = [ (userAspect u) ];
            resolvedIds = ids;
          }
        ) (lib.attrNames h.e.users)
      ) (kindsOf den.hosts);
      homeEntries = map (
        h:
        {
          label = "home ${h.n} (${h.sys})";
          kind = "home";
          name = h.n;
        }
        // analyze {
          inherit namespaces;
          role = "home";
          roots = [
            h.e.aspect
            (userAspect h.e.userName)
          ];
          resolvedIds = idsOf h.e;
        }
      ) (kindsOf (den.homes or { }));
    in
    hostEntries ++ homeEntries;

  # 届き方の一覧 (docs/den-reach.md の文。版は入れない)
  docText =
    {
      lib,
      entities,
      nixos,
      homes,
      namespaces,
      basePackages ? {
        nixos = [ ];
        home = [ ];
      },
    }:
    let
      isFeature = v: builtins.isAttrs v && v ? enable && builtins.isBool v.enable;
      enabledOf =
        config:
        lib.concatMap (
          ns:
          let
            s = config.${ns} or { };
          in
          if builtins.isAttrs s then
            map (n: "${ns}.${n}") (lib.attrNames (lib.filterAttrs (_: v: isFeature v && v.enable) s))
          else
            [ ]
        ) namespaces;
      namesOf = ps: lib.unique (lib.sort lib.lessThan (map lib.getName (lib.filter lib.isDerivation ps)));
      bullets = items: if items == [ ] then "- (なし)\n" else lib.concatMapStrings (i: "- `${i}`\n") items;
      mark = b: if b then "○" else "-";
      rowText =
        r: "| `${r.id}` | ${mark r.os} | ${mark r.home} | ${if r.group then "組 (たどった先で判定)" else ""} |\n";
      configOf =
        e:
        if e.kind == "host" then
          nixos.${e.name}.config or null
        else if e.kind == "home" then
          homes.${e.name}.config or null
        else
          null;
      section =
        e:
        let
          c = configOf e;
          pkgs =
            if c == null then
              null
            else if e.kind == "host" then
              c.environment.systemPackages
            else
              c.home.packages;
          base = if e.kind == "host" then basePackages.nixos else basePackages.home;
          added = lib.subtractLists base (namesOf pkgs);
        in
        ''
          ### ${e.label}

          選んだ aspect (includes をたどった全部。den.ful の namespace のもの。関数の includes は中身を見られず ${toString e.opaque} 個):

          | aspect | OS の分 | home の分 | 備考 |
          |---|---|---|---|
          ${lib.concatMapStrings rowText e.rows}${
            lib.optionalString (c != null) ''

              実際に入った機能 (`<namespace>.<名前>.enable` が true):

              ${bullets (enabledOf c)}
              実際に入ったパッケージ (${
                if e.kind == "host" then "`environment.systemPackages`" else "`home.packages`"
              }。土台だけの機械・home との差。名前だけで、版は載せない):

              ${bullets added}''
          }'';
    in
    ''
      # 届き方の一覧

      このファイルは評価から作ります (`den-tools/reach.nix`)。手では書きません。
      変えるときは `nix run .#gen-den-reach` を打ちます。古いと、検査 `den-reach-up-to-date` が落ちます (`nix flake check`)。
      版は載せません (名前の増減だけを見ます)。

      見方: 機械の aspect が選んだものは OS の分 (nixos・darwin・os) が、ユーザ・home の aspect が選んだものは home の分 (homeManager) が届きます。
      選んだのにその分が無いものは、検査 `den-reach` が落とします (置き場の間違い)。

      ${lib.concatMapStringsSep "\n" section entities}'';
}
