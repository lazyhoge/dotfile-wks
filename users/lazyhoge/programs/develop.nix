{ pkgs, ... }:
{
  # エディタ (VS Code)
  programs.vscode = {
    enable = true;
    profiles.default = {
      extensions = with pkgs.vscode-extensions; [
        bbenoist.nix
        ms-vscode-remote.remote-ssh
        mhutchie.git-graph
        streetsidesoftware.code-spell-checker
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
}
