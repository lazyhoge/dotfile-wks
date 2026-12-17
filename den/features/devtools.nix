# 機能 devtools (aspect strata.devtools): 端末の道具 (ripgrep・neovim・direnv など)。home の分はユーザの aspect が選ぶ。
{
  strata.devtools.homeManager =
    { pkgs, ... }:
    {
      # 端末の道具。EDITOR は nvim (programs.neovim.defaultEditor)。
      programs = {
        ripgrep.enable = true;
        fd.enable = true;
        bat.enable = true;
        jq.enable = true;
        btop.enable = true;
        gh.enable = true;
        # zsh への組み込みは home-manager の既定 (enableZshIntegration)。`z` で移動する
        zoxide.enable = true;
        neovim = {
          enable = true;
          defaultEditor = true;
          viAlias = true;
          vimAlias = true;
        };
      };

      # ディレクトリごとの環境 (.envrc)。nix-direnv で use flake を速くする。
      # zsh への組み込みは home-manager の既定 (enableZshIntegration) で入る。
      programs.direnv = {
        enable = true;
        nix-direnv.enable = true;
      };

      # GitLab の CLI
      home.packages = with pkgs; [
        glab
      ];
    };
}
