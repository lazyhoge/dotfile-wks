# ひな形の CHANGE-ME が残ったまま当てない: ユーザ名に残っていたら、評価の時点で分かる文言で止める
# (git の名前とメールは、機能 git の assertion が同じように止める)。
{ config, ... }:
let
  placeholder = "CHANGE-ME";
in
{
  config.assertions = [
    {
      assertion = config.home.username != placeholder;
      message = "den/ の home の名前 (<ユーザ名>@<ホスト名> の、ユーザ名) に ${placeholder} が残っている。自分の値に書き換えてから当てる";
    }
  ];
}
