# 土台の OS (NixOS か、それ以外の Linux) に合わせた切り替え。部品の中身は同じで、違いはここだけ。
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.strata.hostOs;
  # 実行時に /etc/NIXOS の場所を差し替えられる (試験用)。
  check = pkgs.writeShellScript "lh-base-check" ''
    marker="''${LH_NIXOS_MARKER:-/etc/NIXOS}"
    if [ "${cfg}" = generic ] && [ -e "$marker" ]; then
      echo "lh.base = \"generic\" なのに、この機械は NixOS ($marker がある)。homeConfigurations.nixos を選ぶ (nix run .#switch なら自動で選ばれる)" >&2
      exit 1
    fi
    if [ "${cfg}" = nixos ] && [ ! -e "$marker" ]; then
      echo "lh.base = \"nixos\" なのに、この機械は NixOS ではない ($marker が無い)。homeConfigurations.generic を選ぶ (nix run .#switch なら自動で選ばれる)" >&2
      exit 1
    fi
  '';
in
{
  options.strata.hostOs = lib.mkOption {
    type = lib.types.enum [
      "nixos"
      "generic"
    ];
    description = ''
      土台の OS。`nixos` は NixOS の上、`generic` は Ubuntu など NixOS 以外の Linux の上。
      `generic` では targets.genericLinux (GPU を含む) を有効にする。
    '';
  };

  config = lib.mkMerge [
    (lib.mkIf (cfg == "generic") {
      targets.genericLinux = {
        enable = true;
        gpu.enable = true;
      };
    })

    {
      # 名前を選び違えても、黙って当たらないようにする。
      home.activation.lhBaseCheck = lib.hm.dag.entryBefore [ "checkLinkTargets" ] ''
        ${check}
      '';
    }
  ];
}
