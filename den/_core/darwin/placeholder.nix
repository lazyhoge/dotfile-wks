# ひな形の CHANGE-ME が残ったまま当てない: ホスト名に残っていたら、評価の時点で分かる文言で止める (nix-darwin の networking.hostName は null でもよい)。
{ config, ... }:
let
  placeholder = "CHANGE-ME";
in
{
  config.assertions = [
    {
      assertion = config.networking.hostName != placeholder;
      message = "den/ の機械の aspect (ホスト名) に ${placeholder} が残っている。自分の値に書き換えてから当てる";
    }
  ];
}
