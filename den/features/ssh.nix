# 機能 ssh (aspect strata.ssh): ssh の共通の設定。home の分はユーザの aspect が選ぶ。
{
  strata.ssh = {
    homeManager =
      # ssh の共通の設定。公開のホスト (github.com) だけを入れる。私的なホストは利用者が足す。
      #
      # agent は GNOME の gcr-ssh-agent (/run/user/<uid>/gcr/ssh) を使う。
      # gcr-ssh-agent.socket は systemd --user の環境へ SSH_AUTH_SOCK を書く。
      # NixOS 側の programs.ssh.startAgent は有効にしない (gcr-ssh-agent と同時には有効にできない)。
      # gcr-ssh-agent は NixOS の services.gnome.gcr-ssh-agent で、既定では GNOME
      # (services.gnome.gnome-keyring) と一緒に有効になる。GNOME を入れない構成では自分で有効にする。
      { config, lib, pkgs, ... }:
      {
        config = {
          programs.ssh = {
            enable = true;

            # 26.05 で matchBlocks (camelCase の専用オプション群) は deprecated になり、
            # settings に ssh_config のディレクティブ名をそのまま書く形へ移った。
            #
            # enableDefaultConfig を false にするのは、true のままだと settings."*" に
            # home-manager 由来の既定値が mkDefault で乗り、「将来消す」という警告が出続けるため。
            # 中身はいずれも OpenSSH 自身の既定値と同じなので、落としても挙動は変わらない。
            enableDefaultConfig = false;

            settings = {
              # 鍵を初回使用時に agent へ載せる。
              # AddKeysToAgent が効くのは ssh(1) だけで、git の署名が呼ぶ `ssh-keygen -Y sign` は
              # agent に鍵を載せてくれない。パスフレーズ付きの鍵で agent が空のまま先にコミットすると、
              # コミットのたびにパスフレーズを聞かれる。ssh を 1 回通すか ssh-add を打てば、
              # 以降はセッション中無入力になる。
              "*".AddKeysToAgent = "yes";

              "github.com" = {
                HostName = "github.com";
                # GitHub の SSH は常に git ユーザ。
                User = "git";
              };
            };
          };

          # SSH_AUTH_SOCK を、systemd --user の環境に頼らずシェルにも届ける。
          # gcr-ssh-agent.socket が書くのは systemd --user の環境だけで、Hyprland (GDM が起動)
          # から起動した端末や、ssh で入ったシェルはそこを受け継がないことがある。
          # すでに入っているとき (ssh -A で転送、WezTerm が自分の口を作った場合など) は触らない。
          # ただし、空と同じに扱うもの (配布元の Ubuntu が入れる gpg-agent の既定の受付) は付け替える。
          # セッションの入口 (hyprland の strata-hyprland-session) も同じ規則。
          # ssh で入ったシェルでは、載せていない鍵も一覧に出して使うときに画面でパスフレーズを
          # 聞く受付 (gcr/ssh) ではなく、gcr の中の素の ssh-agent (gcr/.ssh) を指す。
          # 画面の前にいなくても、デスクトップで載せた鍵がそのまま使える。
          # gcr/.ssh は gcr の中の作りなので、無ければ何もしない。
          # gcr は GNOME の部品なので Linux のときだけ入れる (darwin の agent は home の側が SSH_AUTH_SOCK で決める)。
          programs.zsh.envExtra = lib.mkIf (config.programs.zsh.enable && pkgs.stdenv.hostPlatform.isLinux) ''
            if [[ -z $SSH_AUTH_SOCK || $SSH_AUTH_SOCK == $XDG_RUNTIME_DIR/gnupg/S.gpg-agent.ssh ]]; then
              if [[ -n $SSH_CONNECTION && -S $XDG_RUNTIME_DIR/gcr/.ssh ]]; then
                export SSH_AUTH_SOCK=$XDG_RUNTIME_DIR/gcr/.ssh
              elif [[ -S $XDG_RUNTIME_DIR/gcr/ssh ]]; then
                export SSH_AUTH_SOCK=$XDG_RUNTIME_DIR/gcr/ssh
              fi
            fi
          '';
        };
      };
  };
}
