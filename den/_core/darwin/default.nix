# 仕組みの nix-darwin の分 (core)。strata.core (den/core.nix) が読む。中身 (features・profiles) の名前は知らない。
#   host.nix         strata.host.provides と、印 (/etc/strata/host.json)
#   placeholder.nix  ひな形の CHANGE-ME が残っていたら評価を止める
# NixOS だけの口 (strata.users・strata.sessionEntries・flakes の有効化) は持たない (nix-darwin の nix は機械の aspect が決める)。
{
  imports = [
    ./host.nix
    ./placeholder.nix
  ];
}
