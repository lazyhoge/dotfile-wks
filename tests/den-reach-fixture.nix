# 届き方の検査 (den-tools/reach.nix) そのものの試験に使う、わざと置き場を間違えた例。
# namespace fx (この試験だけのもの) に OS だけ・home だけ・両方・空の aspect を置き、機械とユーザに並べる。
# 何が検知されるはずかは、den-tools/selftest.nix の表。
{ inputs, fx, ... }:
let
  sys = "x86_64-linux";
in
{
  imports = [ (inputs.den.namespace "fx" false) ];

  den.migrations.user-host-content.acknowledged = true;

  fx.os-only.nixos = { };
  fx.home-only.homeManager = { };
  fx.both = {
    nixos = { };
    homeManager = { };
  };
  fx.empty = { };
  fx.group-ok.includes = [ fx.os-only ];
  fx.group-home.includes = [ fx.home-only ];

  den.hosts.${sys} = {
    # 正しい例
    ok-host.users.ok-user = { };
    # 機械に home だけの機能を並べた (検知される)
    bad-os.users.ok-user = { };
    # 組に包んでも、たどった先で検知される
    bad-group.users.ok-user = { };
    # 何も持たない aspect を並べた
    bad-empty.users.ok-user = { };
    # 機械自身の aspect に homeManager を書いた
    bad-own-home.users.ok-user = { };
    # ユーザに OS だけの機能を並べた
    bad-user-host.users.bad-user = { };
    # ユーザ自身の aspect に OS の分を書いた
    own-os-host.users.own-os-user = { };
  };
  den.homes.${sys} = {
    "ok-user@elsewhere" = { };
    "bad-user@elsewhere" = { };
    # ユーザの aspect が無い home (home 自身の aspect だけ)。@ を含まない名前の home も
    "no-user-aspect@elsewhere" = { };
    desktop = { };
  };

  den.aspects.ok-host.includes = [
    fx.os-only
    fx.both
    fx.group-ok
  ];
  den.aspects.bad-os.includes = [
    fx.os-only
    fx.home-only
  ];
  den.aspects.bad-group.includes = [ fx.group-home ];
  den.aspects.bad-empty.includes = [ fx.empty ];
  den.aspects.bad-own-home = {
    includes = [ fx.os-only ];
    homeManager = { };
  };
  den.aspects.bad-user-host.includes = [ fx.os-only ];
  den.aspects.own-os-host.includes = [ fx.os-only ];

  den.aspects.ok-user.includes = [
    fx.home-only
    fx.both
  ];
  den.aspects.bad-user.includes = [
    fx.home-only
    fx.os-only
  ];
  den.aspects."no-user-aspect@elsewhere".includes = [ fx.home-only ];
  den.aspects.desktop.includes = [ fx.home-only ];

  den.aspects.own-os-user = {
    includes = [ fx.home-only ];
    nixos = { };
  };
}
