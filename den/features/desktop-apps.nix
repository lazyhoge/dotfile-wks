# 機能 desktop-apps (aspect strata.desktop-apps): 画面のアプリ (VS Code・drawio・remmina)。home の分はユーザの aspect が選ぶ。
# VS Code の設定と拡張は strata.vscode (darwin の home も選べるよう分けた)。
{ strata, ... }:
{
  strata.desktop-apps = {
    includes = [ strata.vscode ];

    homeManager =
      { pkgs, ... }:
      {
        # 図の編集 (drawio)、リモートデスクトップ (remmina)。
        # wireshark はパケットを取る権限が NixOS 側にしか置けないので、ここには入れない (strata.wireshark)。
        home.packages = with pkgs; [
          drawio
          remmina
        ];
      };
  };
}
