# 仕組みの NixOS の分 (core)。strata.core (den/core.nix) が読む。中身 (features・profiles) の名前は知らない。
#   users.nix            strata.users (アカウントを作る所だけ)
#   host.nix             strata.host.provides と、印 (/etc/strata/host.json)
#   session-entries.nix  strata.sessionEntries (ログイン画面の項目)
#   nix.nix              flakes の有効化 (`nix run .#switch` に要る)
#   placeholder.nix      ひな形の CHANGE-ME が残っていたら評価を止める
{
  imports = [
    ./host.nix
    ./nix.nix
    ./placeholder.nix
    ./session-entries.nix
    ./users.nix
  ];
}
