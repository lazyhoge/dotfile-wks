# 形の検査 (den の置き場の作法を、ファイルから確かめる。純粋な関数。評価だけで、ビルドしない)。
# 決まりの本文は AGENTS.md。ここは検査の中身。検査そのものの試験は tests/den-shape-cases.nix (default.nix の selftest が回す)。
#
# 見るもの (規則の id は下の rules):
#   置き場      root/features/<名前>.nix・root/profiles/<名前>.nix・root/core.nix。`_` で始まる名前は補助なので見ない
#   ファイル名と aspect の名前   1 ファイル 1 aspect。ファイルは <namespace>.<名前> だけを定義する。
#                               namespace にある aspect の名前の集合とファイルの集合が一致する
#   機能の中身  OS の種類の分 (nixos・darwin・homeManager) と includes だけ。組は includes を持ち、OS の種類の分も持ってよい
#   使ってはいけないもの   specialArgs・user-aspects・osConfig・ホスト名やユーザ名での分岐 (文字列の検査。コメントは除く)
#
# 限界 (検査できないもの。AGENTS.md の「検査できないこと」に書いてある):
#   let で別名を付けた名前での分岐・文字列を組み立てた specialArgs・/* */ のコメントの中の語
{ lib }:
let
  # den の namespace が持つ aspect でない鍵
  metaKeys = [
    "_"
    "classes"
    "schema"
  ];
  osKinds = [
    "nixos"
    "darwin"
    "homeManager"
  ];

  rules = {
    file-name = "ファイル名は小文字・数字・ハイフンだけ (`<名前>.nix`)。ディレクトリは未対応 (補助は `_` で始める)";
    file-args = "ファイルが受け取る引数は lib・<namespace>・den・inputs と、den の評価にあるほかの namespace (と、denTools の extraFileArgs に渡した名前) だけ (specialArgs に頼らない)";
    file-defines-one = "ファイルは <namespace>.<ファイル名の stem> だけを定義する";
    declared-without-file = "namespace に aspect があるのに、対応するファイルが無い (別の場所で定義している)";
    file-without-aspect = "ファイルがあるのに、namespace にその aspect が無い";
    duplicate-name = "同じ名前のファイルが features/・profiles/・core.nix に 2 つある";
    feature-keys = "機能の aspect が持つのは nixos・darwin・homeManager と includes だけ (関数にしない)";
    profile-keys = "組の aspect は includes (リスト) を持ち、ほかは nixos・darwin・homeManager だけ (関数にしない)";
    specialArgs = "specialArgs を使わない (機械ごとの値は機能の settings で渡す)";
    user-aspects = "user-aspects を使わない (OS の分は機械が選ぶ)";
    osConfig = "osConfig を使わない";
    name-branch = "機械の名前・ユーザの名前で分岐しない";
    allow-reason = "例外の一覧の行には理由 (reason) を書く";
    allow-unused = "例外の一覧の行が、どの違反にも当たっていない (消す)";
  };

  # 文字列の検査。規則 id -> 行ごとの正規表現 (builtins.match は全体に当てるので前後に .* を付ける)
  nameWord = "(hostName|host\\.name|user\\.name|userName)";
  # 語の境界で当てる (前後が英数字・_・-・' でないときだけ。nixosConfigurations の中の osConfig などに当てない)
  wordRe = w: "(.*[^A-Za-z0-9_'-])?${w}([^A-Za-z0-9_'-].*)?";
  patterns = {
    specialArgs = [ (wordRe "specialArgs") ];
    user-aspects = [ (wordRe "user-aspects") ];
    osConfig = [ (wordRe "osConfig") ];
    name-branch = [
      ".*${nameWord}[ \t]*(==|!=).*"
      ".*(==|!=)[ \t]*[A-Za-z0-9_.]*${nameWord}.*"
      ".*(elem|elemAt|member)[ \t]+\\(?[A-Za-z0-9_.]*${nameWord}.*"
    ];
  };

  # 行の中の `#` 以降を落とす (`#` が行頭か空白の直後にあるものをコメントとみなす。`.#foo` のような文字列は残る)
  stripComment =
    line:
    let
      step =
        st: p:
        if st.done then
          st
        else if st.first then
          {
            out = p;
            first = false;
            done = false;
          }
        else if st.out == "" || builtins.match ".*[ \t]" st.out != null then
          st // { done = true; }
        else
          st // { out = "${st.out}#${p}"; };
    in
    (builtins.foldl' step {
      out = "";
      first = true;
      done = false;
    } (lib.splitString "#" line)).out;

  codeLines = text: map stripComment (lib.splitString "\n" text);

  # root の下の置き場から、見る対象の一覧を作る。entry = { rel, kind, name (ファイル名), type, path }
  treeOf =
    root:
    let
      ls =
        dir: kind:
        if builtins.pathExists (root + "/${dir}") then
          lib.mapAttrsToList (n: t: {
            rel = "${dir}/${n}";
            inherit kind;
            name = n;
            type = t;
            path = root + "/${dir}/${n}";
          }) (builtins.readDir (root + "/${dir}"))
        else
          [ ];
    in
    {
      features = ls "features" "feature";
      profiles = ls "profiles" "profile";
      core =
        if builtins.pathExists (root + "/core.nix") then
          [
            {
              rel = "core.nix";
              kind = "feature";
              name = "core.nix";
              type = "regular";
              path = root + "/core.nix";
            }
          ]
        else
          [ ];
    };

  nameOk = n: builtins.match "[a-z][a-z0-9-]*\\.nix" n != null;
  isAux = n: lib.hasPrefix "_" n;

  # 全体の違反の一覧。違反 = { rule, file, msg }
  #   ns        namespace の名前 (例: "strata")
  #   tree      treeOf の結果 (試験では手で作る)
  #   declared  namespace にある aspect の名前の一覧 (den の評価から。metaKeys は除いてある)
  #   allow     例外の一覧 [ { file, rule, reason } ]
  violations =
    {
      ns,
      tree,
      declared,
      allow ? [ ],
      # 使う側が自分の den の評価に渡している追加の引数 (例: username)。機能のファイルが受け取ってよい名前
      extraFileArgs ? [ ],
      # 使う側の den の評価にある、ほかの namespace と、その aspect の名前 (例: { strata = [ "audio" … ]; })。
      # 機能のファイルが引数に受けて、includes に並べてよい (公開の機能を土台にした上乗せ)
      otherNamespaces ? { },
    }:
    let
      entries = lib.filter (e: !isAux e.name) (tree.features ++ tree.profiles ++ tree.core);
      mk = rule: file: msg: {
        inherit rule file msg;
      };

      nsStub = lib.genAttrs declared (n: {
        name = n;
      });
      thrower = what: throw "形の検査: ${what} は検査の中では使えない";
      avail = {
        inherit lib;
        ${ns} = nsStub;
        den = thrower "den";
        inputs = thrower "inputs";
      }
      // lib.genAttrs extraFileArgs thrower
      // lib.mapAttrs (
        _: names:
        lib.genAttrs names (n: {
          name = n;
        })
      ) otherNamespaces;

      perEntry =
        e:
        if e.type != "regular" || !(nameOk e.name) then
          [
            (mk "file-name" e.rel "`${e.rel}` は置き場の決まりに合わない (${rules.file-name})")
          ]
        else
          let
            stem = lib.removeSuffix ".nix" e.name;
            imp = import e.path;
            fargs = if lib.isFunction imp then lib.functionArgs imp else { };
            required = lib.attrNames (lib.filterAttrs (_: hasDefault: !hasDefault) fargs);
            unknownArgs = lib.filter (a: !(avail ? ${a})) required;
            value = if lib.isFunction imp then imp (builtins.intersectAttrs fargs avail) else imp;
            top = if builtins.isAttrs value then lib.attrNames value else [ ];
            inner = if builtins.isAttrs value && value ? ${ns} then lib.attrNames value.${ns} else [ ];
            definesOne = top == [ ns ] && inner == [ stem ];
            aspect = value.${ns}.${stem};
            keys = if builtins.isAttrs aspect then lib.attrNames aspect else [ ];
            extraKeys = lib.subtractLists (osKinds ++ [ "includes" ]) keys;
            shapeOk =
              builtins.isAttrs aspect
              && extraKeys == [ ]
              && (aspect ? includes -> builtins.isList aspect.includes);
          in
          if unknownArgs != [ ] then
            [
              (mk "file-args" e.rel "`${e.rel}` が知らない引数を受け取っている: ${lib.concatStringsSep ", " unknownArgs}")
            ]
          else if !definesOne then
            [
              (mk "file-defines-one" e.rel
                "`${e.rel}` が定義しているのは ${
                  lib.concatStringsSep ", " (map (k: "${k}") top)
                } の ${ns}.{${lib.concatStringsSep ", " inner}} (${ns}.${stem} だけにする)"
              )
            ]
          else if e.kind == "feature" && !shapeOk then
            [
              (mk "feature-keys" e.rel
                "機能 ${ns}.${stem} が持てない鍵: ${
                  lib.concatStringsSep ", " (if builtins.isAttrs aspect then extraKeys else [ "(関数)" ])
                }"
              )
            ]
          else if e.kind == "profile" && !(shapeOk && aspect ? includes) then
            [
              (mk "profile-keys" e.rel
                "組 ${ns}.${stem} は includes (リスト) が要り、持てるのは includes と nixos・darwin・homeManager だけ (今の鍵: ${lib.concatStringsSep ", " keys})"
              )
            ]
          else
            [ ];

      stemOf = e: lib.removeSuffix ".nix" e.name;
      namedOk = lib.filter (e: e.type == "regular" && nameOk e.name) entries;
      stems = map stemOf namedOk;
      dups = lib.unique (lib.filter (s: lib.count (x: x == s) stems > 1) stems);

      forbidden = lib.concatMap (
        e:
        if e.type != "regular" || !(nameOk e.name) then
          [ ]
        else
          let
            lines = codeLines (builtins.readFile e.path);
          in
          lib.concatMap (
            rule:
            let
              hit = lib.any (l: lib.any (re: builtins.match re l != null) patterns.${rule}) lines;
            in
            lib.optional hit (mk rule e.rel "`${e.rel}`: ${rules.${rule}}")
          ) (lib.attrNames patterns)
      ) entries;

      structural =
        lib.concatMap perEntry entries
        ++ map (s: mk "duplicate-name" s "`${s}` が 2 か所にある (${rules.duplicate-name})") dups
        ++ map (
          n:
          mk "declared-without-file" n
            "${ns}.${n} はあるが、features/・profiles/・core.nix に ${n}.nix が無い (${rules.declared-without-file})"
        ) (lib.subtractLists stems declared)
        ++ map (
          n:
          mk "file-without-aspect" n "${n}.nix はあるが、${ns}.${n} が namespace に無い (${rules.file-without-aspect})"
        ) (lib.subtractLists declared stems);

      raw = structural ++ forbidden;

      allowed = v: lib.any (a: a.file == v.file && a.rule == v.rule && (a.reason or "") != "") allow;
      remaining = lib.filter (v: !allowed v) raw;
      allowProblems = lib.concatMap (
        a:
        lib.optional ((a.reason or "") == "") (mk "allow-reason" a.file "例外 (${a.file}, ${a.rule}) に理由が無い")
        ++ lib.optional (!(lib.any (v: v.file == a.file && v.rule == a.rule) raw)) (
          mk "allow-unused" a.file "例外 (${a.file}, ${a.rule}) はどの違反にも当たっていない"
        )
      ) allow;
    in
    remaining ++ allowProblems;

  report = vs: lib.concatMapStringsSep "\n" (v: "  - [${v.rule}] ${v.msg}") vs;
in
{
  inherit
    rules
    metaKeys
    treeOf
    violations
    report
    ;
}
