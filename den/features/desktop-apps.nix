# 機能 desktop-apps (aspect strata.desktop-apps): 画面のアプリ (VS Code・drawio・remmina)。home の分はユーザの aspect が選ぶ。
{
  strata.desktop-apps = {
    homeManager =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      {
        config = {
          # 図の編集 (drawio)、リモートデスクトップ (remmina)。
          # wireshark はパケットを取る権限が NixOS 側にしか置けないので、ここには入れない (strata.wireshark)。
          home.packages = with pkgs; [
            drawio
            remmina
          ];

          # エディタ (VS Code)
          programs.vscode = {
            enable = true;
            # VS Code 本体に入っている Copilot の実行部品 (copilot-sdk の runtime.node) は、OS の OpenSSL 3 を名前
            # (libssl.so.3・libcrypto.so.3) で探す。NixOS には標準の置き場所が無いので見つからず、Copilot が
            # 「OpenSSL 3 が要る」と言って動かない。nix-ld も効かない (読む側が Nix の loader で動くので、nix-ld を通らない)。
            # VS Code の中の実行ファイルとライブラリの探す場所 (RUNPATH) に、OpenSSL を足す。
            # 外す条件: nixpkgs の vscode が runtime.node に libssl を足すようになったら外す (master には入っている。
            # 26.05 には 2026-12-19 の時点でまだ無い)。検査 vscode-copilot-openssl は、外した後もそのまま通る。
            package = lib.mkDefault (
              if pkgs.stdenv.hostPlatform.isLinux then
                pkgs.vscode.overrideAttrs (old: {
                  appendRunpaths = (old.appendRunpaths or [ ]) ++ [ "${lib.getLib pkgs.openssl}/lib" ];
                })
              else
                pkgs.vscode
            );
            profiles.default = {
              extensions = with pkgs.vscode-extensions; [
                bbenoist.nix
                ms-vscode-remote.remote-ssh
                mhutchie.git-graph
                streetsidesoftware.code-spell-checker
                mkhl.direnv
              ];
              userSettings = {
                editor.minimap.enabled = false;
                editor.renderControlCharacters = true;
                editor.suggestSelection = "first";
                breadcrumbs.enabled = true;
                files.insertFinalNewline = true;
                editor.fontLigatures = true;
                editor.fontSize = 14;
                editor.renderLineHighlight = "all";
                editor.cursorBlinking = "smooth";
                editor.cursorSmoothCaretAnimation = "on";
                editor.cursorStyle = "block";
                files.autoGuessEncoding = true;
                window.zoomLevel = 0;
                editor.bracketPairColorization.enabled = true;
              };
              keybindings = [
                {
                  key = "ctrl+n";
                  command = "-workbench.action.files.newUntitledFile";
                }
                {
                  key = "cmd+n";
                  command = "explorer.newFile";
                }
              ];
            };
          };
        };
      };
  };
}
