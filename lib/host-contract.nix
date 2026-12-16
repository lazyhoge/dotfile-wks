# 層の間 (OS の側と home の側) の約束の正本。
#
# home が自分で持てるものは home が持つ。root でしか用意できないものだけが約束として残り、
# OS の側が「用意した機能」の印 (/etc/strata/host.json) を置き、home の側が必要な機能 (strata.hostRequirements)
# を宣言して、適用の時点と評価の時点で突き合わせる。
#
#   NixOS         : features/core/nixos/host-stamp.nix が印を置く (有効な機能から作る)
#   NixOS 以外    : home が持つ strata-setup-host (features/host-os/setup-host.nix) が、root で印を置く
#   適用の時点    : features/host-os/home.nix の activation が印を読んで検査する
#   評価の時点    : lib/default.nix の mkHost が、home の要求を NixOS の有効な機能と突き合わせる
{
  # 印の形の版。形を変えて古い印と読み違えうるときに上げる
  version = 1;

  # 約束に載る機能 (home の側に相手がある機能)。足すときは、setup-host の provisioners にも足す
  # (足さないと評価が落ちる)。home の機能は、OS の側の用意が要るとき strata.hostRequirements に自分の名前を足す。
  features = [ "hyprland" ];

  # 印の中身 (JSON)。features は OS の側が用意した機能の名前
  stampText =
    features:
    builtins.toJSON {
      contract = (import ./host-contract.nix).version;
      inherit features;
    };
}
