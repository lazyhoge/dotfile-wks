# git の共通の設定。名前とメールは含まない (利用者が programs.git.settings.user で設定する)。
{
  programs.git = {
    enable = true;
    settings.pull.rebase = false;
  };
}
