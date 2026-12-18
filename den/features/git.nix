# 機能 git (aspect strata.git): git の共通の設定。home の分はユーザの aspect が選ぶ。
{
  strata.git = {
    homeManager =
      # git の共通の設定。名前とメールは含まない (利用者が programs.git.settings.user で設定する)。
      # 名前とメールが空でも CHANGE-ME のままでもないことを assertion で確かめる
      # (ひな形の CHANGE-ME が残ったまま当てない)。
      #
      # 署名 (任意): strata.git.signingKey に SSH の公開鍵のパスを入れると、コミットに SSH 署名を付ける。
      # 鍵はその機械で作る (ssh-keygen -t ed25519)。リポジトリには置かない。
      {
        config,
        lib,
        ...
      }:
      let
        cfg = config.strata.git;
        name = config.programs.git.settings.user.name or "";
        email = config.programs.git.settings.user.email or "";
        unset = v: v == "" || v == "CHANGE-ME";
        allowedSigners = "${config.xdg.configHome}/git/allowed_signers";
      in
      {
        options.strata.git.signingKey = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          example = "/home/alice/.ssh/id_ed25519.pub";
          description = ''
            git の SSH 署名に使う公開鍵ファイルの絶対パス。null なら署名しない。
            値があると、コミットは常に署名され (signByDefault)、鍵が無い間は署名で落ちる。
            検証用の allowed_signers は、home-manager の適用時にこの鍵から作る
            (`programs.git.settings.user.email` が要る)。
          '';
        };

        config = lib.mkMerge [
          {
            assertions = [
              {
                assertion = !(unset name) && !(unset email);
                message = "programs.git.settings.user の name と email が空か CHANGE-ME のまま。自分の値をユーザの aspect の homeManager に書く: programs.git.settings.user = { name = …; email = …; };";
              }
            ];

            programs.git = {
              enable = true;
              settings.pull.rebase = false;
            };
          }

          (lib.mkIf (cfg.signingKey != null) {
            assertions = [
              {
                assertion = email != "";
                message = "strata.git.signingKey を使うには programs.git.settings.user.email が要る (allowed_signers の持ち主の名前に使う)";
              }
            ];

            programs.git = {
              # GPG ではなく SSH 署名を使う。鍵の有効期限・サブ鍵・信頼モデルの管理が不要で、
              # 既存の SSH 鍵基盤をそのまま使える。
              signing = {
                format = "ssh";
                key = cfg.signingKey;
                signByDefault = true;
              };
              # 自分の署名を検証できるようにする。これが無いと git log --show-signature が
              # No principal matched になる。
              settings.gpg.ssh.allowedSignersFile = allowedSigners;
            };

            # allowed_signers は「メール 公開鍵」の 1 行。公開鍵はその機械で作るファイルなので、
            # Nix の評価時には読めない (読むと、鍵を作る前の評価が落ち、純粋評価でも読めない)。
            # そこで適用時 (activation) に実ファイルから作る。鍵が無ければ何も書かない
            # (鍵を作ったあと、もう一度 home-manager switch を当てると書かれる)。
            home.activation.gitAllowedSigners = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
              key=${lib.escapeShellArg cfg.signingKey}
              out=${lib.escapeShellArg allowedSigners}
              if [ -r "$key" ]; then
                run mkdir -p "$(dirname "$out")"
                if [ -z "''${DRY_RUN:-}" ]; then
                  printf '%s %s\n' ${lib.escapeShellArg email} "$(cat "$key")" > "$out.tmp"
                  mv -f "$out.tmp" "$out"
                fi
              else
                verboseEcho "git の署名鍵が無いので allowed_signers は作らない: $key"
              fi
            '';
          })
        ];
      };
  };
}
