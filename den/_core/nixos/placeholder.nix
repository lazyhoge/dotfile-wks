# ひな形の CHANGE-ME が残ったまま当てない: ホスト名・アカウントを作るユーザの名前に残っていたら、評価の時点で分かる文言で止める。
{ config, lib, ... }:
let
  placeholder = "CHANGE-ME";
  left = lib.filter (n: n == placeholder) (
    [ config.networking.hostName ] ++ lib.attrNames config.strata.users
  );
in
{
  config.assertions = [
    {
      assertion = left == [ ];
      message = "den/ の機械の aspect (ホスト名・strata.users のユーザ名) に ${placeholder} が残っている。自分の値に書き換えてから当てる";
    }
  ];
}
