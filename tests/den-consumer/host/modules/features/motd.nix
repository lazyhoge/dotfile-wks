# 使う側だけにある私的な機能 (aspect mine.motd)。strata の機能と同じ書き方: 1 ファイル 1 aspect で、OS の分 (nixos) だけを持つ。
# この見本の機械は選んでいない (形の検査・届き方の検査が、使う側の namespace でも働くことを示すために置いている)。
{
  mine.motd.nixos.environment.etc."example-motd".text = "example";
}
