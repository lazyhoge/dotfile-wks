# 形の検査 (den-tools/shape.nix) そのものの試験。わざと決まりを外した例 (fixture) を検査に通し、
# 想定した規則が検知されること (そして余計な規則は検知されないこと) を、den-tools/selftest.nix が確かめる。
#   name      例の名前
#   declared  namespace にある aspect の名前 (本物の検査では den の評価から取る)
#   features・profiles・core  置くファイル (ファイル名 -> 文面。ディレクトリは { type = "directory"; })
#   allow     例外の一覧
#   expect    検知されるはずの規則 id (並びは問わない)
# 規則を 1 つ足したら、ここに外した例を 1 つ足す (足さないと selftest が「検査できていない規則がある」と落とす)。
let
  f1 = text: { "foo.nix" = text; };
in
[
  # --- 外していない例 (何も検知されない) ---
  {
    name = "ok";
    declared = [
      "foo"
      "bar-baz"
      "grp"
      "core"
    ];
    features = {
      "foo.nix" = "{ strata.foo.homeManager = { }; }";
      "bar-baz.nix" =
        "{ strata, ... }: { strata.bar-baz = { nixos = { }; includes = [ strata.foo ]; }; }";
    };
    profiles."grp.nix" =
      "{ strata, ... }: { strata.grp = { includes = [ strata.foo ]; homeManager = { }; }; }";
    core."core.nix" = "{ strata.core = { nixos = { }; homeManager = { }; }; }";
    expect = [ ];
  }
  {
    name = "comments-and-aux-are-ignored";
    declared = [ "foo" ];
    features = {
      # コメントの中の語と、`_` で始まる補助ファイルは見ない
      "foo.nix" = ''
        # specialArgs・osConfig・user-aspects は使わない (hostName == は書かない)
        { strata.foo.nixos = { }; } # osConfig の話
      '';
      "_helper.nix" = "{ specialArgs = 1; }";
    };
    expect = [ ];
  }
  # --- 置き場・名前 ---
  {
    name = "file-name-upper";
    declared = [ ];
    features."Foo.nix" = "{ }";
    expect = [ "file-name" ];
  }
  {
    name = "file-name-not-nix";
    declared = [ ];
    features."foo.txt" = "x";
    expect = [ "file-name" ];
  }
  {
    name = "file-name-directory";
    declared = [ ];
    features."sub" = {
      type = "directory";
    };
    expect = [ "file-name" ];
  }
  {
    name = "file-args";
    declared = [ "foo" ];
    features = f1 "{ pkgs, ... }: { strata.foo.nixos = { }; }";
    expect = [ "file-args" ];
  }
  {
    name = "file-defines-other-name";
    declared = [ "foo" ];
    features = f1 "{ strata.bar.nixos = { }; }";
    expect = [ "file-defines-one" ];
  }
  {
    name = "file-defines-two";
    declared = [ "foo" ];
    features = f1 "{ strata.foo.nixos = { }; strata.foo2.nixos = { }; }";
    expect = [ "file-defines-one" ];
  }
  {
    name = "file-defines-outside-namespace";
    declared = [ "foo" ];
    features = f1 "{ strata.foo.nixos = { }; den.aspects.x = { }; }";
    expect = [ "file-defines-one" ];
  }
  {
    name = "declared-without-file";
    declared = [
      "foo"
      "ghost"
    ];
    features = f1 "{ strata.foo.nixos = { }; }";
    expect = [ "declared-without-file" ];
  }
  {
    name = "file-without-aspect";
    declared = [ ];
    features = f1 "{ strata.foo.nixos = { }; }";
    expect = [ "file-without-aspect" ];
  }
  {
    name = "duplicate-name";
    declared = [ "foo" ];
    features = f1 "{ strata.foo.nixos = { }; }";
    profiles = f1 "{ strata.foo.includes = [ ]; }";
    expect = [ "duplicate-name" ];
  }
  # --- aspect の中身 ---
  {
    name = "feature-extra-key";
    declared = [ "foo" ];
    features = f1 "{ strata.foo = { nixos = { }; settings = { }; }; }";
    expect = [ "feature-keys" ];
  }
  {
    name = "feature-is-function";
    declared = [ "foo" ];
    features = f1 "{ strata.foo = { host, ... }: { nixos = { }; }; }";
    expect = [ "feature-keys" ];
  }
  {
    name = "profile-without-includes";
    declared = [ "grp" ];
    profiles."grp.nix" = "{ strata.grp.homeManager = { }; }";
    expect = [ "profile-keys" ];
  }
  {
    name = "profile-extra-key";
    declared = [ "grp" ];
    profiles."grp.nix" = "{ strata.grp = { includes = [ ]; meta = { }; }; }";
    expect = [ "profile-keys" ];
  }
  # --- 使ってはいけないもの ---
  {
    name = "forbid-specialArgs";
    declared = [ "foo" ];
    features = f1 "{ strata.foo.nixos = { specialArgs = { }; }; }";
    expect = [ "specialArgs" ];
  }
  {
    name = "forbid-user-aspects";
    declared = [ "foo" ];
    features = f1 "{ den, ... }: { strata.foo.includes = [ den.batteries.user-aspects ]; }";
    expect = [ "user-aspects" ];
  }
  {
    name = "forbid-osConfig";
    declared = [ "foo" ];
    features = f1 "{ strata.foo.homeManager = { osConfig ? null, ... }: { }; }";
    expect = [ "osConfig" ];
  }
  {
    name = "forbid-hostname-compare";
    declared = [ "foo" ];
    features = f1 ''{ strata.foo.nixos = { config, lib, ... }: lib.mkIf (config.networking.hostName == "box") { }; }'';
    expect = [ "name-branch" ];
  }
  {
    name = "forbid-username-compare-reversed";
    declared = [ "foo" ];
    features = f1 ''{ strata.foo.homeManager = { lib, user, ... }: lib.mkIf ("a" != user.name) { }; }'';
    expect = [ "name-branch" ];
  }
  {
    name = "forbid-hostname-elem";
    declared = [ "foo" ];
    features = f1 ''{ strata.foo.nixos = { lib, host, ... }: lib.mkIf (lib.elem host.name [ "a" ]) { }; }'';
    expect = [ "name-branch" ];
  }
  # 語の境界: nixosConfigurations の中の osConfig・extraSpecialArgs・別の語の中の user-aspects は誤検出しない
  {
    name = "word-boundary-no-false-positive";
    declared = [ "foo" ];
    features = f1 ''
      { strata.foo.nixos = { x = "inputs.self.nixosConfigurations"; y = "extraSpecialArgs"; z = "my-user-aspects-x"; }; }
    '';
    expect = [ ];
  }
  {
    name = "word-boundary-still-detects";
    declared = [ "foo" ];
    features = f1 ''{ strata.foo.homeManager = { osConfig, ... }: { x = "specialArgs"; y = "den.batteries.user-aspects"; }; }'';
    expect = [
      "osConfig"
      "specialArgs"
      "user-aspects"
    ];
  }
  # --- 追加の引数 (denTools の extraFileArgs) ---
  {
    name = "extra-file-args-allowed";
    declared = [ "foo" ];
    features = f1 "{ username, ... }: { strata.foo.homeManager = { home.username = username; }; }";
    extraFileArgs = [ "username" ];
    expect = [ ];
  }
  {
    name = "extra-file-args-not-listed";
    declared = [ "foo" ];
    features = f1 "{ username, ... }: { strata.foo.homeManager = { home.username = username; }; }";
    expect = [ "file-args" ];
  }
  # --- ほかの namespace (使う側が取り込んだ公開の機能を、自分の機能の includes に並べる) ---
  {
    name = "other-namespace-allowed";
    declared = [ "foo" ];
    features = f1 "{ pub, ... }: { strata.foo = { includes = [ pub.bar ]; nixos = { }; }; }";
    otherNamespaces = {
      pub = [ "bar" ];
    };
    expect = [ ];
  }
  {
    name = "other-namespace-not-in-den";
    declared = [ "foo" ];
    features = f1 "{ pub, ... }: { strata.foo = { includes = [ pub.bar ]; nixos = { }; }; }";
    expect = [ "file-args" ];
  }
  # --- 例外の一覧 ---
  {
    name = "allow-with-reason";
    declared = [ "foo" ];
    features = f1 "{ strata.foo.nixos = { specialArgs = { }; }; }";
    allow = [
      {
        file = "features/foo.nix";
        rule = "specialArgs";
        reason = "試験用: 例外の一覧が効くことの確認";
      }
    ];
    expect = [ ];
  }
  {
    name = "allow-without-reason";
    declared = [ "foo" ];
    features = f1 "{ strata.foo.nixos = { specialArgs = { }; }; }";
    allow = [
      {
        file = "features/foo.nix";
        rule = "specialArgs";
        reason = "";
      }
    ];
    expect = [
      "allow-reason"
      "specialArgs"
    ];
  }
  {
    name = "allow-unused";
    declared = [ "foo" ];
    features = f1 "{ strata.foo.nixos = { }; }";
    allow = [
      {
        file = "features/foo.nix";
        rule = "specialArgs";
        reason = "もう要らない";
      }
    ];
    expect = [ "allow-unused" ];
  }
]
