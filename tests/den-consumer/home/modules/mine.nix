# 使う側だけにある私的な機能 (aspect mine.greeting)。strata の機能と同じ書き方: 1 ファイル 1 aspect で、homeManager の分だけを持つ。
# home で環境変数を 1 つ足す。
{
  mine.greeting.homeManager.home.sessionVariables.EXAMPLE_GREETING = "hello";
}
