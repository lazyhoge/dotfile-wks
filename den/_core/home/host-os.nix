# ホストの OS (NixOS か、それ以外の Linux) に合わせた切り替え。部品の中身は同じで、違いはここだけ。
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.strata.hostOs;
  contract = import ../contract.nix;
  # 実行時に /etc/NIXOS の場所を差し替えられる (試験用)。
  # nixos・genericLinux の文は変えない (home の生成物に入るので、変えると drvPath が変わる)。darwin は別の文にする
  checkLinux = pkgs.writeShellScript "strata-host-os-check" ''
    marker="''${STRATA_NIXOS_MARKER:-/etc/NIXOS}"
    if [ "${cfg}" = genericLinux ] && [ -e "$marker" ]; then
      echo "strata.hostOs = \"genericLinux\" なのに、この機械は NixOS ($marker がある)。home の aspect (<ユーザ>@<ホスト名>) の strata.hostOs を \"nixos\" にして当て直す" >&2
      exit 1
    fi
    if [ "${cfg}" = nixos ] && [ ! -e "$marker" ]; then
      echo "strata.hostOs = \"nixos\" なのに、この機械は NixOS ではない ($marker が無い)。home の aspect (<ユーザ>@<ホスト名>) の strata.hostOs を \"genericLinux\" にして当て直す" >&2
      exit 1
    fi
  '';
  # darwin: macOS には /etc/NIXOS が無い。在れば NixOS の上に darwin と書いている。macOS 以外のカーネル (uname) も取り違え。
  # uname の結果は STRATA_UNAME で差し替えられる (試験用)
  checkDarwin = pkgs.writeShellScript "strata-host-os-check" ''
    marker="''${STRATA_NIXOS_MARKER:-/etc/NIXOS}"
    kernel="''${STRATA_UNAME:-$(uname -s)}"
    if [ -e "$marker" ]; then
      echo "strata.hostOs = \"darwin\" なのに、この機械は NixOS ($marker がある)。home の aspect (<ユーザ>@<ホスト名>) の strata.hostOs を \"nixos\" にして当て直す" >&2
      exit 1
    fi
    if [ "$kernel" != Darwin ]; then
      echo "strata.hostOs = \"darwin\" なのに、この機械は macOS ではない (uname = $kernel)。home の aspect (<ユーザ>@<ホスト名>) の strata.hostOs を、NixOS なら \"nixos\"、それ以外の Linux なら \"genericLinux\" にして当て直す" >&2
      exit 1
    fi
  '';
  check = if cfg == "darwin" then checkDarwin else checkLinux;

  # 適用の時点の検査: この home が頼る OS の側の用意 (strata.host.requires) が、OS の側の印 (/etc/strata/host.json) に在るか。
  # 約束の正本と検査の中身は den/_core/contract.nix。印の場所は STRATA_HOST_STAMP で差し替えられる (試験用)。
  stampCheck = contract.mkStampCheck {
    inherit pkgs;
    requirements = config.strata.host.requires;
    strict = config.strata.strictHostCheck;
    # この home の nixpkgs の release。印の nixpkgs.release と違えば知らせる
    release = lib.trivial.release;
    fix =
      if cfg == "nixos" then
        "機械の aspect の includes に strata.$f を並べて NixOS を当てる (共有の機械なら管理者に頼む)"
      else if cfg == "darwin" then
        "機械の aspect の includes に strata.$f を並べて nix-darwin を当てる (sudo darwin-rebuild switch --flake <flake>#<ホスト名>)"
      else
        "sudo strata-setup-host を打つ (sudo が見つけないときは sudo ${lib.getExe config.strata.setupHost})";
  };
in
{
  options.strata.hostOs = lib.mkOption {
    type = lib.types.enum [
      "nixos"
      "genericLinux"
      "darwin"
    ];
    description = ''
      ホストの OS。`nixos` は NixOS の上、`genericLinux` は Ubuntu など NixOS 以外の Linux の上、`darwin` は macOS の上。
      `genericLinux` では targets.genericLinux (GPU を含む) を有効にする。`darwin` は /etc/NIXOS が無いことを前提にし、
      OS の側の約束 (印 /etc/strata/host.json) は nix-darwin の機械が `strata.core` で置く (strata-setup-host は入らない)。
    '';
  };

  options.strata.strictHostCheck = lib.mkOption {
    type = lib.types.bool;
    default = false;
    description = ''
      OS の側の用意が足りないとき (適用の時点の検査)、適用を失敗にする。既定は警告だけで適用は続ける
      (共有の機械で、root を持たないユーザが自分の home を当てられなくなるのを避ける)。
    '';
  };

  config = lib.mkMerge [
    (lib.mkIf (cfg == "genericLinux") {
      targets.genericLinux = {
        enable = true;
        gpu.enable = true;
      };
    })

    {
      # 名前を選び違えても、黙って当たらないようにする。
      home.activation.strataHostOsCheck = lib.hm.dag.entryBefore [ "checkLinkTargets" ] ''
        ${check}
      '';
    }

    {
      # OS の側の用意が足りないことを、適用の時点で知らせる (約束の検査。既定は警告だけ)。
      home.activation.strataHostStampCheck = lib.hm.dag.entryBefore [ "checkLinkTargets" ] ''
        ${lib.getExe stampCheck}
      '';
    }

    {
      # 適用のたびに、ユーザの D-Bus に起動の登録 (share/dbus-1/services) を読み直させる。
      # NixOS のユーザの D-Bus (dbus-broker) は登録の置き場を見張らないので、ユーザの systemd が動いたまま
      # home を当てると、足したパッケージの登録 (portal の裏方など) を知らないままになる
      # (初めて当ててそのまま Hyprland に入ると、画面共有の裏方が見つからない。tests/nixos-session.nix で確かめた)。
      # dbus-daemon (Ubuntu など) は自分で見張るので要らないが、読み直しは害が無いので OS で分けない。
      # ユーザの D-Bus が居ないとき (ログインの外から当てたとき) は何もしない。
      # ユーザの D-Bus (systemd) は Linux にだけある。darwin では入れない
      home.activation.strataReloadUserDbus = lib.mkIf pkgs.stdenv.hostPlatform.isLinux (
        lib.hm.dag.entryBetween [ "reloadSystemd" ] [ "installPackages" "linkGeneration" ]
          ''
            if [ -S "''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/bus" ]; then
              run ${pkgs.systemd}/bin/busctl --user call org.freedesktop.DBus /org/freedesktop/DBus \
                org.freedesktop.DBus ReloadConfig >/dev/null || true
            fi
          ''
      );
    }
  ];
}
