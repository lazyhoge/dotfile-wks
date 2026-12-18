# 機能 secure-boot-shim (aspect strata.secure-boot-shim): shim と MOK の鎖で動かす lanzaboote の Secure Boot。
# OS の分は機械の aspect が選ぶ。lanzaboote の module は、この flake の input から一緒に import する。
# loaderDirs などの値は、機械の aspect の nixos で `strata.secureBootShim.loaderDirs = …;` と書く。
{ inputs, ... }:
{
  strata.secure-boot-shim = {
    nixos =
      # Secure Boot の鍵を firmware に入れられない機械で、Secure Boot を有効にしたまま
      # lanzaboote を使うためのモジュール。
      #
      # 鎖:
      #   firmware (Microsoft の鍵)
      #     -> 配布元 (例: Ubuntu) の shim            ESP の <loaderDirs>/shimx64.efi
      #     -> shim の既定の次段 grubx64.efi の位置     ここに MOK 鍵で署名した systemd-boot を置く
      #     -> lanzaboote の stub
      #     -> カーネル
      #
      # shim の写しと MOK の登録 (db 鍵の DER を mokutil --import) は、このモジュールの前提で、
      # ここでは行わない。README を参照。
      #
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        cfg = config.strata.secureBootShim;
        esp = config.boot.loader.efi.efiSysMountPoint;
        dbCert = "${cfg.pkiBundle}/keys/db/db.pem";

        syncScript = pkgs.writeShellScript "sync-shim-loader" ''
          set -eu
          export PATH=${
            lib.makeBinPath [
              pkgs.coreutils
              pkgs.sbsigntool
            ]
          }

          esp=${lib.escapeShellArg esp}
          src="$esp/EFI/systemd/systemd-bootx64.efi"
          cert=${lib.escapeShellArg dbCert}

          if [ ! -f "$src" ]; then
            echo "sync-shim-loader: $src が無い。lanzaboote がまだ書いていない" >&2
            exit 1
          fi

          # MOK に登録した鍵で署名されていることを確かめてから写す。
          # 署名が壊れたローダーで shim の次段を上書きすると、次の起動で shim が拒否して起動できなくなる。
          if ! sbverify --cert "$cert" "$src"; then
            echo "sync-shim-loader: $src の署名を $cert で検証できない。写さずに終わる" >&2
            exit 1
          fi

          for dir in ${lib.escapeShellArgs cfg.loaderDirs}; do
            target="$esp/EFI/$dir"
            if [ ! -f "$target/shimx64.efi" ]; then
              echo "sync-shim-loader: warning: $target/shimx64.efi が無いので $dir は飛ばす" >&2
              continue
            fi
            # 途中で止まっても壊れた grubx64.efi が残らないよう、同じ ESP 内で写してから置き換える
            cp "$src" "$target/grubx64.efi.new"
            sync -f "$target/grubx64.efi.new"
            mv -f "$target/grubx64.efi.new" "$target/grubx64.efi"
            echo "sync-shim-loader: $target/grubx64.efi を更新した"
          done
        '';
      in
      {
        # lanzaboote の module は、この flake の input から一緒に import する (利用者に input を持たせない)
        imports = [ inputs.lanzaboote.nixosModules.lanzaboote ];

        options.strata.secureBootShim = {
          loaderDirs = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [ "nixos-shim" ];
            example = [
              "nixos-shim"
              "ubuntu"
            ];
            description = ''
              shim (shimx64.efi) を写してある ESP 上の `EFI/` 直下のディレクトリ名。
              それぞれの `grubx64.efi` に、MOK 鍵で署名した systemd-boot を写す。
              配布元のディレクトリ (`ubuntu` など) を足すかどうかは利用者が決める。
            '';
          };

          pkiBundle = lib.mkOption {
            type = lib.types.str;
            default = "/var/lib/sbctl";
            description = ''
              lanzaboote の鍵の置き場。`keys/db/db.{key,pem}` を、MOK に登録した鍵と同じものにしておく。
            '';
          };

          configurationLimit = lib.mkOption {
            type = lib.types.ints.positive;
            default = 5;
            description = ''
              ESP に残す世代数。ESP は小さいので、カーネルと initrd を世代ごとに置く lanzaboote では上限を絞る。
            '';
          };
        };

        config = {
          # systemd-boot の標準の導入は使わず、lanzaboote に任せる。
          boot.loader.systemd-boot.enable = lib.mkForce false;

          boot.lanzaboote = {
            enable = true;
            pkiBundle = cfg.pkiBundle;
            configurationLimit = cfg.configurationLimit;
          };

          environment.systemPackages = [
            pkgs.sbsigntool
            pkgs.efibootmgr
          ];

          # 毎起動、ESP が載った後に走る。lanzaboote が書いた systemd-boot を、
          # shim の次段の位置に追従させる (systemd が上がったときの更新のため)。
          # lzbt は config.systemd.package の systemd-boot を書くので、それが変わった switch でも
          # 走り直す (switch-to-configuration はブートローダを入れてからユニットを入れ替える)。
          systemd.services.sync-shim-loader = {
            description = "systemd-boot を shim の次段 (grubx64.efi) の位置へ写す";
            wantedBy = [ "multi-user.target" ];
            unitConfig.RequiresMountsFor = esp;
            restartTriggers = [ config.systemd.package ];
            serviceConfig = {
              Type = "oneshot";
              RemainAfterExit = true;
              ExecStart = syncScript;
            };
          };
        };
      };
  };
}
