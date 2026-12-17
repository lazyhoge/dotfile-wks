# 機能 firefox (aspect strata.firefox): Firefox。
# home-manager を持たない人も、ログインした直後にウェブを見られる。OS の分は機械の aspect が選ぶ。
{
  strata.firefox.nixos = {
    programs.firefox.enable = true;
  };
}
