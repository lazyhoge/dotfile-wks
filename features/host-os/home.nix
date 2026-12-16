# ホストの OS (NixOS か、それ以外の Linux) に合わせた切り替え。部品の中身は同じで、違いはここだけ。
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.strata.hostOs;
  # 実行時に /etc/NIXOS の場所を差し替えられる (試験用)。
  check = pkgs.writeShellScript "strata-host-os-check" ''
    marker="''${STRATA_NIXOS_MARKER:-/etc/NIXOS}"
    if [ "${cfg}" = genericLinux ] && [ -e "$marker" ]; then
      echo "strata.hostOs = \"genericLinux\" なのに、この機械は NixOS ($marker がある)。homeConfigurations.nixos を選ぶ (nix run .#switch なら自動で選ばれる)" >&2
      exit 1
    fi
    if [ "${cfg}" = nixos ] && [ ! -e "$marker" ]; then
      echo "strata.hostOs = \"nixos\" なのに、この機械は NixOS ではない ($marker が無い)。homeConfigurations.genericLinux を選ぶ (nix run .#switch なら自動で選ばれる)" >&2
      exit 1
    fi
  '';
in
{
  imports = [
    ./requirements.nix
    ./setup-host.nix
  ];

  options.strata.hostOs = lib.mkOption {
    type = lib.types.enum [
      "nixos"
      "genericLinux"
    ];
    description = ''
      ホストの OS。`nixos` は NixOS の上、`genericLinux` は Ubuntu など NixOS 以外の Linux の上。
      `genericLinux` では targets.genericLinux (GPU を含む) を有効にする。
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
  ];
}
